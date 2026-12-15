import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/pages/pdfview_screen.dart'; //
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
// removed unused imports
import 'package:iconsax/iconsax.dart';
import 'dart:ui';
import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:e_akshar/providers/account_provider.dart';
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
      title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(
          'Are you sure?',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
        ),
        const Icon(Iconsax.trash, color: Colors.red),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This voucher will be permanently deleted. Type the voucher number below to confirm:',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Voucher Number: ${widget.voucherNo}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFFE94B4B), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmController,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
            decoration: InputDecoration(
              hintText: '${widget.voucherNo}',
              hintStyle: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: Theme.of(context).secondaryHeaderColor),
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
              focusedBorder: OutlineInputBorder(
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
          child: const Text(
            'Cancel',
            style:
                TextStyle(fontWeight: FontWeight.normal, fontFamily: 'Roboto'),
          ),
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
                ? const Color(0xFFE94B4B)
                : Colors.grey,
            backgroundColor: Theme.of(context).cardColor.withAlpha(80),
            disabledForegroundColor: Colors.grey,
          ),
          child: const Text(
            'Delete Permanently',
            style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Roboto'),
          ),
        ),
      ],
    );
  }
}

class Vouchers extends StatefulWidget {
  final String? selectedDocId;
  final void Function(
    String pdfUrl,
    String title,
    String? docId,
    String? voucherType,
    Map<String, dynamic>? voucherData,
  )? onOpenPdf;
  const Vouchers({super.key, this.selectedDocId, this.onOpenPdf});

  @override
  State<Vouchers> createState() => _VouchersState();
}

class _VouchersState extends State<Vouchers>
    with SingleTickerProviderStateMixin {
  static const String _defaultAccountId = '';
  String accountName = '';
  String _accountId = _defaultAccountId;
  String? _selectedDesktopDocId;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedVoucherType = 'All';
  late FocusNode _keyboardFocusNode;
  late FocusNode _searchFocusNode;
  bool _showVoucherSearch = false;

  final ScrollController scrollController = ScrollController();
  final ScrollController _voucherTypeScrollController = ScrollController();
  late PageController _pageController;

  void _scrollToFilterChip(int index) {
    if (!_voucherTypeScrollController.hasClients) return;
    const double chipEstimatedWidth = 90.0;
    final screenWidth = MediaQuery.of(context).size.width;
    final targetOffset =
        (index * chipEstimatedWidth) - (screenWidth / 2) + (chipEstimatedWidth / 2);
    _voucherTypeScrollController.animateTo(
      targetOffset.clamp(
        0.0,
        _voucherTypeScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  double topOpacity = 0.0;
  double bottomOpacity = 0.0;
  bool showTotal = false;
  Timer? _debounceTimer;
  // New features state
  String sortBy = 'date'; // date, amount, name
  List<String> selectedVoucherIds = [];
  bool isSelectionMode = false;
  final Map<String, Map<String, dynamic>> _voucherLookupById = {};
  Map<String, Map<String, dynamic>> deletedVouchers = {};
  Set<String> favoritedVouchers = {};
  String? _activeSwipeDocId;
  Offset? _activeSwipeStartPosition;
  bool _activeSwipeAllowed = false;
  Stream<List<QuerySnapshot>>? _vouchersStream;
  double _totalSales = 0;
  double _totalReceipts = 0;
  double _totalPayment = 0;
  double _totalPurchase = 0;
  // Keys and overlay target for interactive demo
  final Map<String, GlobalKey> _itemKeys = {};
  late Animation<Offset> _cardOffset;
  late Animation<double> _handOpacity;
  int _demoCycle = 0;
  double _getVoucherAmount(Map<String, dynamic> voucher) {
    return double.tryParse(
          (voucher['grandTotal'] ??
                  voucher['amount'] ??
                  voucher['total'] ??
                  voucher['totalAmount'] ??
                  '0')
              .toString(),
        ) ??
        0.0;
  }

  DateTime _parseDate(dynamic d) {
    if (d is Timestamp) return d.toDate();
    if (d is String) {
      final parsed = DateTime.tryParse(d);
      if (parsed != null) return parsed;

      try {
        if (d.contains('/')) {
          final parts = d.split('/');
          return DateTime(
              int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        } else if (d.contains('-')) {
          final parts = d.split('-');
          if (parts[0].length == 4) {
            return DateTime(
                int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          }
          return DateTime(
              int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
      } catch (_) {}
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  List<Map<String, dynamic>> _applyVoucherFilters(
    List<Map<String, dynamic>> allVouchers, [
    String? filterType,
  ]) {
    var filtered = List<Map<String, dynamic>>.from(allVouchers);
    final targetType = filterType ?? selectedVoucherType;

    // Business Year Filter
    final accountProvider =
        Provider.of<AccountProvider>(context, listen: false);
    final businessYear = accountProvider.selectedBusinessYear;
    if (businessYear != 'All') {
      final parts = businessYear.split('-');
      if (parts.length == 2) {
        final startYear = int.tryParse(parts[0]);
        if (startYear != null) {
          final startRange = DateTime(startYear, 4, 1);
          final endRange = DateTime(startYear + 1, 3, 31, 23, 59, 59, 999);
          filtered = filtered.where((voucher) {
            final dateStr = voucher['date'] ?? voucher['createdAt'];
            final date = _parseDate(dateStr);
            return date
                    .isAfter(startRange.subtract(const Duration(seconds: 1))) &&
                date.isBefore(endRange.add(const Duration(seconds: 1)));
          }).toList();
        }
      }
    }

    if (targetType != 'All') {
      filtered = filtered
          .where(
            (voucher) =>
                (voucher['voucherType'] ?? '').toString() == targetType,
          )
          .toList();
    }

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      filtered = filtered.where((voucher) {
        final voucherNo = (voucher['billNo'] ??
                voucher['receiptNo'] ??
                voucher['purchaseNo'] ??
                voucher['paymentNo'] ??
                voucher['crNoteNo'] ??
                voucher['dbNoteNo'] ??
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

    switch (sortBy) {
      case 'amount':
        filtered.sort(
            (a, b) => _getVoucherAmount(b).compareTo(_getVoucherAmount(a)));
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
      case 'createdAt':
        filtered.sort((a, b) {
          final dateA = a['createdAt'] as Timestamp?;
          final dateB = b['createdAt'] as Timestamp?;
          if (dateA == null || dateB == null) return 0;
          return dateB.compareTo(dateA);
        });
        break;
      case 'date':
      default:
        filtered.sort((a, b) {
          final dateA = _parseDate(a['date'] ?? a['createdAt']);
          final dateB = _parseDate(b['date'] ?? b['createdAt']);
          return dateB.compareTo(dateA);
        });
    }

    return filtered;
  }

  Widget _buildSearchContainer() {
    return Container(
      margin: const EdgeInsets.only(top: 10, left: 12, right: 12, bottom: 3),
      child: SizedBox(
        width: double.infinity,
        child: TextField(
          controller: searchController,
          focusNode: _searchFocusNode,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
          decoration: InputDecoration(
            hintText: 'Search vouchers',
            hintStyle: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Theme.of(context).secondaryHeaderColor,
                    ),
                    onPressed: _clearSearch,
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).secondaryHeaderColor,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).secondaryHeaderColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).secondaryHeaderColor,
              ),
            ),
            filled: true,
            fillColor: Theme.of(context).cardColor.withAlpha(100),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onChanged: (value) {
            if (!mounted) return;
            if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
            _debounceTimer = Timer(const Duration(milliseconds: 300), () {
              setState(() {
                _showVoucherSearch = true;

                searchQuery = value.trim().toLowerCase();
              });
            });
          },
        ),
      ),
    );
  }

  Widget _buildVoucherTypeTotalBar(List<Map<String, dynamic>> filtered) {
    final totalAmount = filtered.fold<double>(
      0.0,
      (sum, voucher) => sum + _getVoucherAmount(voucher),
    );
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');

    return Padding(
      padding:
          const EdgeInsets.fromLTRB(12, 6, 12, 6), // decoration: BoxDecoration(
      //   color: Theme.of(context).cardColor.withAlpha(100),
      //   borderRadius: BorderRadius.circular(12),
      //   border: Border.all(
      //     color: Theme.of(context).secondaryHeaderColor.withAlpha(100),
      //   ),
      // ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        // decoration: BoxDecoration(
        //   color: Theme.of(context).cardColor.withAlpha(100),
        //   borderRadius: BorderRadius.circular(12),
        //   border: Border.all(
        //     color: Theme.of(context).secondaryHeaderColor.withAlpha(100),
        //   ),
        // ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$selectedVoucherType (${filtered.length})',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 17,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            Text(
              '₹ ${formatter.format(totalAmount)}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoucherAllTypeTotalBar(List<Map<String, dynamic>> vouchers) {
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');

    final isMobile = MediaQuery.of(context).size.width < 600;

    final types = [
      'Sales',
      'Purchase',
      'Receipt',
      'Payment',
      'Credit Note',
      'Debit Note',
    ];

    final totals = <String, double>{};
    final counts = <String, int>{};

    for (final type in types) {
      final items = vouchers
          .where((v) => (v['voucherType'] ?? '').toString() == type)
          .toList();

      counts[type] = items.length;
      totals[type] = items.fold<double>(
        0.0,
        (sum, v) => sum + _getVoucherAmount(v),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(12, isMobile ? 8 : 12, 12, 6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 5),
        // decoration: BoxDecoration(
        //   color: Theme.of(context).cardColor.withAlpha(100),
        //   borderRadius: BorderRadius.circular(12),
        //   border: Border.all(
        //     color: Theme.of(context).secondaryHeaderColor.withAlpha(100),
        //   ),
        // ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: types.map((type) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor.withAlpha(50),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$type (${counts[type]})',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  Text(
                    formatter.format(totals[type] ?? 0),
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTopHeader(List<Map<String, dynamic>> filtered) {
    final canScrollLeft = _voucherTypeScrollController.hasClients &&
        _voucherTypeScrollController.offset > 4;
    final canScrollRight = _voucherTypeScrollController.hasClients &&
        _voucherTypeScrollController.offset <
            _voucherTypeScrollController.position.maxScrollExtent - 4;

    return Column(
      children: [
        _buildSearchContainer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (mounted) {
                    setState(() {});
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _voucherTypeScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: voucherTypes.map((type) {
                      final isSelected = selectedVoucherType == type;
                      return GestureDetector(
                        onTap: () {
                          final index = voucherTypes.indexOf(type);
                          setState(() {
                            selectedVoucherType = type;
                          });
                          if (_pageController.hasClients &&
                              _pageController.page?.round() != index) {
                            _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                          _scrollToFilterChip(index);
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor.withAlpha(100),
                            border: Border.all(
                              color: isSelected
                                  ? (Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color ??
                                      Theme.of(context).colorScheme.onSurface)
                                  :Theme.of(context).dividerColor.withAlpha(70),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            type,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? Theme.of(context).textTheme.bodySmall?.color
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
              ),
              if (canScrollLeft)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width:35,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Theme.of(context).scaffoldBackgroundColor,
                            Theme.of(context)
                                .scaffoldBackgroundColor
                                .withAlpha(0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (canScrollRight)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 35,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            Theme.of(context).scaffoldBackgroundColor,
                            Theme.of(context)
                                .scaffoldBackgroundColor
                                .withAlpha(0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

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
    'Credit Note',
    'Debit Note',
    // 'Journal',
    // 'Contra',
  ];

  void _syncVoucherLookup(List<Map<String, dynamic>> vouchers) {
    _voucherLookupById
      ..clear()
      ..addEntries(
        vouchers
            .where((voucher) => voucher['docId'] != null)
            .map((voucher) => MapEntry(voucher['docId'].toString(), voucher)),
      );
  }

  Map<String, dynamic>? _getSelectedVoucher() {
    for (final docId in selectedVoucherIds.reversed) {
      final voucher = _voucherLookupById[docId];
      if (voucher != null) {
        return voucher;
      }
    }
    return null;
  }

  void _clearVoucherSelection() {
    setState(() {
      selectedVoucherIds.clear();
      isSelectionMode = false;
    });
  }

  void _selectVoucher(String docId) {
    setState(() {
      selectedVoucherIds
        ..clear()
        ..add(docId);
      isSelectionMode = true;
    });
  }

  Future<void> _handleAppBarVoucherAction(String action) async {
    final selectedVoucher = _getSelectedVoucher();
    if (selectedVoucher == null) {
      CustomSnackBar.show(
        context,
        message: 'Select a voucher first.',
        type: SnackBarType.warning,
      );
      return;
    }

    final docId = selectedVoucher['docId']?.toString() ?? '';
    final voucherNo = selectedVoucher['billNo']?.toString() ??
        selectedVoucher['paymentNo']?.toString() ??
        selectedVoucher['receiptNo']?.toString() ??
        selectedVoucher['purchaseNo']?.toString() ??
        selectedVoucher['crNoteNo']?.toString() ??
        selectedVoucher['dbNoteNo']?.toString() ??
        'N/A';
    final collection = selectedVoucher['collection']?.toString() ?? 'bills';

    switch (action) {
      case 'share':
        await _shareVoucher(selectedVoucher);
        _clearVoucherSelection();
        break;
      case 'edit':
        if (selectedVoucherIds.length != 1 || docId.isEmpty) {
          CustomSnackBar.show(
            context,
            message: 'Select only one voucher to edit.',
            type: SnackBarType.warning,
          );
          return;
        }
        _editVoucher(docId, selectedVoucher);
        _clearVoucherSelection();
        break;
      case 'delete':
        if (docId.isEmpty) {
          CustomSnackBar.show(
            context,
            message: 'Missing voucher id.',
            type: SnackBarType.warning,
          );
          return;
        }
        await _confirmDeleteVoucher(
          context,
          docId,
          voucherNo,
          collection,
          selectedVoucher,
        );
        _clearVoucherSelection();
        break;
    }
  }

  @override
  void initState() {
    super.initState();
    final initialIndex = voucherTypes.indexOf(selectedVoucherType);
    _pageController = PageController(
      initialPage: initialIndex >= 0 ? initialIndex : 0,
    );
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
    _voucherTypeScrollController.dispose();
    _pageController.dispose();
    //  Dispose focus node
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountProvider = context.watch<AccountProvider>();
    final accountId = accountProvider.activeAccountId;
    final activeAccount = accountProvider.activeAccountData;
    final resolvedName = activeAccount?['name']?.toString() ??
        activeAccount?['displayName']?.toString() ??
        activeAccount?['id']?.toString() ??
        '';
    if (_accountId != accountId ||
        accountName != resolvedName ||
        _vouchersStream == null) {
      _accountId = accountId;
      accountName = resolvedName;
      _vouchersStream = _getCombinedVouchersStream().asBroadcastStream();
      // setState is still needed so the UI reflects the new accountId/name
      setState(() {});
    }
  }

  // Swipe hint state
  bool _showSwipeHint = false;

  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);

  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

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
      await _accountCollection(collection).doc(docId).set(voucherData);
      if (mounted) {
        setState(() {
          deletedVouchers.remove(docId);
        });
        CustomSnackBar.show(
          context,
          message:
              '${voucherData['voucherType']} :  ${voucherData['billNo'] ?? voucherData['paymentNo'] ?? voucherData['receiptNo'] ?? voucherData['purchaseNo'] ?? 'Voucher'} restored',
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
    final storedType = voucherData['voucherType']?.toString();
    final voucherType = (storedType != null && storedType.isNotEmpty)
        ? storedType
        : ''; // Default to Sales if not specified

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
        await _accountCollection(collection).doc(docId).delete();
        final pdfUrl = voucherData['url']?.toString() ??
            voucherData['pdfUrl']?.toString() ??
            '';
        if (pdfUrl.isNotEmpty) {
          try {
            await FirebaseStorage.instance.refFromURL(pdfUrl).delete();
          } catch (e) {
            debugPrint('Error deleting PDF from storage: $e');
          }
        }
        if (!kDebugMode) {
          await AppNotificationService.instance.record(
            kind: AppNotificationKind.deleted,
            title:
                '$accountName: ${voucherData['voucherType']} $voucherNo deleted',
            body: '$voucherNo was deleted permanently.',
            source: 'Voucher List',
            payload: {
              'module': 'voucher',
              'collection': collection,
              'voucherType':
                  voucherData['voucherType']?.toString() ?? 'Unknown',
              'voucherId': docId,
            },
          );
        }
        // Use a delayed callback to ensure overlay is ready
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              CustomSnackBar.show(
                context,
                message: '${voucherData['voucherType']} $voucherNo deleted',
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
                message: '$accountName: Error deleting Voucher : $e',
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
    required Map<String, dynamic> voucherData,
  }) async {
    try {
      await _accountCollection(collection)
          .doc(docId)
          .update({'receiptStatus': newStatus});
      if (!kDebugMode) {
        await AppNotificationService.instance.record(
          kind: AppNotificationKind.updated,
          title:
              '$accountName: ${voucherData['voucherType']} ${voucherData['voucherNo']} marked as $newStatus',
          body: 'Voucher status changed to $newStatus.',
          source: 'Voucher List',
          payload: {
            'module': 'voucher',
            'collection': collection,
            'voucherType': 'Receipt',
            'voucherId': docId,
          },
        );
      }

      if (mounted) {
        CustomSnackBar.show(
          context,
          message:
              ' ${voucherData['voucherType']} ${voucherData['voucherNo']} marked as $newStatus',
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
    final accountProvider = context.watch<AccountProvider>();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyboardShortcut,
      child: PopScope(
        canPop: selectedVoucherIds.isEmpty,
        onPopInvoked: (didPop) {
          if (!didPop && selectedVoucherIds.isNotEmpty) {
            _clearVoucherSelection();
          }
        },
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
              if (selectedVoucherIds.isNotEmpty)
                IconButton(
                  icon: Icon(Iconsax.send_1,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Share',
                  onPressed: () => _handleAppBarVoucherAction('share'),
                ),

              if (selectedVoucherIds.isNotEmpty)
                IconButton(
                  icon: Icon(Iconsax.edit_2,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Edit',
                  onPressed: () => _handleAppBarVoucherAction('edit'),
                ),

              if (selectedVoucherIds.isNotEmpty)
                IconButton(
                  icon: const Icon(Iconsax.trash,
                      color: Color.fromARGB(255, 255, 17, 0)),
                  tooltip: 'Delete',
                  onPressed: () => _handleAppBarVoucherAction('delete'),
                ),
              if (selectedVoucherIds.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.close,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Clear selection',
                  onPressed: _clearVoucherSelection,
                ),
              if(selectedVoucherIds.isEmpty && _showVoucherSearch )
                IconButton(
              icon: Icon(Icons.close ,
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
               
              if (selectedVoucherIds.isEmpty)
                PopupMenuButton<String>(
                  icon: Icon(Iconsax.calendar_search,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Business Year',
                  onSelected: (value) {
                    accountProvider.setSelectedBusinessYear(value);
                  },
                  itemBuilder: (context) =>
                      accountProvider.availableBusinessYears.map((year) {
                    return PopupMenuItem<String>(
                      value: year,
                      child: Row(
                        children: [
                          Icon(
                            year == 'All'
                                ? Iconsax.calendar
                                : Iconsax.calendar_1,
                            size: 18,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 10),
                          Text(year == 'All' ? 'All Years' : 'FY $year'),
                          if (accountProvider.selectedBusinessYear == year) ...[
                            const Spacer(),
                            Icon(Icons.check,
                                size: 18,
                                color: Theme.of(context).primaryColor),
                          ]
                        ],
                      ),
                    );
                  }).toList(),
                ),
              if (selectedVoucherIds.isEmpty)
                PopupMenuButton<String>(
                  icon: Icon(Icons.sort,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Sort Vouchers',
                  onSelected: (value) {
                    setState(() {
                      sortBy = value;
                    });
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'date',
                      child: Row(
                        children: [
                          Icon(Iconsax.calendar_1,
                              size: 18,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color),
                          const SizedBox(width: 10),
                          const Text('Date'),
                          if (sortBy == 'date') ...[
                            const Spacer(),
                            Icon(Icons.check,
                                size: 18,
                                color: Theme.of(context).primaryColor),
                          ]
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'createdAt',
                      child: Row(
                        children: [
                          Icon(Iconsax.clock,
                              size: 18,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color),
                          const SizedBox(width: 10),
                          const Text('Generatied At'),
                          if (sortBy == 'createdAt') ...[
                            const Spacer(),
                            Icon(Icons.check,
                                size: 18,
                                color: Theme.of(context).primaryColor),
                          ]
                        ],
                      ),
                    ),
                  ],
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
                margin: isMobile
                    ? const EdgeInsets.only(top: 0)
                    : const EdgeInsets.only(top: 130),
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: voucherTypes.length,
                  onPageChanged: (index) {
                    if (selectedVoucherType != voucherTypes[index]) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() {
                            selectedVoucherType = voucherTypes[index];
                          });
                          _scrollToFilterChip(index);
                        }
                      });
                    }
                  },
                  itemBuilder: (context, index) {
                    return _buildBillsList(filterType: voucherTypes[index]);
                  },
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                left: 0,
                child: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 0, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(0),
                        color: const Color.fromARGB(8, 192, 190, 190),
                        border: Border(
                          bottom: BorderSide(
                            color: Theme.of(context).dividerColor.withAlpha(50),
                            width: 2,
                          ),
                        ),
                      ),
                      child: StreamBuilder<List<QuerySnapshot>>(
                        stream: _vouchersStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildTopHeader(const []);
                          }

                          final allVouchers = <Map<String, dynamic>>[];
                          for (final querySnapshot in snapshot.data!) {
                            for (final doc in querySnapshot.docs) {
                              final data = doc.data() as Map<String, dynamic>;
                              allVouchers.add({
                                ...data,
                                'docId': doc.id,
                                'collection': _getCollectionName(
                                    data['voucherType'] ?? ''),
                              });
                            }
                          }

                          final filtered = _applyVoucherFilters(allVouchers);
                          _syncVoucherLookup(filtered);
                          return _buildTopHeader(filtered);
                        },
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeInOutCubic,
                bottom: showTotal ? selectedVoucherType == 'All' ? bottomInset + 340 :bottomInset + 80 : bottomInset + 15,
                right: 10,
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
                child:
                ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(50),
                        color:  const Color.fromARGB(15, 192, 190, 190),
                        border: Border.all(
                          color: Theme.of(context).dividerColor.withAlpha(50),
                          width: 2,
                        ),
                      ),
                      child: GestureDetector(
                        onTap: () => setState(() {
                          showTotal = !showTotal;
                        }),
                        child: AnimatedRotation(
                          turns: showTotal ? 0.5 : 0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOutCubic,
                          child: Icon(
                            showTotal
                                ? Icons.close
                                : Iconsax.arrow_down_1,
                            size: 25,
                            color: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeInOutCubic,
                bottom: showTotal ? bottomInset + 10 : bottomInset + 220,
                right: 10,
                left: 10,
                child: IgnorePointer(
                  ignoring: !showTotal,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: showTotal ? 1 : 0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: ClipRRect(
                       borderRadius: BorderRadius.circular(50),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                            sigmaX: 15, sigmaY: 15),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 0,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(50),
                                            color: Theme.of(context)
                                                .colorScheme
                                                .secondary
                                                .withAlpha(30),
                                            border: Border(
                                              top: BorderSide(
                                                color: Theme.of(context)
                                                    .dividerColor
                                                    .withAlpha(50),
                                                width: 2,
                                              ),
                                            ),
                                          ),
                          child: StreamBuilder<List<QuerySnapshot>>(
                            stream: _vouchersStream,
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                if (selectedVoucherType == 'All') {
                                  return _buildVoucherAllTypeTotalBar(const []);
                                }
                                return _buildVoucherTypeTotalBar(const []);
                              }

                              final allVouchers = <Map<String, dynamic>>[];
                              for (final querySnapshot in snapshot.data!) {
                                for (final doc in querySnapshot.docs) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  allVouchers.add({
                                    ...data,
                                    'docId': doc.id,
                                    'collection': _getCollectionName(
                                        data['voucherType'] ?? ''),
                                  });
                                }
                              }

                              final filtered = _applyVoucherFilters(allVouchers);
                              _syncVoucherLookup(filtered);
                              if (selectedVoucherType == 'All') {
                                return _buildVoucherAllTypeTotalBar(filtered);
                              }

                              return _buildVoucherTypeTotalBar(filtered);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),),
            ],
          ),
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

  Widget _buildBillsList({String? filterType}) {
    final targetType = filterType ?? selectedVoucherType;
    final isMobile = MediaQuery.of(context).size.width <= 800;
    return ClipRRect(
      child: Container(
        child: StreamBuilder<List<QuerySnapshot>>(
          stream: _vouchersStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.only(top: 130),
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
            for (final querySnapshot in snapshot.data!) {
              for (final doc in querySnapshot.docs) {
                final data = doc.data() as Map<String, dynamic>;
                allVouchers.add({
                  ...data,
                  'docId': doc.id,
                  'collection': _getCollectionName(data['voucherType'] ?? ''),
                });
              }
            }

            if (allVouchers.isEmpty) return _buildEmptyState();
            final filtered = _applyVoucherFilters(allVouchers, targetType);
            _syncVoucherLookup(filtered);

            if (filtered.isEmpty) {
              return Center(
                child: Text(
                  targetType == 'All'
                      ? 'No vouchers match your search'
                      : 'No $targetType vouchers found',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              );
            }

            final activeSelectedDocId = widget.selectedDocId ?? _selectedDesktopDocId;
            final isDesktop = !isMobile;

            if (isDesktop && activeSelectedDocId != null && activeSelectedDocId.isNotEmpty) {
              final selectedIndex = filtered.indexWhere(
                (v) => (v['docId']?.toString() ?? '') == activeSelectedDocId,
              );

              if (selectedIndex != -1) {
                final selectedVoucher = filtered[selectedIndex];
                final otherVouchers = List<Map<String, dynamic>>.from(filtered)
                  ..removeAt(selectedIndex);

                return Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.15),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.push_pin,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'SELECTED VOUCHER',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _buildVoucherCard(selectedVoucher, isSticky: true),
                        ],
                      ),
                    ),
                    const Divider(height: 1, thickness: 1),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 0, bottom: 20),
                        itemCount: otherVouchers.length,
                        itemBuilder: (context, index) {
                          final voucher = otherVouchers[index];
                          return _buildVoucherCard(voucher);
                        },
                      ),
                    ),
                  ],
                );
              }
            }

            return Stack(
              children: [
                ListView.builder(
                  padding: isMobile
                              ? const EdgeInsets.only(top: 130)
                              : const EdgeInsets.only(top: 0),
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
        _accountCollection('bills').orderBy('billNo', descending: true).get(),
        _accountCollection('receipts')
            .orderBy('receiptNo', descending: true)
            .get(),
        _accountCollection('payments')
            .orderBy('paymentNo', descending: true)
            .get(),
        _accountCollection('purchases')
            .orderBy('purchaseNo', descending: true)
            .get(),
        _accountCollection('credit_notes')
            .orderBy('crNoteNo', descending: true)
            .get(),
        _accountCollection('debit_notes')
            .orderBy('dbNoteNo', descending: true)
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
      case 'Credit Note':
        return 'credit_notes';
      case 'Debit Note':
        return 'debit_notes';
      default:
        return 'bills';
    }
  }

  //  FIXED: No overflow Row with Swipe Actions
  Widget _buildVoucherCard(Map<String, dynamic> voucher, {bool isSticky = false}) {
    final docId = voucher['docId']?.toString() ?? '';
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    final voucherType = voucher['voucherType']?.toString();
    final party = voucher['party']?.toString() ?? 'Unknown';
    final voucherNo = voucher['billNo']?.toString() ??
        voucher['paymentNo']?.toString() ??
        voucher['receiptNo']?.toString() ??
        voucher['purchaseNo']?.toString() ??
        voucher['crNoteNo']?.toString() ??
        voucher['dbNoteNo']?.toString() ??
        'N/A';
    final clientName = voucher['clientName']?.toString() ??
        voucher['party']?.toString() ??
        'Unknown';
    final catagory = voucher['parentFolder']?.toString() ?? 'Unknown';
    final date = voucher['date']?.toString() ?? 'N/A';
    final amount = voucher['grandTotal']?.toString() ??
        voucher['amount']?.toString() ??
        voucher['total']?.toString() ??
        '0';
    final isCardSelected = isSticky || selectedVoucherIds.contains(docId);

    // Card content widget
    final cardContent = Material(
      elevation: isSticky ? 4 : 3,
      borderRadius: BorderRadius.circular(0),
      shadowColor: Colors.transparent,
      color: isSticky
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
          : isCardSelected
              ? Theme.of(context).primaryColor.withAlpha(10)
              : Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          color: isSticky
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
              : isCardSelected
                  ? Theme.of(context).colorScheme.secondary.withAlpha(40)
                  : Theme.of(context).scaffoldBackgroundColor,
          border: isSticky
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.6),
                  width: 1.5,
                )
              : null,
          borderRadius: BorderRadius.circular(0),
        ),
        child: GestureDetector(
          onSecondaryTap: () {
            if (docId.isNotEmpty) {
              _selectVoucher(docId);
            } else {
              CustomSnackBar.show(
                context,
                message: 'Cannot show menu: missing document id',
                type: SnackBarType.warning,
              );
            }
          },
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
                            "$voucherType",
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
                          if (party.isNotEmpty &&
                              party.toLowerCase() != 'unknown') ...[
                            const SizedBox(width: 8),
                            Text(
                              "| $party",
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
              final voucherType = voucher['voucherType']?.toString() ?? '';

              if (voucherType == 'Payment') {
                _showPaymentScreenshot(voucher);
                return;
              }

              if (pdfUrl.isNotEmpty) {
                if (widget.onOpenPdf != null) {
                  setState(() {
                    _selectedDesktopDocId = docId;
                  });
                  // Desktop path: delegate to parent to handle showing in pane
                  widget.onOpenPdf!(
                    pdfUrl,
                    'Voucher $voucherNo',
                    docId,
                    voucherType,
                    voucher,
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
                _selectVoucher(docId);
              } else {
                CustomSnackBar.show(
                  context,
                  message: 'Cannot show menu: missing document id',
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
          cardContent,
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
