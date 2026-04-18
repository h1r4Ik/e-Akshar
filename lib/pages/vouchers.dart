import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/pages/pdfview_screen.dart'; //
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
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
      title: const Text('Confirm Deletion'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This voucher will be permanently deleted. Type the voucher number below to confirm:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'Voucher Number: ${widget.voucherNo}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A2D90),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmController,
            decoration: InputDecoration(
              hintText: 'Type "${widget.voucherNo}"',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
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
          child: const Text('Cancel'),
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
                ? Colors.red
                : Colors.grey,
          ),
          child: const Text(
            'Delete Permanently',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class Billing extends StatefulWidget {
  final void Function(
          String pdfUrl, String title, String? docId, String? voucherType)?
      onOpenPdf;
  const Billing({super.key, this.onOpenPdf});

  @override
  State<Billing> createState() => _BillingState();
}

class _BillingState extends State<Billing> {
  final _firestore = FirebaseFirestore.instance;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedVoucherType = 'All';
  late FocusNode _keyboardFocusNode;

  final ScrollController scrollController = ScrollController();
  double topOpacity = 0.0;
  double bottomOpacity = 0.0;

  void _updateShadows() {
    final maxExtent = scrollController.position.maxScrollExtent;
    final current = scrollController.position.pixels;
    final threshold = 50.0;

    setState(() {
      topOpacity = (current / threshold).clamp(0.0, 1.0);
      bottomOpacity = ((maxExtent - current) / threshold).clamp(0.0, 1.0);
    });
  }

  final List<String> voucherTypes = [
    'All',
    'Sales',
    'Purchase',
    'Receipt',
    'Payment',
    'Journal',
    'Contra',
    'Credit Note',
    'Debit Note'
  ];

  @override
  void initState() {
    super.initState();
    _keyboardFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.addListener(_updateShadows);
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    //  Dispose focus node
    super.dispose();
  }

  void _clearSearch() {
    setState(() {
      searchQuery = '';
      searchController.clear();
    });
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
        _navigateToVoucherScreen('Receipt');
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
  ) async {
    // First confirmation dialog
    final firstConfirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Delete Voucher'),
        content: Text(
            'Are you sure you want to delete voucher "$voucherNo"?\n\nThis action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (firstConfirm != true) return;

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
        await FirebaseFirestore.instance
            .collection(collection)
            .doc(docId)
            .delete();

        // Use a delayed callback to ensure overlay is ready
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              CustomSnackBar.show(
                context,
                message: 'Voucher deleted successfully',
                type: SnackBarType.error,
              );
            }
          });
        }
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
          title: Text("Saved Vouchers", style: AppWidget.boldTextFieldStyle()),
          actions: [
            if (MediaQuery.of(context).size.width < 600)
              IconButton(
                icon: const Icon(
                  Icons.add,
                  color: Color.fromARGB(255, 31, 31, 31),
                  size: 30,
                ),
                onPressed: () => _navigateToVoucherScreen('Receipt'),
                tooltip: 'Create New Voucher',
              ),
          ],
        ),
        body: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(
                  top: 12, left: 16, right: 16, bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Search vouchers',
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: _clearSearch,
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: isMobile
                          ? BorderRadius.circular(25)
                          : BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF8DC6FB)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    if (mounted) {
                      setState(() => searchQuery = value.trim().toLowerCase());
                    }
                  },
                ),
              ),
            ),
            // Filter tabs by voucher type
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: voucherTypes.map((type) {
                  final isSelected = selectedVoucherType == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedVoucherType = type;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color.fromARGB(255, 232, 244, 255)
                              : Colors.white,
                          border: Border.all(
                            color: const Color.fromARGB(255, 67, 67, 67),
                            width: 1,
                          ),
                          borderRadius: isMobile
                              ? BorderRadius.circular(25)
                              : BorderRadius.circular(10),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isSelected
                                ? Color(0xFF1A2D90)
                                : const Color.fromARGB(255, 109, 109, 109),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            // Search bar

            Expanded(
                child: Container(
                    margin: EdgeInsets.symmetric(vertical: 3, horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: isMobile
                          ? BorderRadius.circular(15)
                          : BorderRadius.circular(30),
                    ),
                    child: _buildBillsList())),
          ],
        ),
      ),
    );
  }

  Future<void> _shareVoucher(Map<String, dynamic> voucher) async {
    final pdfUrl = (voucher['url'] ?? '').toString();
    final voucherNo = voucher['billNo']?.toString() ??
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
      'Voucher #$voucherNo\nClient: $clientName\n\nAkshar Depo',
    );
  }

  Future<String?> _downloadPdf(String url, Map<String, dynamic> voucher) async {
    try {
      // Use temporary directory (works across all platforms including desktop)
      final directory = await getTemporaryDirectory();

      // Extract original filename with .pdf extension from URL
      final fileName = p.basename(url).toLowerCase();
      final voucherNo = voucher['billNo']?.toString() ??
          voucher['reciptNo']?.toString() ??
          voucher['purchaseNo']?.toString() ??
          DateTime.now().millisecondsSinceEpoch;
      final cleanFileName = fileName.endsWith('.pdf')
          ? fileName
          : 'Voucher_${voucher['clientName']}_$voucherNo.pdf';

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
      borderRadius:
          isMobile ? BorderRadius.circular(15) : BorderRadius.circular(30),
      child: Container(
        child: StreamBuilder<List<QuerySnapshot>>(
          stream: _getCombinedVouchersStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                  child: JumpingDots(
                color: Colors.grey,
                numberOfDots: 4,
                innerPadding: 4,
              ));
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

            // allVouchers.sort((a, b) {
            //   final dateA = a['createdAt'] as Timestamp?;
            //   final dateB = b['createdAt'] as Timestamp?;
            //   if (dateA == null || dateB == null) return 0;
            //   return dateB.compareTo(dateA);
            // });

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
                return voucherNo.contains(searchQuery) ||
                    clientName.contains(searchQuery);
              }).toList();
            }
            if (filtered.isEmpty) {
              return Center(
                  child: Text('No vouchers match your search',
                      style: TextStyle(color: Colors.grey[600])));
            }

            return Stack(
              children: [
                ListView.builder(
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
                      height: 28,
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
      case 'Receipt':
        return 'receipts';
      default:
        return 'bills';
    }
  }

//   Widget _buildStatusChip(String receiptStatus) {
//   final isPaid = status.toLowerCase() == 'paid';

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
//       style: isPaid? AppWidget.headerTextFieldStyle().copyWith(fontSize: 11):AppWidget.lightTextFieldStyle().copyWith(fontSize: 11),
//       ),
//   ),

//   );
// }

  //  FIXED: No overflow Row
  Widget _buildVoucherCard(Map<String, dynamic> voucher) {
    final docId = voucher['docId']?.toString() ?? '';
    final collection = voucher['collection']?.toString() ?? 'bills';
    final voucherType = voucher['voucherType']?.toString() ?? 'Sales';
    final party = voucher['party']?.toString() ?? 'Unknown';
    final voucherNo = voucher['billNo']?.toString() ??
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

    final isMobile = MediaQuery.of(context).size.width <= 800;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color.fromARGB(216, 224, 244, 251),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF8DC6FB), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                    padding: EdgeInsets.all(6),
                    child: Text(
                      "$voucherType on $date",
                      style: AppWidget.lightTextFieldStyle()
                          .copyWith(fontSize: 11),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(6),
                    child: Text(
                      "|",
                      style: AppWidget.lightTextFieldStyle()
                          .copyWith(fontSize: 11),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(6),
                    child: Text(
                      party,
                      style: AppWidget.lightTextFieldStyle()
                          .copyWith(fontSize: 11),
                    ),
                  ),
                  // _buildStatusChip(receiptStatus),
                ],
              ),
              isMobile
                  ? Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _shareVoucher(voucher);
                                },
                                child: Row(
                                  children: [
                                    Icon(Icons.share,
                                        color: AppWidget.lightTextDark,
                                        size: 16),
                                    const SizedBox(
                                      width: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.all(6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _editVoucher(docId, voucher);
                                },
                                child: Row(
                                  children: [
                                    Icon(Icons.edit,
                                        color: AppWidget.lightTextDark,
                                        size: 16),
                                    const SizedBox(
                                      width: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _shareVoucher(voucher);
                                },
                                child: Row(
                                  children: [
                                    Icon(Icons.share,
                                        color: AppWidget.lightTextDark,
                                        size: 16),
                                    const SizedBox(
                                      width: 4,
                                    ),
                                    Text(
                                      'Share',
                                      style: AppWidget.lightTextFieldStyle()
                                          .copyWith(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
            ],
          ),
          Material(
            elevation: 3,
            surfaceTintColor: const Color.fromARGB(216, 224, 244, 251),
            color: const Color.fromARGB(216, 224, 244, 251),
            borderRadius: BorderRadius.circular(12),
            shadowColor: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 255, 255, 255),
                borderRadius: BorderRadius.circular(12),

                boxShadow: [
                  // Top shadow
                  BoxShadow(
                    color: const Color.fromARGB(200, 0, 0, 0),
                    blurRadius: 4,
                    spreadRadius:
                        -4, // Negative spread equal to blur hides the side shadows
                    offset: Offset(0, -4), // Move it UP
                  ),
                  // Bottom shadow
                  BoxShadow(
                    color: const Color.fromARGB(200, 0, 0, 0),
                    blurRadius: 4,
                    spreadRadius:
                        -4, // Negative spread equal to blur hides the side shadows
                    offset: Offset(0, 4), // Move it DOWN
                  ),
                ],

                // border: Border(
                //     top: BorderSide(
                //   color: const Color.fromARGB(255, 73, 73, 73),
                //   width: 1,
                // )),
                // border: Border.Only(),
              ),
              child: GestureDetector(
                onSecondaryTap: () => _confirmDeleteVoucher(
                  context,
                  docId,
                  'Voucher #$voucherNo',
                  collection,
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              clientName,
                              style: AppWidget.settingTextFieldStyle().copyWith(
                                fontSize: 18,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            "Voucher No.: $voucherNo",
                            style: AppWidget.lightTextFieldStyle()
                                .copyWith(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),

                      // const SizedBox(height: 4),
                      // Row(
                      //   children: [
                      //     Flexible(
                      // ),],
                      // ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(catagory,
                              style: AppWidget.settingTextFieldStyle()
                                  .copyWith(fontSize: 12)),
                          Text("₹ $amount",
                              style: AppWidget.settingTextFieldStyle()
                                  .copyWith(fontSize: 16)),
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
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey[600])),
                          Container(
                            margin: EdgeInsets.only(
                              top: 3,
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: Colors.black45, width: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              voucherType,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                  onTap: () {
                    final pdfUrl = (voucher['url'] ?? '').toString();
                    final docId = voucher['docId']?.toString();
                    final voucherType =
                        voucher['voucherType']?.toString() ?? 'Sales';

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
                          context, docId, 'Voucher #$voucherNo', collection);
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset("assets/portf_emp.png", height: 200, width: 200),
          const SizedBox(height: 16),
          const Text('No vouchers yet. Press + or F2 to create one!',
              style: TextStyle(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }
}
