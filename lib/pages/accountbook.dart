// ignore_for_file: unused_element, unused_local_variable
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path/path.dart' as p;
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'package:cross_file/cross_file.dart';
import 'package:path_provider/path_provider.dart';

class AccountBook extends StatefulWidget {
  final void Function(
          String pdfUrl, String title, String? docId, String? voucherType)?
      onOpenPdf;
  const AccountBook({super.key, this.onOpenPdf});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

class _AccountBookState extends State<AccountBook> {
  String _selectedLedgerId = '';
  String _selectedLedgerName = '';
  List<Map<String, dynamic>> _ledgers = [];
  List<Map<String, dynamic>> _transactions = [];
  late FocusNode _ledgerSearchFocusNode;
  bool _isLoading = true;
  double _openingBalance = 0;
  double _closingBalance = 0;
  String _ledgerSearchQuery = ''; // ✅ NEW
  late TextEditingController _ledgerSearchController; // ✅ NEW
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  List<Map<String, dynamic>> _filteredTransactions = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _ledgerSearchController = TextEditingController();
    _ledgerSearchFocusNode = FocusNode();
    _loadLedgers();
  }

  @override
  void dispose() {
    _ledgerSearchController.dispose();
    _ledgerSearchFocusNode.dispose(); // ✅ Dispose
    super.dispose();
  }

// Add these methods to your _AccountBookState class:

// Add this method to show the filter popup
  Future<void> _showFilterDialog() async {
    DateTime? tempStartDate = _filterStartDate;
    DateTime? tempEndDate = _filterEndDate;

    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.filter_list,
                    color: Color(0xFF1A2D90),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Filter by Date Range',
                    style: AppWidget.boldTextFieldStyle().copyWith(
                      fontSize: 18,
                      color: const Color(0xFF1A2D90),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Start Date Field
                    GestureDetector(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: tempStartDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF1A2D90),
                                  onPrimary: Colors.white,
                                  surface: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );

                        if (picked != null) {
                          setDialogState(() {
                            tempStartDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFF8DC6FB),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.white,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Color(0xFF1A2D90),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'From Date',
                                    style: AppWidget.lightTextFieldStyle()
                                        .copyWith(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tempStartDate == null
                                        ? 'Select start date'
                                        : '${tempStartDate!.day.toString().padLeft(2, '0')}/${tempStartDate!.month.toString().padLeft(2, '0')}/${tempStartDate!.year}',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      fontSize: 14,
                                      color: tempStartDate == null
                                          ? Colors.grey[400]
                                          : const Color(0xFF1A2D90),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (tempStartDate != null)
                              IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    tempStartDate = null;
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // End Date Field
                    GestureDetector(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: tempEndDate ?? DateTime.now(),
                          firstDate: tempStartDate ?? DateTime(2020),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF1A2D90),
                                  onPrimary: Colors.white,
                                  surface: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );

                        if (picked != null) {
                          setDialogState(() {
                            tempEndDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFF8DC6FB),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.white,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Color(0xFF1A2D90),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'To Date',
                                    style: AppWidget.lightTextFieldStyle()
                                        .copyWith(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tempEndDate == null
                                        ? 'Select end date'
                                        : '${tempEndDate!.day.toString().padLeft(2, '0')}/${tempEndDate!.month.toString().padLeft(2, '0')}/${tempEndDate!.year}',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      fontSize: 14,
                                      color: tempEndDate == null
                                          ? Colors.grey[400]
                                          : const Color(0xFF1A2D90),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (tempEndDate != null)
                              IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    tempEndDate = null;
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                // Reset Button
                TextButton(
                  onPressed: () {
                    setDialogState(() {
                      tempStartDate = null;
                      tempEndDate = null;
                    });
                    Navigator.of(dialogContext).pop();
                    _resetDateFilter();
                  },
                  child: Text(
                    'Reset',
                    style: AppWidget.boldTextFieldStyle().copyWith(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ),
                // Cancel Button
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(
                    'Cancel',
                    style: AppWidget.boldTextFieldStyle().copyWith(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ),
                // Apply Button
                ElevatedButton(
                  onPressed: () {
                    if (tempStartDate == null || tempEndDate == null) {
                      CustomSnackBar.show(
                        context,
                        message: 'Please select both start and end dates',
                        type: SnackBarType.warning,
                      );
                      return;
                    }

                    if (tempStartDate!.isAfter(tempEndDate!)) {
                      CustomSnackBar.show(
                        context,
                        message: 'Start date must be before end date',
                        type: SnackBarType.error,
                      );
                      return;
                    }

                    setState(() {
                      _filterStartDate = tempStartDate;
                      _filterEndDate = tempEndDate;
                    });

                    Navigator.of(dialogContext).pop();
                    _applyDateFilter();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A2D90),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    'Apply',
                    style: AppWidget.boldTextFieldStyle().copyWith(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

// Date picker for start date
  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _filterStartDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1A2D90),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _filterStartDate) {
      setState(() {
        _filterStartDate = picked;
      });
    }
  }

// Date picker for end date
  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _filterEndDate ?? DateTime.now(),
      firstDate: _filterStartDate ?? DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1A2D90),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _filterEndDate) {
      setState(() {
        _filterEndDate = picked;
      });
    }
  }

// Apply date filter
  void _applyDateFilter() {
    if (_filterStartDate == null || _filterEndDate == null) {
      CustomSnackBar.show(
        context,
        message: 'Please select both start and end dates',
        type: SnackBarType.warning,
      );
      return;
    }

    if (_filterStartDate!.isAfter(_filterEndDate!)) {
      CustomSnackBar.show(
        context,
        message: 'Start date must be before end date',
        type: SnackBarType.error,
      );
      return;
    }

    setState(() {
      _filteredTransactions = _transactions.where((transaction) {
        final transactionDate = transaction['sortDate'] as DateTime;
        return transactionDate
                .isAfter(_filterStartDate!.subtract(const Duration(days: 1))) &&
            transactionDate
                .isBefore(_filterEndDate!.add(const Duration(days: 1)));
      }).toList();

      // Recalculate closing balance for filtered transactions
      double filteredBalance = _openingBalance;
      for (var transaction in _filteredTransactions) {
        filteredBalance += (transaction['debit'] as double) -
            (transaction['credit'] as double);
      }
      _closingBalance = filteredBalance;

      // Update transactions to show filtered ones
      _transactions = _filteredTransactions;
    });

    CustomSnackBar.show(
      context,
      message: 'Filter applied successfully',
      type: SnackBarType.success,
    );
  }

// Reset date filter
  void _resetDateFilter() {
    setState(() {
      _filterStartDate = null;
      _filterEndDate = null;
      _filteredTransactions = [];
    });

    // Reload all transactions
    _loadTransactions();

    CustomSnackBar.show(
      context,
      message: 'Filter reset',
      type: SnackBarType.info,
    );
  }

// Build ledger details card
  Widget _buildLedgerDetailsCard() {
    if (_selectedLedgerName.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedLedger = _ledgers.firstWhere(
      (ledger) => ledger['id'] == _selectedLedgerId,
      orElse: () => {
        'name': _selectedLedgerName,
        'address': '',
        'gstin': '',
        'contact': '',
      },
    );

    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20,bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:  const Color.fromARGB(255, 86, 86, 86),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedLedger['name'],
                      style: AppWidget.boldTextFieldStyle().copyWith(
                        fontSize: 16,
                        color: const Color(0xFF1A2D90),
                      ),
                    ),
                    if (selectedLedger['city'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          selectedLedger['city'],
                          style: AppWidget.boldTextFieldStyle().copyWith(
                            fontSize: 13,
                            color: const Color.fromARGB(255, 52, 52, 52),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              if (selectedLedger['gstin'].toString().isNotEmpty) ...[
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'GSTIN',
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 13,
                              color: const Color.fromARGB(255, 52, 52, 52),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            selectedLedger['gstin'],
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 14,
                              color: const Color(0xFF1A2D90),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
                if (selectedLedger['contact'].toString().isNotEmpty) ...[
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Contact',
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 13,
                              color: const Color.fromARGB(255, 52, 52, 52),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            selectedLedger['contact'],
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 14,
                              color: const Color(0xFF1A2D90),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
          
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadLedgers() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('ledgers').get();

      final ledgers = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name']?.toString() ?? 'Unknown',
          'openingBalance': (data['openingBalance'] ?? 0).toDouble(),
          'address': data['address']?.toString() ?? '',
          'city': data['city']?.toString() ?? '',
          'pin': data['pin']?.toString() ?? '',
          'state': data['state']?.toString() ?? '',
          'contact': data['contact']?.toString() ?? '',
          'gstin': data['salesTaxNo']?.toString() ?? '',
        };
      }).toList();

      setState(() {
        _ledgers = ledgers;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading ledgers: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTransactions() async {
    if (_selectedLedgerId.isEmpty) return;

    try {
      setState(() => _isLoading = true);

      final transactions = <Map<String, dynamic>>[];
      double runningBalance = _openingBalance;

      // Fetch bills (Debit transactions)
      final billsSnapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .get();

      // Fetch payments (Credit transactions)
      final paymentsSnapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .get();

      final allEntries = <Map<String, dynamic>>[];

      // ✅ FIXED: Bills with null safety
      for (var doc in billsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final pdfUrl = data['url']?.toString() ?? '';
        final isDebit = voucherType == 'Sales' || voucherType == 'Debit Note';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['billNo']?.toString() ?? 'N/A',
          'description':
              _getVoucherDescription(voucherType, data['billNo']?.toString()),
          'voucherType': voucherType,
          'debit': isDebit ? amount : 0.0,
          'credit': isDebit ? 0.0 : amount,
          'docId': doc.id,
          'collection': 'bills',
          'pdfUrl': pdfUrl,
        });
      }

      // ✅ FIXED: Payments with null safety
      for (var doc in paymentsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Payment';
        final amount = ((data['amount'] as num?)?.toDouble() ?? 0);
        final pdfUrl = data['url']?.toString() ?? '';
        final isCredit = voucherType == 'Payment' || voucherType == 'Receipt';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['voucherNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['voucherNo']?.toString()),
          'voucherType': voucherType,
          'debit': isCredit ? 0.0 : amount,
          'credit': isCredit ? amount : 0.0,
          'docId': doc.id,
          'collection': 'payments',
          'pdfUrl': pdfUrl,
        });
      }

      // Sort by date
      allEntries.sort((a, b) =>
          (a['sortDate'] as DateTime).compareTo(b['sortDate'] as DateTime));

      // Calculate running balance
      for (var entry in allEntries) {
        runningBalance +=
            (entry['debit'] as double) - (entry['credit'] as double);
        transactions.add({
          ...entry,
          'balance': runningBalance,
        });
      }

      setState(() {
        _transactions = transactions;
        _closingBalance = runningBalance;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading transactions: $e');
      setState(() => _isLoading = false);
    }
  }

  // ✅ SEARCH FIELD WITH RESULTS
  Widget _buildLedgerSearchField() {
    // Local filter for instant search
    final filteredLedgers = _ledgers.where((ledger) {
      final name = ledger['name'].toString().toLowerCase();
      return name.contains(_ledgerSearchQuery.toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search Input
        if (_searching)
          Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: Color.fromARGB(255, 96, 96, 96), width: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _ledgerSearchController,
              focusNode: _ledgerSearchFocusNode,
              decoration: InputDecoration(
                hintText: _selectedLedgerName.isEmpty
                    ? 'Search a ledger...'
                    : _selectedLedgerName,
                prefixIcon: const Icon(Icons.search, color: Color(0xFF1A2D90)),
                suffixIcon: _ledgerSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: _clearLedgerSearch,
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                filled: false,
              ),
              onChanged: (value) {
                setState(() {
                  _ledgerSearchQuery = value;
                });
              },
            ),
          ),
        if (_ledgerSearchQuery.isNotEmpty && filteredLedgers.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            margin: const EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: 20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
              border: Border.all(color: const Color(0xFF8DC6FB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredLedgers.length,
              itemBuilder: (context, index) {
                final ledger = filteredLedgers[index];
                final balance = ledger['openingBalance'].toStringAsFixed(2);

                return ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF1A2D90).withOpacity(0.1),
                    child: Text(
                      ledger['name'][0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF1A2D90),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    ledger['name'],
                    style: AppWidget.lightTextFieldStyle().copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text('₹ $balance'),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Colors.grey[400],
                  ),
                  onTap: () {
                    _selectLedger(ledger);
                  },
                );
              },
            ),
          ),

        if (!_searching) const SizedBox(height: 10),
        _buildLedgerDetailsCard(),
        // ✅ Results Dropdown (shows when searching)
      ],
    );
  }

// ✅ SELECT LEDGER METHOD
  void _selectLedger(Map<String, dynamic> ledger) {
    setState(() {
      _selectedLedgerId = ledger['id'] as String;
      _selectedLedgerName = ledger['name'] as String;
      _openingBalance = ledger['openingBalance'] as double;
      _ledgerSearchQuery = ''; // Clear search
      _ledgerSearchController.clear();
      _searching = false; // Automatically close search bar
    });
    _loadTransactions();
  }

// ✅ CLEAR SEARCH
  void _clearLedgerSearch() {
    setState(() {
      _ledgerSearchQuery = '';
      _ledgerSearchController.clear();
    });
  }

  // ✅ FIXED: Helper methods with null safety
  String _getVoucherDescription(String voucherType, String? voucherNo) {
    final no = voucherNo ?? 'N/A';
    switch (voucherType) {
      case 'Sales':
        return 'Sales Invoice #$no';
      case 'Payment':
        return 'Payment Receipt #$no';
      case 'Receipt':
        return 'Cash Receipt #$no';
      case 'Purchase':
        return 'Purchase Bill #$no';
      case 'Credit Note':
        return 'Credit Note #$no';
      case 'Debit Note':
        return 'Debit Note #$no';
      case 'Journal':
        return 'Journal Entry #$no';
      case 'Contra':
        return 'Contra Entry #$no';
      default:
        return '$voucherType #$no';
    }
  }

  DateTime _parseDate(String dateStr) {
    if (dateStr.isEmpty) return DateTime.now();

    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // year
          int.parse(parts[1]), // month
          int.parse(parts[0]), // day
        );
      }
    } catch (e) {
      debugPrint('Date parse error: $e');
    }
    return DateTime.now();
  }

  Future<void> _printLedgerAccount() async {
    if (_transactions.isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'No Transactions to Print',
        type: SnackBarType.warning,
      );
      return;
    }

    try {
      final pdf = pw.Document();

      // Get ledger details
      final selectedLedger = _ledgers.firstWhere(
        (ledger) => ledger['id'] == _selectedLedgerId,
        orElse: () => {'name': _selectedLedgerName, 'address': '','city':'','pin':'','state':'' ,'gstin': ''},
      );

      // Calculate totals
      final totalDebit = _transactions.fold<double>(
          0, (sum, t) => sum + (t['debit'] as double));
      final totalCredit = _transactions.fold<double>(
          0, (sum, t) => sum + (t['credit'] as double));

      // Get date range
      final firstDate = _transactions.isNotEmpty
          ? _transactions.first['date']?.toString() ?? ''
          : '';
      final lastDate = _transactions.isNotEmpty
          ? _transactions.last['date']?.toString() ?? ''
          : '';

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(30),
          header: (context) =>
              _buildLedgerHeader(selectedLedger, firstDate, lastDate),
          footer: (context) => pw.Container(
            alignment: pw.Alignment.centerRight,
            padding: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'Page ${context.pageNumber}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          build: (context) => [
            _buildLedgerTable(totalDebit, totalCredit),
          ],
        ),
      );

      // Show print/save dialog
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name:
            'Ledger_${_selectedLedgerName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Ledger account ready to print/save',
          type: SnackBarType.info,
        );
      }
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'An unknown error occurred! : $e',
          type: SnackBarType.error,
        );
      }
    }
  }

Future<void> _shareLedgerAccount() async {
  if (_transactions.isEmpty) {
    CustomSnackBar.show(
      context,
      message: 'No Transactions to Share',
      type: SnackBarType.warning,
    );
    return;
  }

  CustomSnackBar.show(
    context,
    message: 'Preparing to Share...',
    type: SnackBarType.info,
  );

  try {
    final pdf = pw.Document();

    // Get ledger details
    final selectedLedger = _ledgers.firstWhere(
      (ledger) => ledger['id'] == _selectedLedgerId,
      orElse: () => {
        'name': _selectedLedgerName,
        'address': '',
        'city': '',
        'pin': '',
        'state': '',
        'gstin': ''
      },
    );

    // Calculate totals
    final totalDebit = _transactions.fold<double>(
        0, (sum, t) => sum + (t['debit'] as double));
    final totalCredit = _transactions.fold<double>(
        0, (sum, t) => sum + (t['credit'] as double));

    // Get date range
    final firstDate = _transactions.isNotEmpty
        ? _transactions.first['date']?.toString() ?? ''
        : '';
    final lastDate = _transactions.isNotEmpty
        ? _transactions.last['date']?.toString() ?? ''
        : '';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        header: (context) =>
            _buildLedgerHeader(selectedLedger, firstDate, lastDate),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Page ${context.pageNumber}',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
        build: (context) => [
          _buildLedgerTable(totalDebit, totalCredit),
        ],
      ),
    );

    // Save PDF locally using same pattern as _downloadPdf
    final localPath = await _savePdfLocally(pdf);
    
    if (localPath != null) {
      await Share.shareXFiles(
        [XFile(localPath, mimeType: 'application/pdf')],
        text: 'Ledger Account - $_selectedLedgerName\nShared from Akshar Depo',
        subject: 'Ledger Account - $_selectedLedgerName',
      );

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Sharing PDF...',
          type: SnackBarType.success,
        );
      }
    } else {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Failed to prepare PDF for sharing',
          type: SnackBarType.error,
        );
      }
    }
  } catch (e) {
    debugPrint('Share failed: $e');
    if (mounted) {
      CustomSnackBar.show(
        context,
        message: 'Share failed: $e',
        type: SnackBarType.error,
      );
    }
  }
}

Future<String?> _savePdfLocally(pw.Document pdf) async {
  try {
    final directory = await getTemporaryDirectory();
    final cleanFileName = 'Ledger_${_selectedLedgerName}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    
    final file = File(p.join(directory.path, cleanFileName));
    final bytes = await pdf.save();
    
    await file.writeAsBytes(bytes);
    debugPrint('✅ PDF saved: ${file.absolute.path}');
    return file.absolute.path; // ✅ Absolute path for desktop
  } catch (e) {
    debugPrint('❌ PDF save failed: $e');
  }
  return null;
}


// Header with company info and ledger details
  static pw.Widget _buildLedgerHeader(
    Map<String, dynamic> ledger,
    String startDate,
    String endDate,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // Company Header
        pw.Container(
          alignment: pw.Alignment.center,
          child: pw.Column(
            children: [
              pw.Text(
                'Akshar Depo',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'F-135, Sumel-11, Opp. Namaskar Circle',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                'Shahibaug, Ahmedabad',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                'Gujrat - 380004',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                'Contact : 9879929270 / 9408890989',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                'E-Mail : aksharenterprise.ahd@gmail.com',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                width: 250,
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(width: 0.5, color: PdfColors.black),
                  ),
                ),
              )
            ],
          ),
        ),
        pw.SizedBox(height: 8),

        // Ledger Name Section
        pw.Container(
          alignment: pw.Alignment.center,
          child: pw.Column(
            children: [
              pw.Text(
                ledger['name'] ?? 'Unknown Ledger',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Ledger Account',
                style: const pw.TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 6),

        // Address
        if ((ledger['address']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              ledger['address'],
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),



        pw.SizedBox(height: 4),

        if ((ledger['city']?.toString() ?? ''  ).isNotEmpty && (ledger['pin']?.toString() ?? '').isNotEmpty&& (ledger['state']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              ledger['city'] + '-' + ledger['pin'] + ',' + ledger['state'] ,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),

        // Address
        if ((ledger['msmeRg']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              "MSME Reg.No.: ${ledger['msmeRg']}",
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        pw.SizedBox(height: 4),
        // Address
        if ((ledger['contact']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              "Contact: ${ledger['contact']}",
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        pw.SizedBox(height: 4),
        if ((ledger['email']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              "Email: ${ledger['email']}",
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),

        pw.SizedBox(height: 10),

        // Date Range
        pw.Container(
          alignment: pw.Alignment.center,
          child: pw.Text(
            '$startDate to $endDate',
            style: const pw.TextStyle(fontSize: 12),
          ),
        ),

        pw.SizedBox(height: 10),
      ],
    );
  }

// Main ledger table
  pw.Widget _buildLedgerTable(double totalDebit, double totalCredit) {
    // Group transactions by date for redundancy removal
    String? lastDate;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // Header Row with underline
        pw.Container(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(width: 0.5, color: PdfColors.black),
              top: pw.BorderSide(width: 0.5, color: PdfColors.black),
            ),
          ),
          padding: const pw.EdgeInsets.all(2),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 15,
                child: pw.Text(
                  'Date',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 30,
                child: pw.Text(
                  'Particulars',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 20,
                child: pw.Text(
                  'Vch Type',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 15,
                child: pw.Text(
                  'Vch No.',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    'Debit',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    'Credit',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        pw.SizedBox(height: 6),

        // Data Rows
        ..._transactions.map((transaction) {
          final date = transaction['date']?.toString() ?? '-';
          final description = transaction['description']?.toString() ?? '-';
          final voucherType = transaction['voucherType']?.toString() ?? '-';
          final voucherNo = transaction['voucherNo']?.toString() ?? '-';
          final debit = (transaction['debit'] as num?)?.toDouble() ?? 0.0;
          final credit = (transaction['credit'] as num?)?.toDouble() ?? 0.0;

          // Check if we should show date (only show if different from last)
          final showDate = lastDate != date;
          lastDate = date;

          // Extract just the action part
          String particulars = description;
          if (description.contains('Invoice')) {
            particulars = 'Purchase';
          } else if (description.contains('Receipt')) {
            particulars = voucherType;
          } else if (description.contains('Note')) {
            particulars = voucherType;
          } else if (description.contains('Payment')) {
            particulars = voucherType.split(' ').first;
          }

          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 15,
                  child: pw.Text(
                    showDate ? date : '',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ),
                pw.Expanded(
                  flex: 30,
                  child: pw.Text(
                    '${debit > 0 ? "By" : "To"}  $particulars',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight:
                          particulars == 'Purchase' || particulars == 'Payment'
                              ? pw.FontWeight.bold
                              : pw.FontWeight.normal,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 20,
                  child: pw.Text(
                    voucherType,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Text(
                    voucherNo,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      debit > 0 ? debit.toStringAsFixed(2) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      credit > 0 ? credit.toStringAsFixed(2) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),

        pw.SizedBox(height: 4),

        // Divider before totals
        pw.Container(
          margin: const pw.EdgeInsets.only(left: 400),
          child: pw.Column(
            children: [
              pw.Container(height: 0.5, color: PdfColors.black),
            ],
          ),
        ),

        pw.SizedBox(height: 4),

        // Closing Balance Row
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 30,
                child: pw.Text(
                  'To  Closing Balance',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(flex: 20, child: pw.SizedBox()),
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    totalDebit.toStringAsFixed(2),
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    totalCredit.toStringAsFixed(2),
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Total Row
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 80, child: pw.SizedBox()),
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    (totalDebit - totalCredit).toStringAsFixed(2),
                    style: pw.TextStyle(
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Double underline for totals
        pw.Container(
          margin: const pw.EdgeInsets.only(left: 400),
          child: pw.Column(
            children: [
              pw.Container(height: 1, color: PdfColors.black),
            ],
          ),
        ),

        // Total Row
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 80, child: pw.SizedBox()),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    totalDebit.toStringAsFixed(2),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    (totalDebit - totalCredit + totalCredit).toStringAsFixed(2),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        pw.SizedBox(height: 8),

        // Opening Balance Row for next period
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 30,
                child: pw.Text(
                  'By  Opening Balance',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(flex: 20, child: pw.SizedBox()),
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    _closingBalance.toStringAsFixed(2),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        pw.SizedBox(height: 20),
      ],
    );
  }

// Helper method for header cells
  static pw.Widget _buildHeaderCell(String text, {pw.Alignment? align}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      alignment: align ?? pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: align == pw.Alignment.centerRight
            ? pw.TextAlign.right
            : pw.TextAlign.center,
      ),
    );
  }

// Helper method for data cells
  static pw.Widget _buildDataCell(
    String text, {
    String prefix = '',
    pw.Alignment? align,
    bool bold = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      alignment: align ?? pw.Alignment.centerLeft,
      child: pw.Text(
        '$prefix$text',
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        textAlign: align == pw.Alignment.centerRight
            ? pw.TextAlign.right
            : pw.TextAlign.left,
      ),
    );
  }

  // Helper method for simple header cells
  static pw.Widget _simpleHeaderCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  // Helper method for simple data cells
  static pw.Widget _simpleDataCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 10),
      ),
    );
  }

  // Helper method to build simple date range
  static pw.Widget _buildSimpleDateRange(
      List<Map<String, dynamic>> transactions) {
    if (transactions.isEmpty) {
      return pw.Text(
        'No transactions',
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
        ),
      );
    }

    final firstDate = transactions.first['date']?.toString() ?? '';
    final lastDate = transactions.last['date']?.toString() ?? '';

    return pw.Text(
      '$firstDate to $lastDate',
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
      ),
    );
  }

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader(pw.MemoryImage logoImage) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GSTIN: 24APMPM3119F1Z2',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                pw.Text(
                  '|| Swami-Shreeji ||',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ]),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Pranav - 9879929270',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Aakash - 9408890989',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Image(logoImage,
                  width: 300, height: 100), // Adjust width/height as needed
            ],
          ),
          pw.SizedBox(height: 4),
          // pw.Center(
          //   child: pw.Text(
          //     'Distributor & Wholesaler in All Kind of Hosiery, Children Wear & Night Wear',
          //     style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          //   ),
          // ),
          // pw.SizedBox(height: 8),
          pw.Container(
            padding: pw.EdgeInsets.only(
              top: 4,
            ),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                  top: pw.BorderSide(width: 1, color: PdfColors.black)),
            ),
            child: pw.Center(
              child: pw.Text(
                'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style:
                    pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: const Color(0xFFf9fdff),
      appBar: AppBar(
        title: Text(
          'Account Book',
          style: AppWidget.boldTextFieldStyle(),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color.fromARGB(255, 51, 51, 51)),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _clearLedgerSearch();
                } else {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _ledgerSearchFocusNode.requestFocus();
                  });
                }
              });
            },
            icon: Icon(
              _searching ? Icons.close : Icons.search,
              color: const Color.fromARGB(255, 83, 83, 83),
            ),
            tooltip: _searching ? 'Close Search' : 'Search Ledger',
          ),
          if (_selectedLedgerName.isNotEmpty)
            IconButton(
              icon: Stack(
                children: [
                  const Icon(
                    Icons.filter_list,
                    color: Color.fromARGB(255, 83, 83, 83),
                  ),
                  // Show indicator dot if filter is active
                  if (_filterStartDate != null && _filterEndDate != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A2D90),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              tooltip: 'Filter by Date',
              onPressed: _showFilterDialog,
            ),
          if (_selectedLedgerName.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.print,
                  color: Color.fromARGB(255, 83, 83, 83)),
              tooltip: 'Print Ledger Account',
              onPressed: _printLedgerAccount,
            ),
              if (_selectedLedgerName.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.share,
                  color: Color.fromARGB(255, 83, 83, 83)),
              tooltip: 'Share Ledger Account',
              onPressed: _shareLedgerAccount,
            ),
       
        ],
      ),
      body: _isLoading
          ? Center(
              child: JumpingDots(
              color: Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ))
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildLedgerSearchField(),
                  // ✅ BALANCE SUMMARY CARDS
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        // Opening Balance
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color.fromARGB(255, 86, 86, 86),
                                width: 0.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.15),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Opening Balance',
                                  style:
                                      AppWidget.lightTextFieldStyle().copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _openingBalance.toStringAsFixed(2),
                                  style:
                                      AppWidget.headerTextFieldStyle().copyWith(
                                    color: const Color(0xFF1A2D90),
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Closing Balance
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:  const Color.fromARGB(255, 86, 86, 86),
                                width: 0.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.15),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Closing Balance',
                                  style:
                                      AppWidget.lightTextFieldStyle().copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '₹ ${_closingBalance.toStringAsFixed(2)}',
                                  style:
                                      AppWidget.headerTextFieldStyle().copyWith(
                                    color: _closingBalance >= 0
                                        ? Colors.green
                                        : Color(0xFF1A2D90),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ✅ TRANSACTIONS TABLE
                  // ✅ MOBILE VERSION - Horizontal Scroll
                  if (isMobile)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF8DC6FB),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.15),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // ✅ TABLE HEADER
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: const BoxDecoration(
                                color: Color.fromARGB(255, 96, 96, 96),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      'Date',
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 180,
                                    child: Text(
                                      'Particulars',
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      'Voucher Type',
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      'Voucher No',
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      'Debit',
                                      textAlign: TextAlign.right,
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      'Credit',
                                      textAlign: TextAlign.right,
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // ✅ TABLE BODY
                            if (_transactions.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.receipt_long_outlined,
                                      size: 64,
                                      color: Colors.grey[300],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No transactions found',
                                      style: AppWidget.lightTextFieldStyle()
                                          .copyWith(
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Column(
                                children: [
                                  for (int index = 0;
                                      index < _transactions.length;
                                      index++)
                                    Builder(
                                      builder: (context) {
                                        final transaction =
                                            _transactions[index];
                                        final date =
                                            transaction['date']?.toString() ??
                                                'N/A';
                                        final voucherType =
                                            transaction['voucherType']
                                                    ?.toString() ??
                                                '';
                                        final voucherNo =
                                            transaction['voucherNo']
                                                    ?.toString() ??
                                                'N/A';
                                        final description =
                                            transaction['description']
                                                    ?.toString() ??
                                                '-';
                                        final debit =
                                            (transaction['debit'] as num?)
                                                    ?.toDouble() ??
                                                0.0;
                                        final credit =
                                            (transaction['credit'] as num?)
                                                    ?.toDouble() ??
                                                0.0;

                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: index.isEven
                                                ? Colors.white
                                                : const Color(0xFFF9FDFF),
                                            border: Border(
                                              bottom: BorderSide(
                                                color: const Color.fromARGB(
                                                        255, 73, 73, 73)
                                                    .withOpacity(1),
                                                width: 0.5,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  date,
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(fontSize: 12),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 180,
                                                child: Text(
                                                  description,
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(fontSize: 12),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  voucherType,
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(fontSize: 12),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () {
                                                  print(
                                                      '📱 Voucher tapped: $voucherNo');

                                                  final pdfUrl =
                                                      transaction['pdfUrl']
                                                              ?.toString() ??
                                                          '';
                                                  final voucherType =
                                                      transaction['voucherType']
                                                              ?.toString() ??
                                                          'Sales';
                                                  final docId =
                                                      transaction['docId']
                                                              ?.toString() ??
                                                          '';

                                                  debugPrint(
                                                      '🔗 PDF URL: $pdfUrl');
                                                  debugPrint(
                                                      '📄 Doc ID: $docId');
                                                  print(
                                                      '📋 Voucher Type: $voucherType');
                                                  print(
                                                      '🔧 onOpenPdf is null? ${widget.onOpenPdf == null}');

                                                  if (pdfUrl.isNotEmpty) {
                                                    // Fallback: Navigate directly to PDF viewer
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            PdfViewScreen(
                                                          pdfUrl: pdfUrl,
                                                          title:
                                                              'Voucher #$voucherNo',
                                                          docId: docId,
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                                child: SizedBox(
                                                  width: 120,
                                                  child: Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            vertical: 5),
                                                    child: Text(
                                                      voucherNo,
                                                      style: AppWidget
                                                              .lightTextFieldStyle()
                                                          .copyWith(
                                                        fontSize: 12,
                                                        color: const Color(
                                                            0xFF1A2D90),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        decoration:
                                                            (transaction['pdfUrl']
                                                                            ?.toString() ??
                                                                        '')
                                                                    .isNotEmpty
                                                                ? TextDecoration
                                                                    .underline
                                                                : null,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  debit > 0
                                                      ? debit.toStringAsFixed(2)
                                                      : '-',
                                                  textAlign: TextAlign.right,
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(
                                                    fontSize: 12,
                                                    color: debit > 0
                                                        ? const Color.fromARGB(
                                                            255, 69, 69, 69)
                                                        : Colors.grey[400],
                                                    fontWeight: debit > 0
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  credit > 0
                                                      ? credit
                                                          .toStringAsFixed(2)
                                                      : '-',
                                                  textAlign: TextAlign.right,
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(
                                                    fontSize: 12,
                                                    color: credit > 0
                                                        ? Colors.green[700]
                                                        : Colors.grey[400],
                                                    fontWeight: credit > 0
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),

                            // ✅ SUMMARY FOOTER
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEBF5FB),
                                borderRadius: BorderRadius.only(
                                  bottomLeft: Radius.circular(12),
                                  bottomRight: Radius.circular(12),
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 620,
                                    child: Text(
                                      'Total',
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: const Color(0xFF1A2D90),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 160,
                                    child: Text(
                                      _closingBalance.toStringAsFixed(2),
                                      textAlign: TextAlign.right,
                                      style: AppWidget.boldTextFieldStyle()
                                          .copyWith(
                                        color: _closingBalance >= 0
                                            ? const Color(0xFF1A2D90)
                                            : Colors.red[700],
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (!isMobile)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: const Color(0xFF8DC6FB),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.15),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // ✅ TABLE HEADER
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: const BoxDecoration(
                              color: Color.fromARGB(255, 136, 136, 136),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(12),
                                topRight: Radius.circular(12),
                              ),
                              boxShadow: [BoxShadow(
                                color: Color.fromARGB(198, 31, 31, 31),
                                blurRadius: 7,
                                spreadRadius: 2.5,
                                offset: Offset(0, 3),
                              ),],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Date',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Particulars',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Voucher Type',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Voucher No',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Debit',
                                    textAlign: TextAlign.right,
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Credit',
                                    textAlign: TextAlign.right,
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  
                          // ✅ TABLE BODY
                          _transactions.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(40),
                                  child: Column(
                                    children: [
                                     Image(
                                      image: const AssetImage(
                                          'assets/acc_emp.png'),
                                      width: 250,
                                      height: 250,
                                      opacity: AlwaysStoppedAnimation(0.6),
                                     ),
                                     Text(
                                      'Search for a ledger to view transactions!',
                                      style: AppWidget.lightTextFieldStyle()
                                          .copyWith(fontSize: 16,
                                        color: const Color.fromARGB(255, 188, 188, 188),
                                      ),
                                     )
                                   ],
                                    ),
                                  )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _transactions.length,
                                  itemBuilder: (context, index) {
                                    final transaction = _transactions[index];

                                    // ✅ SAFE TYPE CASTING WITH NULL CHECKS
                                    final date =
                                        transaction['date']?.toString() ??
                                            'N/A';
                                    final voucherNo =
                                        transaction['voucherNo']?.toString() ??
                                            'N/A';
                                    final description =
                                        transaction['description']
                                                ?.toString() ??
                                            '-';
                                    final voucherType =
                                        transaction['voucherType']
                                                ?.toString() ??
                                            '';
                                    final debit = (transaction['debit'] as num?)
                                            ?.toDouble() ??
                                        0.0;
                                    final credit =
                                        (transaction['credit'] as num?)
                                                ?.toDouble() ??
                                            0.0;
                                    final balance =
                                        (transaction['balance'] as num?)
                                                ?.toDouble() ??
                                            0.0;
                                    final isNegative = balance < 0;

                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: index.isEven
                                            ? const Color.fromARGB(0, 255, 255, 255)
                                            : const Color(0xFFF9FDFF),
                                        border: Border(
                                          bottom: BorderSide(
                                            color: const Color.fromARGB(
                                                    255, 73, 73, 73)
                                                .withOpacity(1),
                                            width: 0.5,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          // Date
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              date,
                                              style: AppWidget
                                                      .lightTextFieldStyle()
                                                  .copyWith(fontSize: 15),
                                            ),
                                          ),
                                          // Particulars
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              description,
                                              style: AppWidget
                                                      .lightTextFieldStyle()
                                                  .copyWith(fontSize: 13),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          // Voucher Types
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              voucherType,
                                              style: AppWidget
                                                      .lightTextFieldStyle()
                                                  .copyWith(fontSize: 13),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),

                                          // Voucher No
                                          // ✅ FIXED: Voucher No Column - No nested Expanded
                                          Expanded(
                                            flex: 2,
                                            child: GestureDetector(
                                              onTap: () {
                                                print(
                                                    '📱 Voucher tapped: $voucherNo');

                                                final pdfUrl =
                                                    transaction['pdfUrl']
                                                            ?.toString() ??
                                                        '';
                                                final voucherType =
                                                    transaction['voucherType']
                                                            ?.toString() ??
                                                        'Sales';
                                                final docId =
                                                    transaction['docId']
                                                            ?.toString() ??
                                                        '';

                                                debugPrint(
                                                    '🔗 PDF URL: $pdfUrl');
                                                debugPrint('📄 Doc ID: $docId');
                                                print(
                                                    '📋 Voucher Type: $voucherType');
                                                print(
                                                    '🔧 onOpenPdf is null? ${widget.onOpenPdf == null}');

                                                if (pdfUrl.isNotEmpty) {
                                                  // Fallback: Navigate directly to PDF viewer
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          PdfViewScreen(
                                                        pdfUrl: pdfUrl,
                                                        title:
                                                            'Voucher #$voucherNo',
                                                        docId: docId,
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                              child: Padding(
                                                // ✅ Use Padding instead of Expanded
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 5),
                                                child: Column(
                                                  mainAxisSize: MainAxisSize
                                                      .min, // ✅ min size to prevent overflow
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    // Voucher Number with PDF indicator
                                                    Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Flexible(
                                                          // ✅ Flexible instead of Expanded
                                                          child: Text(
                                                            voucherNo,
                                                            style: AppWidget
                                                                    .lightTextFieldStyle()
                                                                .copyWith(
                                                              fontSize: 15,
                                                              color: const Color(
                                                                  0xFF1A2D90),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              decoration: (transaction['pdfUrl']
                                                                              ?.toString() ??
                                                                          '')
                                                                      .isNotEmpty
                                                                  ? TextDecoration
                                                                      .underline
                                                                  : null,
                                                            ),
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Debit
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              debit > 0
                                                  ? '₹ ${debit.toStringAsFixed(2)}'
                                                  : '-',
                                              textAlign: TextAlign.right,
                                              style: AppWidget
                                                      .lightTextFieldStyle()
                                                  .copyWith(
                                                fontSize: 15,
                                                color: debit > 0
                                                    ? const Color.fromARGB(
                                                        255, 69, 69, 69)
                                                    : Colors.grey[400],
                                                fontWeight: debit > 0
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                          // Credit
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              credit > 0
                                                  ? '₹ ${credit.toStringAsFixed(2)}'
                                                  : '-',
                                              textAlign: TextAlign.right,
                                              style: AppWidget
                                                      .lightTextFieldStyle()
                                                  .copyWith(
                                                fontSize: 15,
                                                color: credit > 0
                                                    ? Colors.green[700]
                                                    : Colors.grey[400],
                                                fontWeight: credit > 0
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),

                          // ✅ SUMMARY FOOTER
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              color: Color(0xFFEBF5FB),
                              borderRadius: BorderRadius.only(
                                bottomLeft: Radius.circular(12),
                                bottomRight: Radius.circular(12),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: Text(
                                    'Total',
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: const Color(0xFF1A2D90),
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '₹ ${_closingBalance.toStringAsFixed(2)}',
                                    textAlign: TextAlign.right,
                                    style:
                                        AppWidget.boldTextFieldStyle().copyWith(
                                      color: _closingBalance >= 0
                                          ? const Color(0xFF1A2D90)
                                          : Colors.red[700],
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class ProductData {
  final String description;
  final String hsn;
  final String qty;
  final String box;
  final String rate;
  final String amount;

  ProductData({
    required this.description,
    required this.hsn,
    required this.qty,
    required this.box,
    required this.rate,
    required this.amount,
  });
}
