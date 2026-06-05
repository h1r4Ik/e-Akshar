import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/pages/pdfview_screen.dart'; //
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
// removed unused imports
import 'package:iconsax/iconsax.dart';
import 'dart:ui';
import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
// Ensure this is enabled

class _ConfirmDeleteDialog extends StatefulWidget {
  final String voucherNo;
  final Function(String) onConfirm;

  const _ConfirmDeleteDialog({
    required this.voucherNo,
    required this.onConfirm,
  });

  @override
  State<_ConfirmDeleteDialog> createState() => _ConfirmDeleteDialogState();
}

class _ConfirmDeleteDialogState extends State<_ConfirmDeleteDialog> {
  final formatter = NumberFormat('#,##,##0.00', 'en_IN');
  late TextEditingController confirmController;

  @override
  void initState() {
    super.initState();
    confirmController = TextEditingController();
  }

  @override
  void dispose() {
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:  Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
        Text(
          'Are you sure?',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
        ),
        const Icon(Iconsax.trash, color: Colors.red),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This voucher will be permanently deleted. Type the voucher number below to confirm:',
                 style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color,),
   ),
          const SizedBox(height: 16),
          Text(
            'Voucher Number: ${widget.voucherNo}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFE94B4B), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmController,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
            decoration: InputDecoration(
              hintText: '${widget.voucherNo}',
              hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).secondaryHeaderColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Theme.of(context).secondaryHeaderColor,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Theme.of(context).secondaryHeaderColor,
                ),
              ),
              focusedBorder:OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Theme.of(context).secondaryHeaderColor,
                ),
              ), 
            ),
            autofocus: true,
            onChanged: (_) {
              setState(() {});
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
            
          child: const Text('Cancel',style: TextStyle(fontWeight: FontWeight.normal,fontFamily: 'Roboto'),),
        ),
        TextButton(
          onPressed: confirmController.text == widget.voucherNo
              ? () {
                  widget.onConfirm(confirmController.text);
                  Navigator.pop(context, true);
                }
              : null,
          style: TextButton.styleFrom(
            foregroundColor: confirmController.text == widget.voucherNo
                ?const Color(0xFFE94B4B)
                : Colors.grey,
              backgroundColor: Theme.of(context).cardColor.withAlpha(80),
            disabledForegroundColor: Colors.grey,
          ),
          child: const Text(
            'Delete Permanently',
            style: TextStyle(fontWeight: FontWeight.bold,fontFamily: 'Roboto'),
          ),
        ),
      ],
    );
  }
}

class Vouchers extends StatefulWidget {
  final void Function(
          String pdfUrl, String title, String? docId, String? voucherType)?
      onOpenPdf;
  const Vouchers({super.key, this.onOpenPdf});

  @override
  State<Vouchers> createState() => _VouchersState();
}

class _VouchersState extends State<Vouchers>
    with SingleTickerProviderStateMixin {
  final _firestore = FirebaseFirestore.instance;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedVoucherType = 'All';
  late FocusNode _keyboardFocusNode;
  late FocusNode _searchFocusNode;
  bool _showVoucherSearch = false;

  final ScrollController scrollController = ScrollController();
  double topOpacity = 0.0;
  double bottomOpacity = 0.0;

  // New features state
  String sortBy = 'date'; // date, amount, name
  List<String> selectedVoucherIds = [];
  bool isSelectionMode = false;
  Map<String, Map<String, dynamic>> deletedVouchers = {};
  Set<String> favoritedVouchers = {};
  String? _activeSwipeDocId;
  Offset? _activeSwipeStartPosition;
  bool _activeSwipeAllowed = false;

  // Keys and overlay target for interactive demo
  final Map<String, GlobalKey> _itemKeys = {};
  late AnimationController _demoController;
  late Animation<Offset> _cardOffset;
  late Animation<double> _handOpacity;
  int _demoCycle = 0;

  void _updateShadows() {
    final maxExtent = scrollController.position.maxScrollExtent;
    final current = scrollController.position.pixels;
    final threshold = 50.0;

    setState(() {
      topOpacity = (current / threshold).clamp(0.0, 1.0);
      bottomOpacity = ((maxExtent - current) / threshold).clamp(0.0, 1.0);
    });
  }

  void _beginSwipeIntent(String docId, PointerDownEvent details) {
    if (details.kind != PointerDeviceKind.touch) {
      return;
    }

    _activeSwipeDocId = docId;
    _activeSwipeStartPosition = details.position;
    _activeSwipeAllowed = false;
  }

  void _updateSwipeIntent(String docId, PointerMoveEvent details) {
    if (details.kind != PointerDeviceKind.touch ||
        _activeSwipeDocId != docId ||
        _activeSwipeStartPosition == null) {
      return;
    }

    final delta = details.position - _activeSwipeStartPosition!;
    final horizontalDistance = delta.dx.abs();
    final verticalDistance = delta.dy.abs();

    if (horizontalDistance >= 18 &&
        horizontalDistance > verticalDistance * 1.35) {
      _activeSwipeAllowed = true;
    }
  }

  void _clearSwipeIntent(String docId) {
    if (_activeSwipeDocId != docId) {
      return;
    }

    _activeSwipeDocId = null;
    _activeSwipeStartPosition = null;
    _activeSwipeAllowed = false;
  }

  bool _canTriggerSwipeAction(String docId) {
    return _activeSwipeDocId == docId && _activeSwipeAllowed;
  }

  final List<String> voucherTypes = [
    'All',
    'Sales',
    'Purchase',
    'Receipt',
    'Payment',
    // 'Journal',
    // 'Contra',
    // 'Credit Note',
    // 'Debit Note'
  ];

  @override
  void initState() {
    super.initState();
    _keyboardFocusNode = FocusNode();
    _searchFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.addListener(_updateShadows);
    });
    // _loadSwipeHintPref();
    // demo animation
  }

  @override
  void dispose() {
    searchController.dispose();
    _keyboardFocusNode.dispose();
    _searchFocusNode.dispose();
    _demoController.dispose();
    //  Dispose focus node
    super.dispose();
  }

  // Swipe hint state
  bool _showSwipeHint = false;

  Future<void> _loadSwipeHintPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final shown = prefs.getBool('vouchers_swipe_hint_shown') ?? false;
      if (!shown) {
        // Delay briefly so UI has rendered
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) setState(() => _showSwipeHint = true);
      }
    } catch (e) {
      // ignore errors
    }
  }

  Future<void> _dismissSwipeHint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('vouchers_swipe_hint_shown', true);
    } catch (e) {
      // ignore
    }
    if (mounted) setState(() => _showSwipeHint = false);
  }

  void _clearSearch() {
    setState(() {
      searchQuery = '';
      searchController.clear();
    });
  }

  Widget _buildFilteredTotalBar({
    required double totalAmount,
    required int count,
  }) {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, isMobile ? 4 : 6, 16, isMobile ? 6 : 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 232, 244, 255),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF8DC6FB)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total ($count)',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A2D90),
              ),
            ),
            Text(
              totalAmount.toStringAsFixed(2),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A2D90),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _undoDeleteVoucher(
      String docId, Map<String, dynamic> voucherData) async {
    final collection = voucherData['collection'];
     final voucherDataWithMeta = <String, dynamic>{...voucherData};
      voucherDataWithMeta['deletedAt'] = FieldValue.serverTimestamp();
    try {
      await _firestore.collection(collection).doc(docId).set(voucherData);
      if (mounted) {
        setState(() {
          deletedVouchers.remove(docId);
        });
        CustomSnackBar.show(
          context,
          message: 'Voucher Restored Successfully',
          type: SnackBarType.error,
         );
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Failed to restore: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  String _getVoucherTypeIcon(String voucherType) {
    switch (voucherType) {
      case 'Sales':
        return '📤';
      case 'Purchase':
        return '📥';
      case 'Receipt':
        return '🧾';
      case 'Payment':
        return '💳';
      default:
        return '📋';
    }
  }

  //  SIMPLIFIED KEYBOARD SHORTCUTS - //  KEYBOARD SHORTCUTS + UNIVERSAL ESC REFOCUS
  void _handleKeyboardShortcut(KeyEvent event) {
    if (event is! RawKeyDownEvent) return;

    // Existing shortcuts
    switch (event.logicalKey.keyLabel) {
      case 'F2':
        _navigateToVoucherScreen('Sales');
        break;
      case 'F4':
        _navigateToVoucherScreen('Contra');
        break;
      case 'F5':
        _navigateToVoucherScreen('Receipt');
        break;
      case 'F6':
        _navigateToVoucherScreen('Payment');
        break;
      case 'F7':
        _navigateToVoucherScreen('Journal');
        break;
      case 'F9':
        _navigateToVoucherScreen('Purchase');
        break;
    }
  }

  void _navigateToVoucherScreen(String voucherType) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddVoucher(voucherType: voucherType),
      ),
    );
    if (mounted) setState(() {});
  }

  void _editVoucher(String docId, Map<String, dynamic> voucherData) async {
    final voucherType = voucherData['voucherType']?.toString() ?? 'Sales';
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVoucher(
          voucherType: voucherType,
          voucherId: docId,
          voucherData: voucherData,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _confirmDeleteVoucher(
    BuildContext context,
    String docId,
    String voucherNo,
    String collection,
    Map<String, dynamic> voucherData,
  ) async {
    // First confirmation dialog
    // final firstConfirm = await showDialog<bool>(
    //   context: context,
    //   barrierDismissible: false,
    //   builder: (context) => AlertDialog(
    //     title: const Text('Delete Voucher'),
    //     content: Text(
    //         'Are you sure you want to delete Voucher $voucherNo?\nThis action cannot be undone.',
    //         style: Theme.of(context)
    //             .textTheme
    //             .bodyMedium
    //             ?.copyWith(color: Theme.of(context).secondaryHeaderColor)),
    //     actions: [
    //       TextButton(
    //         onPressed: () => Navigator.pop(context, false),
    //         child: const Text('Cancel'),
    //       ),
    //       TextButton(
    //         onPressed: () => Navigator.pop(context, true),
    //         child: const Text('Delete', style: TextStyle(color: Colors.red)),
    //       ),
    //     ],
    //   ),
    // );

    // if (firstConfirm != true) return;

    // Second confirmation: Type voucher number to confirm
    String enteredText = '';

    if (!mounted) return;

    final secondConfirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ConfirmDeleteDialog(
        voucherNo: voucherNo,
        onConfirm: (text) {
          enteredText = text;
        },
      ),
    );

    if (secondConfirm == true && enteredText == voucherNo) {
      try {
        // Store for undo
        final voucherDataWithMeta = <String, dynamic>{...voucherData};
        setState(() {
          deletedVouchers[docId] = voucherDataWithMeta;
        });

        // Delete from Firebase
        await FirebaseFirestore.instance
            .collection(collection)
            .doc(docId)
            .delete();
        await AppNotificationService.instance.record(
          kind: AppNotificationKind.deleted,
          title: 'Voucher deleted',
          body: '$voucherNo was deleted permanently.',
          source: 'Voucher List',
          payload: {
            'module': 'voucher',
            'collection': collection,
            'voucherType': voucherData['voucherType']?.toString() ?? 'Sales',
            'voucherId': docId,
          },
        );

        // Use a delayed callback to ensure overlay is ready
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              CustomSnackBar.show(
                context,
                message: 'Voucher deleted',
                type: SnackBarType.error,
                duration: const Duration(seconds: 20),
                actionLabel: 'Undo',
                action: () => _undoDeleteVoucher(docId, voucherDataWithMeta),
              );
            }
          });
        }
        Future.delayed(const Duration(seconds: 30), () {
          if (mounted) {
            setState(() {
              deletedVouchers.remove(docId);
            });
          }
        });
      } catch (e) {
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              CustomSnackBar.show(
                context,
                message: 'Error deleting Voucher : $e',
                type: SnackBarType.error,
              );
            }
          });
        }
      }
    }
  }

  Future<void> _updatereceiptStatus({
    required String collection,
    required String docId,
    required String newStatus,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .update({'receiptStatus': newStatus});
      await AppNotificationService.instance.record(
        kind: AppNotificationKind.updated,
        title: 'Voucher status changed',
        body: 'Voucher status changed to $newStatus.',
        source: 'Voucher List',
        payload: {
          'module': 'voucher',
          'collection': collection,
          'voucherType': 'Receipt',
          'voucherId': docId,
        },
      );

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Status updated to $newStatus',
          type: SnackBarType.warning,
        );
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Failed to update status: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 800;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyboardShortcut,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          title:
              // _showVoucherSearch
              //     ? TextField(
              //         controller: searchController,
              //         focusNode: _searchFocusNode,
              //         style: TextStyle(color: Theme.of(context).colorScheme.onSurface,fontSize: 17),
              //         decoration: InputDecoration(
              //           hintText: 'Search vouchers...',
              //           border: InputBorder.none,
              //           isDense: true,
              //           contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),

              //         ),
              //         onChanged: (value) {
              //           if (mounted) setState(() => searchQuery = value.trim());
              //         },
              //       )
              Text("Vouchers",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color)),
          actions: [
            IconButton(
              icon: Icon(_showVoucherSearch ? Icons.close : Icons.search,
                  color: Theme.of(context).iconTheme.color),
              onPressed: () {
                final willShow = !_showVoucherSearch;
                setState(() {
                  _showVoucherSearch = willShow;
                  if (!willShow) {
                    searchController.clear();
                    searchQuery = '';
                  }
                });
                if (willShow) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _searchFocusNode.requestFocus();
                  });
                } else {
                  _searchFocusNode.unfocus();
                }
              },
            ),
            // if (MediaQuery.of(context).size.width < 600 && !_showVoucherSearch)
            //   IconButton(
            //     icon: Icon(
            //       Icons.add,
            //       color: Theme.of(context).iconTheme.color,
            //       size: 30,
            //     ),
            //     onPressed: () => _navigateToVoucherScreen('Receipt'),
            //     tooltip: 'Create New Voucher',
            //   ),
          ],
        ),
        body: Stack(
          children: [
            Container(
                decoration: BoxDecoration(
                    // borderRadius: isMobile
                    //     ? BorderRadius.circular(15)
                    //     : BorderRadius.circular(30),
                    ),
                child: _buildBillsList()),
            Positioned(
              top: 0,
              right: 0,
              left: 0,
              child: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(0),
                      color: const Color.fromARGB(0, 192, 190, 190),
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context).dividerColor.withAlpha(30),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(
                              top: 10, left: 12, right: 12, bottom: 3),
                          child: SizedBox(
                            width: double.infinity,
                            child: TextField(
                              controller: searchController,
                              focusNode: _searchFocusNode,
                              style: TextStyle(
                                  color:
                                      Theme.of(context).textTheme.bodySmall?.color),
                              decoration: InputDecoration(
                                hintText: 'Search vouchers',
                                hintStyle: TextStyle(
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                ),
                                suffixIcon: searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: Icon(Icons.clear,
                                            color: Theme.of(context)
                                                .secondaryHeaderColor),
                                        onPressed: _clearSearch,
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color:
                                        Theme.of(context).secondaryHeaderColor,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color:
                                        Theme.of(context).secondaryHeaderColor,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Theme.of(context)
                                          .secondaryHeaderColor,
                                    )),
                                filled: true,
                                fillColor:
                                    Theme.of(context).cardColor.withAlpha(100),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                              onChanged: (value) {
                                if (mounted) {
                                  _showVoucherSearch = true;

                                  setState(() =>
                                      searchQuery = value.trim().toLowerCase());
                                }
                              },
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: voucherTypes.map((type) {
                              final isSelected = selectedVoucherType == type;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedVoucherType = type;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 13, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .cardColor
                                        .withAlpha(100),
                                    border: Border.all(
                                      color: isSelected
                                          ? Theme.of(context).textTheme.bodySmall?.color??Theme.of(context).colorScheme.onSurface
                                          : Color.fromARGB(255, 67, 67, 67),
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    // Debug: manual demo trigger
                                    type,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.color
                                          : Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.color
                                              ?.withAlpha(160),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        // Search bar and voucher type filters
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareVoucher(Map<String, dynamic> voucher) async {
    final pdfUrl = (voucher['url'] ?? '').toString();
    final voucherNo = voucher['billNo']?.toString() ??
        voucher['paymentNo']?.toString() ??
        voucher['reciptNo']?.toString() ??
        'N/A';
    final clientName = voucher['clientName']?.toString() ??
        voucher['party']?.toString() ??
        'Unknown';

    CustomSnackBar.show(
      context,
      message: 'Sharing Voucher...',
      type: SnackBarType.warning,
    );

    if (pdfUrl.isNotEmpty) {
      try {
        // Download PDF first
        final localPath = await _downloadPdf(pdfUrl, voucher);
        if (localPath != null) {
          await Share.shareXFiles(
            [XFile(localPath)],
            text: 'Voucher $voucherNo - $clientName',
          );
          return;
        }
      } catch (e) {
        debugPrint('PDF download failed: $e');
      }
    }

    // Fallback: share text only
    await Share.share(
      'Voucher No: ${voucherNo}Client: $clientName\\Akshar Depo',
    );
  }

  Future<void> _bulkShareVouchers(List<String> voucherIds) async {
    CustomSnackBar.show(
      context,
      message: 'Preparing to share ${voucherIds.length} vouchers...',
      type: SnackBarType.warning,
    );

    final files = <XFile>[];
    for (final id in voucherIds) {
      try {
        final voucher = (await _firestore
                .collectionGroup('')
                .where(FieldPath.documentId, isEqualTo: id)
                .get())
            .docs
            .firstOrNull
            ?.data();
        if (voucher != null) {
          final pdfUrl = (voucher['url'] ?? '').toString();
          if (pdfUrl.isNotEmpty) {
            final localPath = await _downloadPdf(pdfUrl, voucher);
            if (localPath != null) {
              files.add(XFile(localPath));
            }
          }
        }
      } catch (e) {
        debugPrint('Error processing voucher: $e');
      }
    }

    if (files.isNotEmpty) {
      await Share.shareXFiles(files,
          text: 'Selected Vouchers from Akshar Depo');
    } else {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'No PDFs to share',
          type: SnackBarType.error,
        );
      }
    }
  }

  Future<String?> _downloadPdf(String url, Map<String, dynamic> voucher) async {
    try {
      // Use temporary directory (works across all platforms including desktop)
      final directory = await getTemporaryDirectory();

      // Extract original filename with .pdf extension from URL
      final fileName = p.basename(url);
      final voucherNo = voucher['billNo']?.toString() ??
          voucher['paymentNo']?.toString() ??
          voucher['receiptNo']?.toString() ??
          voucher['purchaseNo']?.toString() ??
          DateTime.now().millisecondsSinceEpoch;
      final cleanFileName = 'Voucher_${voucher['clientName']}_$voucherNo.pdf';

      final file = File(p.join(directory.path, cleanFileName));
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        debugPrint('PDF downloaded to: ${file.path}');
        return file.absolute.path; // Return absolute path for desktop
      }
    } catch (e) {
      debugPrint('Download failed: $e');
    }
    return null;
  }

  Widget _buildBillsList() {
    final ScrollController scrollController = ScrollController();
    double topOpacity = 0.0;
    double bottomOpacity = 0.0;

    final isMobile = MediaQuery.of(context).size.width <= 600;

    return ClipRRect(
      child: Container(
        
        child: StreamBuilder<List<QuerySnapshot>>(
          stream: _getCombinedVouchersStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.only(top: 130),
                controller: scrollController,
                itemCount: 8,
                itemBuilder: (context, index) {
                  return ShimmerCard();
                },
              );
            }

            if (!snapshot.hasData) {
              return _buildEmptyState();
            }

            final allVouchers = <Map<String, dynamic>>[];
            for (var querySnapshot in snapshot.data!) {
              for (var doc in querySnapshot.docs) {
                final data = doc.data() as Map<String, dynamic>;
                allVouchers.add({
                  ...data,
                  'docId': doc.id,
                  'collection': _getCollectionName(data['voucherType'] ?? ''),
                });
              }
            }

            if (allVouchers.isEmpty) return _buildEmptyState();

            allVouchers.sort((a, b) {
              final dateA = a['createdAt'] as Timestamp?;
              final dateB = b['createdAt'] as Timestamp?;
              if (dateA == null || dateB == null) return 0;
              return dateB.compareTo(dateA);
            });

            // Apply both voucher type and search filters
            var filtered = allVouchers;

            // First, filter by voucher type if not 'All'
            if (selectedVoucherType != 'All') {
              filtered = filtered
                  .where((voucher) =>
                      (voucher['voucherType'] ?? '').toString() ==
                      selectedVoucherType)
                  .toList();
            }

            // Then, filter by search query
            if (searchQuery.isNotEmpty) {
              final q = searchQuery.toLowerCase();
              filtered = filtered.where((voucher) {
                final voucherNo = (voucher['billNo'] ??
                        voucher['receiptNo'] ??
                        voucher['purchaseNo'] ??
                        '')
                    .toString()
                    .toLowerCase();
                final clientName = (voucher['clientName']?.toString() ??
                        voucher['party']?.toString() ??
                        'Unknown')
                    .toLowerCase();
                return voucherNo.contains(q) || clientName.contains(q);
              }).toList();
            }

            // Filter by date range
            // Sort filtered list
            switch (sortBy) {
              case 'amount':
                filtered.sort((a, b) {
                  final amountA = double.tryParse(a['grandTotal']?.toString() ??
                          a['amount']?.toString() ??
                          '0') ??
                      0;
                  final amountB = double.tryParse(b['grandTotal']?.toString() ??
                          b['amount']?.toString() ??
                          '0') ??
                      0;
                  return amountB.compareTo(amountA);
                });
                break;
              case 'name':
                filtered.sort((a, b) {
                  final nameA = (a['clientName']?.toString() ??
                      a['party']?.toString() ??
                      'Unknown');
                  final nameB = (b['clientName']?.toString() ??
                      b['party']?.toString() ??
                      'Unknown');
                  return nameA.compareTo(nameB);
                });
                break;
              case 'date':
              default:
                filtered.sort((a, b) {
                  final dateA = a['createdAt'] as Timestamp?;
                  final dateB = b['createdAt'] as Timestamp?;
                  if (dateA == null || dateB == null) return 0;
                  return dateB.compareTo(dateA);
                });
            }

            if (filtered.isEmpty) {
              return Center(
                  child: Text('No vouchers match your search',
                      style: TextStyle(color: Colors.grey[600])));
            }

            // If demo is enabled and we don't have a target rect yet, compute

            return Stack(
              children: [
                ListView.builder(
                  padding: const EdgeInsets.only(top: 130),
                  controller: scrollController,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final voucher = filtered[index];
                    return _buildVoucherCard(voucher);
                  },
                ),

                Positioned(
                  top: -10,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 20,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black12, Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),

                // Dynamic bottom shadow (inset overlay)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 28,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black12, Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Stream<List<QuerySnapshot>> _getCombinedVouchersStream() {
    return Stream.periodic(const Duration(milliseconds: 500))
        .asyncMap((_) async {
      final results = await Future.wait([
        _firestore
            .collection('bills')
            .orderBy('billNo', descending: true)
            .get(),
        _firestore
            .collection('receipts')
            .orderBy('receiptNo', descending: true)
            .get(),
        _firestore
            .collection('payments')
            .orderBy('paymentNo', descending: true)
            .get(),
        _firestore
            .collection('purchases')
            .orderBy('purchaseNo', descending: true)
            .get(),
      ]);
      return results;
    });
  }

  String _getCollectionName(String voucherType) {
    switch (voucherType) {
      case 'Sales':
        return 'bills';
      case 'Purchase':
        return 'purchases';

      case 'Receipt':
        return 'receipts';
      case 'Payment':
        return 'payments';
      default:
        return 'bills';
    }
  }

//   Widget _buildStatusChip(String receiptStatus) {
//   final isPaid = status == 'paid';

//   return GestureDetector(
//     onTap: () async {
//   if (receiptStatus == 'Unpaid') {
//     final pickedDate = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime(2020),
//       lastDate: DateTime.now(),
//     );

//     if (pickedDate != null) {
//       await _updatereceiptStatus(
//         collection: collection,
//         docId: docId,
//         newStatus: 'Paid',
//         paidDate: pickedDate,
//       );
//     }
//   }
//    },
//   child: Container(

//     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),

//     child: Text(
//       isPaid ? 'Paid' : 'Unpaid',
//       style: isPaid? Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 11):Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 11),
//       ),
//   ),

//   );
// }

  //  FIXED: No overflow Row with Swipe Actions
  Widget _buildVoucherCard(Map<String, dynamic> voucher) {
    final docId = voucher['docId']?.toString() ?? '';
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    final collection = voucher['collection']?.toString() ?? 'bills';
    final voucherType = voucher['voucherType']?.toString() ?? 'Sales';
    final party = voucher['party']?.toString() ?? 'Unknown';
    final voucherNo = voucher['billNo']?.toString() ??
        voucher['paymentNo']?.toString() ??
        voucher['receiptNo']?.toString() ??
        voucher['purchaseNo']?.toString() ??
        'N/A';
    final clientName = voucher['clientName']?.toString() ??
        voucher['party']?.toString() ??
        'Unknown';
    final catagory = voucher['parentFolder']?.toString() ?? 'Unknown';
    final date = voucher['date']?.toString() ?? 'N/A';
    final amount = voucher['grandTotal']?.toString() ??
        voucher['amount']?.toString() ??
        '0';
    final receiptStatus = voucher['receiptStatus']?.toString() ?? 'Unpaid';
    final isFavorited = favoritedVouchers.contains(docId);
    // final isSelected = selectedVoucherIds.contains(docId);

    final isMobile = MediaQuery.of(context).size.width <= 800;

    // Card content widget
    final cardContent = Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(0),
      shadowColor: Colors.transparent,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          color:Theme.of(context).scaffoldBackgroundColor,

          borderRadius: BorderRadius.circular(0),
        ),
        child: GestureDetector(
          onSecondaryTap: () => _confirmDeleteVoucher(
            context,
            docId,
            voucherNo,
            collection,
            voucher,
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        clientName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontSize: 18,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          voucherNo,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(catagory,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontSize: 12)),
                    Text("₹ ${formatter.format(double.tryParse(amount) ?? 0)}",
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontSize: 16)),
                  ],
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(date,
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[600])),
                    Container(
                      padding: EdgeInsets.all(6),
                      child: Row(
                        children: [
                          Text(
                            "$voucherType  |  $party",
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                    fontSize: 13,
                                    color: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.color),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            onTap: () {
              final pdfUrl = (voucher['url'] ?? '').toString();
              final docId = voucher['docId']?.toString();
              final voucherType = voucher['voucherType']?.toString() ?? 'Sales';

              if (voucherType == 'Payment') {
                _showPaymentScreenshot(voucher);
                return;
              }

              if (pdfUrl.isNotEmpty) {
                if (widget.onOpenPdf != null) {
                  // Desktop path: delegate to parent to handle showing in pane
                  widget.onOpenPdf!(
                    pdfUrl,
                    'Voucher $voucherNo',
                    docId,
                    voucherType,
                  );
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PdfViewScreen(
                        pdfUrl: pdfUrl,
                        title: 'Voucher $voucherNo',
                        docId: docId,
                        voucherData: Map<String, dynamic>.from(voucher),
                      ),
                    ),
                  );
                }
              } else {
                CustomSnackBar.show(
                  context,
                  message: 'No PDF attached!',
                  type: SnackBarType.warning,
                );
              }
            },
            onLongPress: () {
              if (docId.isNotEmpty) {
                _confirmDeleteVoucher(
                    context, docId, voucherNo, collection, voucher);
              } else {
                CustomSnackBar.show(
                  context,
                  message: 'Cannot delete: missing document id',
                  type: SnackBarType.warning,
                );
              }
            },
          ),
        ),
      ),
    );

    return Container(
      key: _itemKeys.putIfAbsent(docId, () => GlobalKey()),
      margin: const EdgeInsets.only(bottom: 0),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.9,
                child: Container(
                  height: 1,
                  color: Theme.of(context).dividerColor.withAlpha(50),
                ),
              ),
            ),
          ),
          Dismissible(
            key: Key(docId),
            background: Container(
              color: Theme.of(context).primaryColor?.withAlpha(20),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Icon(Iconsax.send_1,
                      color: Theme.of(context).iconTheme.color?.withAlpha(200),
                      size: 26),
                ],
              ),
            ),
            secondaryBackground: Container(
              color: Theme.of(context).colorScheme.secondary?.withAlpha(10),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Iconsax.edit_2,
                      color: Theme.of(context).iconTheme.color?.withAlpha(200),
                      size: 26),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            dismissThresholds: const {
              DismissDirection.startToEnd: 0.5,
              DismissDirection.endToStart: 0.5,
            },
            confirmDismiss: (direction) async {
              // small debounce so very quick accidental swipes don't trigger
              await Future.delayed(const Duration(milliseconds: 60));

              if (direction == DismissDirection.startToEnd) {
                _clearSwipeIntent(docId);
                _shareVoucher(voucher);
                return false;
              } else if (direction == DismissDirection.endToStart) {
                _clearSwipeIntent(docId);
                _editVoucher(docId, voucher);
                return false;
              }
              return false;
            },
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (details) => _beginSwipeIntent(docId, details),
              onPointerMove: (details) => _updateSwipeIntent(docId, details),
              onPointerUp: (_) => _clearSwipeIntent(docId),
              onPointerCancel: (_) => _clearSwipeIntent(docId),
              child: cardContent,
            ),
          ),
        ],
      ),
    );
  }

  void _handleOpenPdf(String pdfUrl, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewScreen(pdfUrl: pdfUrl, title: title),
      ),
    );
  }

  void _showPaymentScreenshot(Map<String, dynamic> voucher) {
    final screenshotUrl = (voucher['paymentScreenshotUrl'] ?? '').toString();
    if (screenshotUrl.isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'No payment screenshot attached',
        type: SnackBarType.warning,
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(
                screenshotUrl,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset("assets/portf_emp.png", height: 200, width: 200),
          ],
      ),
    );
  }
}
