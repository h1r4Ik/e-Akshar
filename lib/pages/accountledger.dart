// ignore_for_file: unused_element, unused_local_variable
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:iconsax/iconsax.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path/path.dart' as p;
import 'package:e_akshar/widget/snackbar.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'dart:ui';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';


class AccountLedger extends StatefulWidget {
  final void Function(
          String pdfUrl, String title, String? docId, String? voucherType,Map<String, dynamic>? voucherData,)?
      onOpenPdf;
  final LedgerAutoAction? autoAction;
  final String ledgerId;
  final String ledgerName;
  final double openingBalance;
  final VoidCallback? onBack;
  final String? selectedDocId;

  const AccountLedger({
    super.key,
    required this.ledgerId,
    required this.ledgerName,
    required this.openingBalance,
    this.onOpenPdf,
    this.autoAction,
    this.onBack,
    this.selectedDocId,
  });

  @override
  State<AccountLedger> createState() => _AccountLedgerState();
}

class _AccountLedgerState extends State<AccountLedger> {
  String _selectedLedgerId = '';
  String _selectedLedgerName = '';
  List<Map<String, dynamic>> _ledgers = [];
  Offset _tapPosition = Offset.zero;
  bool showTotal = true;
  List<Map<String, dynamic>> _transactions = [];
  Map<String, dynamic>? _voucher;
  late FocusNode _ledgerSearchFocusNode;
  bool _showLedgerSearch = false;
  String _ledgerSearchQuery = '';
  bool _isLoading = true;
  bool _isLedgerLoaded = false;
  bool _isTransactionsLoaded = false;
  double _openingBalance = 0;
  double _closingBalance = 0;
  double _totalSales = 0;
  late PageController _totalPageController;
  int _totalPageIndex = 0;
  late TextEditingController _ledgerSearchController;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  List<Map<String, dynamic>> _filteredTransactions = [];
  bool _autoActionTriggered = false;
  bool _sortAscending = true;
  final NumberFormat _amountFormatter = NumberFormat('#,##,##0.00', 'en_IN');
    static const String _defaultAccountId = 'akshar_depo';

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
  FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }
  String? _selectedBusinessYear;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountProvider = context.watch<AccountProvider>();
    final accountId = accountProvider.activeAccountId;
    final businessYear = accountProvider.selectedBusinessYear;

    if (_accountId != accountId || _selectedBusinessYear != businessYear) {
      setState(() {
        _accountId = accountId;
        _selectedBusinessYear = businessYear;
      });
      _loadTransactions();
      _loadLedgers();
    }
  }

  @override
  void initState() {
    super.initState();
    _ledgerSearchController = TextEditingController();
    _ledgerSearchFocusNode = FocusNode();
    _selectedLedgerId = widget.ledgerId;
    _selectedLedgerName = widget.ledgerName;
    _openingBalance = widget.openingBalance;
    _totalPageController = PageController();
    _isLoading = true;
  }

  void _updateLoadingState() {
    if (!mounted) return;
    setState(() {
      _isLoading = !(_isLedgerLoaded && _isTransactionsLoaded);
    });
  }

  

  String _formatAmount(double amount) {
    return _amountFormatter.format(amount);
  }

  @override
  void dispose() {
    _totalPageController.dispose();
    _ledgerSearchController.dispose();
    _ledgerSearchFocusNode.dispose();
    super.dispose();
  }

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
                  Icon(
                    Icons.filter_list,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Filter by Date Range',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                                colorScheme: ColorScheme.light(
                                  primary:
                                      Theme.of(context).colorScheme.primary,
                                  onPrimary:
                                      Theme.of(context).colorScheme.onPrimary,
                                  surface:
                                      Theme.of(context).colorScheme.surface,
                                  onSurface:
                                      Theme.of(context).colorScheme.onSurface,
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
                            color: Theme.of(context).colorScheme.secondary,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: Theme.of(context).colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'From Date',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          fontSize: 11,
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.color,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tempStartDate == null
                                        ? 'Select start date'
                                        : '${tempStartDate!.day.toString().padLeft(2, '0')}/${tempStartDate!.month.toString().padLeft(2, '0')}/${tempStartDate!.year}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontSize: 14,
                                          color: tempStartDate == null
                                              ? Theme.of(context).hintColor
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (tempStartDate != null)
                              IconButton(
                                icon: Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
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
                                colorScheme: ColorScheme.light(
                                  primary:
                                      Theme.of(context).colorScheme.primary,
                                  onPrimary:
                                      Theme.of(context).colorScheme.onPrimary,
                                  surface:
                                      Theme.of(context).colorScheme.surface,
                                  onSurface:
                                      Theme.of(context).colorScheme.onSurface,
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
                            color: Theme.of(context).colorScheme.secondary,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: Theme.of(context).colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'To Date',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          fontSize: 11,
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.color,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tempEndDate == null
                                        ? 'Select end date'
                                        : '${tempEndDate!.day.toString().padLeft(2, '0')}/${tempEndDate!.month.toString().padLeft(2, '0')}/${tempEndDate!.year}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontSize: 14,
                                          color: tempEndDate == null
                                              ? Theme.of(context).hintColor
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (tempEndDate != null)
                              IconButton(
                                icon: Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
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
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color,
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
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color,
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
                    backgroundColor: Theme.of(context).colorScheme.primary,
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
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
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
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Theme.of(context).colorScheme.onPrimary,
              surface: Theme.of(context).colorScheme.surface,
              onSurface: Theme.of(context).colorScheme.onSurface,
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
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Theme.of(context).colorScheme.onPrimary,
              surface: Theme.of(context).colorScheme.surface,
              onSurface: Theme.of(context).colorScheme.onSurface,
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
    final bool ismobile = MediaQuery.of(context).size.width < 600;

    final selectedLedger = _ledgers.firstWhere(
      (ledger) => ledger['id'] == _selectedLedgerId,
      orElse: () => {
        'name': _selectedLedgerName,
        'address': '',
        'city': '',
        'gstin': '',
        'contact': '',
      },
    );

    final name = selectedLedger['name']?.toString() ?? '';
    final city = selectedLedger['city']?.toString() ?? '';
    final gstin = selectedLedger['gstin']?.toString() ?? '';
    final contact = selectedLedger['contact']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).appBarTheme.backgroundColor,

        border: Border(
            bottom: BorderSide(
          color: Theme.of(context).dividerColor,
          width: 0.5,
        )),
        // boxShadow: [
        //   BoxShadow(
        //     color: Theme.of(context).shadowColor,
        //     blurRadius: 6,
        //     spreadRadius: 1,
        //   ),
        // ],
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
                      '₹${_formatAmount(_totalSales)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Total Sales',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 14,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.8),
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${_formatAmount(_closingBalance)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Closing Balance',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 14,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.8),
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadLedgers() async {
    try {
      final snapshot =
          await _accountCollection('ledgers').get();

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
        _isLedgerLoaded = true;
      });
      _updateLoadingState();
    } catch (e) {
      debugPrint(' Error loading ledgers: $e');
      setState(() {
        _isLedgerLoaded = true;
      });
      _updateLoadingState();
    }
  }

  Future<void> _loadTransactions() async {
    if (_selectedLedgerId.isEmpty) return;

    try {
      setState(() => _isLoading = true);

      final transactions = <Map<String, dynamic>>[];

      // Fetch bills (Debit transactions)
      final billsSnapshot = await _accountCollection('bills')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();

      // Fetch receipts (Credit transactions)
      final receiptsSnapshot = await _accountCollection('receipts')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();

      // Fetch purchases (Credit transactions)
      final purchasesSnapshot = await _accountCollection('purchases')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();

      // Fetch payments (Debit transactions)
      final paymentsSnapshot = await _accountCollection('payments')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();

      final debitNotesSnapshot = await _accountCollection('debit_notes')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();
      final creditNotesSnapshot = await _accountCollection('credit_notes')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .orderBy('date', descending: false)
          .get();

      final allEntries = <Map<String, dynamic>>[];

      for (var doc in billsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final pdfUrl = data['url']?.toString() ?? '';
        final isDebit = voucherType == 'Sales' || voucherType == 'Debit Note';
        final party = data['party']?.toString() ?? '';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['billNo']?.toString() ?? 'N/A',
          'description':
              _getVoucherDescription(voucherType, data['billNo']?.toString()),
          'voucherType': voucherType,
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'debit': isDebit ? amount : 0.0,
          'credit': isDebit ? 0.0 : amount,
          'docId': doc.id,
          'collection': 'bills',
          'pdfUrl': pdfUrl,
          'sourceData': data,
        });
      }

      for (var doc in receiptsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Receipt';
        final amount = ((data['amount'] as num?)?.toDouble() ?? 0);
        final party = data['party']?.toString() ?? '';
        final pdfUrl = data['url']?.toString() ?? '';
        final isCredit = voucherType == 'Receipt' || voucherType == 'Receipt';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['receiptNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['receiptNo']?.toString()),
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'voucherType': voucherType,
          'debit': isCredit ? 0.0 : amount,
          'credit': isCredit ? amount : 0.0,
          'docId': doc.id,
          'collection': 'receipts',
          'pdfUrl': pdfUrl,
          'sourceData': data,
        });
      }

      for (var doc in purchasesSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Purchase';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final party = data['party']?.toString() ?? '';
        final pdfUrl = data['url']?.toString() ?? '';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['purchaseNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['purchaseNo']?.toString()),
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'voucherType': voucherType,
          'debit': 0.0,
          'credit': amount,
          'docId': doc.id,
          'collection': 'purchases',
          'pdfUrl': pdfUrl,
          'sourceData': data,
        });
      }

      for (var doc in paymentsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Payment';
        final amount = ((data['amount'] as num?)?.toDouble() ?? 0);
        final party = data['party']?.toString() ?? '';
        final pdfUrl = data['url']?.toString() ?? '';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['paymentNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['paymentNo']?.toString()),
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'voucherType': voucherType,
          'debit': amount,
          'credit': 0.0,
          'docId': doc.id,
          'collection': 'payments',
          'pdfUrl': pdfUrl,
          'paymentScreenshotUrl':
              data['paymentScreenshotUrl']?.toString() ?? '',
          'sourceData': data,
        });
      }

      for (var doc in debitNotesSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Debit Note';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final party = data['party']?.toString() ?? '';
        final pdfUrl = data['url']?.toString() ?? '';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['dbNoteNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['dbNoteNo']?.toString()),
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'voucherType': voucherType,
          'debit': amount,
          'credit': 0.0,
          'docId': doc.id,
          'collection': 'debit_notes',
          'pdfUrl': pdfUrl,
          'sourceData': data,
        });
      }

      for (var doc in creditNotesSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Credit Note';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final party = data['party']?.toString() ?? '';
        final pdfUrl = data['url']?.toString() ?? '';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['crNoteNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['crNoteNo']?.toString()),
          'party': party,
          'billRef': data['billRef']?.toString() ?? '',
          'voucherType': voucherType,
          'debit': 0.0,
          'credit': amount,
          'docId': doc.id,
          'collection': 'credit_notes',
          'pdfUrl': pdfUrl,
          'sourceData': data,
        });
      }

      // Sort by date (ascending for running balance calculation)
      allEntries.sort((a, b) =>
          (a['sortDate'] as DateTime).compareTo(b['sortDate'] as DateTime));

      final filteredEntries = <Map<String, dynamic>>[];
      double yearOpeningBalance = widget.openingBalance;

      if (_selectedBusinessYear != null && _selectedBusinessYear != 'All') {
        final parts = _selectedBusinessYear!.split('-');
        if (parts.length == 2) {
          final startYear = int.tryParse(parts[0]);
          if (startYear != null) {
            final startRange = DateTime(startYear, 4, 1);
            final endRange = DateTime(startYear + 1, 3, 31, 23, 59, 59, 999);

            for (var entry in allEntries) {
              final date = entry['sortDate'] as DateTime;
              if (date.isBefore(startRange)) {
                // Transactions before the business year adjust the opening balance
                yearOpeningBalance += (entry['debit'] as double) - (entry['credit'] as double);
              } else if (date.isAfter(endRange)) {
                // Transactions after the business year are ignored
                continue;
              } else {
                // Transactions during the business year are displayed
                filteredEntries.add(entry);
              }
            }
          }
        }
      } else {
        filteredEntries.addAll(allEntries);
      }

      double runningBalance = yearOpeningBalance;
      double calculatedTotalSales = 0;

      // Calculate running balance for displayed entries
      for (var entry in filteredEntries) {
        runningBalance +=
            (entry['debit'] as double) - (entry['credit'] as double);
        transactions.add({
          ...entry,
          'balance': runningBalance,
        });

        if (entry['voucherType'] == 'Sales') {
          calculatedTotalSales += entry['debit'] as double;
        }
      }

      // If user selected descending, reverse the display order (running balances remain correct)
      if (!_sortAscending) {
        transactions.sort((b, a) =>
            (a['sortDate'] as DateTime).compareTo(b['sortDate'] as DateTime));
      }

      setState(() {
        _transactions = transactions;
        _openingBalance = yearOpeningBalance;
        _closingBalance = runningBalance;
        _totalSales = calculatedTotalSales;
        _isTransactionsLoaded = true;
      });
      _updateLoadingState();

      if (mounted && widget.autoAction != null && !_autoActionTriggered) {
        _autoActionTriggered = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (widget.autoAction == LedgerAutoAction.printPreview) {
            _printLedgerAccount();
          } else if (widget.autoAction == LedgerAutoAction.sharePdf) {
            _shareLedgerAccount();
          }
        });
      }
    } catch (e) {
      debugPrint(' Error loading transactions: $e');
      setState(() {
        _isTransactionsLoaded = true;
      });
      _updateLoadingState();
    }
  }

  //  FIXED: Helper methods with null safety
  String _getVoucherDescription(String voucherType, String? voucherNo) {
    final no = voucherNo ?? 'N/A';
    switch (voucherType) {
      case 'Sales':
        return 'Sales Invoice #$no';
      case 'Receipt':
        return 'Payment Receipt #$no';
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

      // Show debugPrint/save dialog
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name:
            'Ledger_${_selectedLedgerName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

    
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

          setState(() => 
                    _sortAscending = true
                  );
                  _sortTransactions();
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
          text:
              'Ledger Account - $_selectedLedgerName\nShared from Akshar Depo',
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

  Map<String, dynamic> _resolveVoucherData(Map<String, dynamic> transaction) {
    final sourceData = transaction['sourceData'];
    final sourceMap = sourceData is Map
        ? Map<String, dynamic>.from(sourceData.cast<String, dynamic>())
        : <String, dynamic>{};

    return <String, dynamic>{
      ...sourceMap,
      ...transaction,
      'url':
          sourceMap['url'] ?? transaction['pdfUrl'] ?? transaction['url'] ?? '',
      'pdfUrl': sourceMap['pdfUrl'] ??
          transaction['pdfUrl'] ??
          transaction['url'] ??
          '',
    };
  }

 

  Future<String?> _savePdfLocally(pw.Document pdf) async {
    try {
      final directory = await getTemporaryDirectory();
      final cleanFileName =
          'Ledger_${_selectedLedgerName}_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final file = File(p.join(directory.path, cleanFileName));
      final bytes = await pdf.save();

      await file.writeAsBytes(bytes);
      debugPrint('PDF saved: ${file.absolute.path}');
      return file.absolute.path; // Absolute path for desktop
    } catch (e) {
      debugPrint('PDF save failed: $e');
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

        if ((ledger['city']?.toString() ?? '').isNotEmpty &&
            (ledger['pin']?.toString() ?? '').isNotEmpty &&
            (ledger['state']?.toString() ?? '').isNotEmpty)
          pw.Container(
            width: 400,
            alignment: pw.Alignment.center,
            child: pw.Text(
              ledger['city'] + '-' + ledger['pin'] + ',' + ledger['state'],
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

    double runningTotalDebit = totalDebit + (_openingBalance > 0 ? _openingBalance : 0);
    double runningTotalCredit = totalCredit + (_openingBalance < 0 ? _openingBalance.abs() : 0);
    double balancedTotal = runningTotalDebit > runningTotalCredit ? runningTotalDebit : runningTotalCredit;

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

        // Initial Opening Balance Row
        if (_openingBalance != 0)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 15,
                  child: pw.Text(
                    _transactions.isNotEmpty ? (_transactions.first['date']?.toString() ?? '') : '',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ),
                pw.Expanded(
                  flex: 30,
                  child: pw.Text(
                    _openingBalance > 0 ? 'To  Opening Balance b/d' : 'By  Opening Balance b/d',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Expanded(flex: 20, child: pw.SizedBox()), // Vch Type
                pw.Expanded(flex: 15, child: pw.SizedBox()), // Vch No
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      _openingBalance > 0 ? _formatAmount(_openingBalance) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      _openingBalance < 0 ? _formatAmount(_openingBalance.abs()) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),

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
            particulars = 'Payment';
          } else if (description.contains('Note')) {
            particulars = voucherType;
          } else if (description.contains('Payment')) {
            particulars = voucherType;
           } else if (description.contains('Purchase')) {
            particulars = voucherType;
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
                    (voucherType == 'Sales' || voucherType == 'Receipt')?
                    '${debit > 0 ? "By" : "To"}  $particulars':(voucherType == 'Purchase' || voucherType == 'Payment')?
                    '${debit > 0 ? "To" : "By"}  $particulars' : '$particulars',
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
                      debit > 0 ? _formatAmount(debit) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      credit > 0 ? _formatAmount(credit) : '',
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

        // Transaction Totals Row (Raw unadjusted sums)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 15, child: pw.SizedBox()),
              pw.Expanded(
                flex: 30,
                child: pw.Text(
                  'Current Total',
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
                    _formatAmount(runningTotalDebit),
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
                    _formatAmount(runningTotalCredit),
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

        pw.SizedBox(height: 4),

        // Closing Balance Row
        if (_closingBalance != 0)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              children: [
                pw.Expanded(flex: 15, child: pw.SizedBox()),
                pw.Expanded(
                  flex: 30,
                  child: pw.Text(
                    _closingBalance > 0 ? 'By  Closing Balance c/d' : 'To  Closing Balance c/d',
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
                      _closingBalance < 0 ? _formatAmount(_closingBalance.abs()) : '',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 15,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      _closingBalance > 0 ? _formatAmount(_closingBalance) : '',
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
              pw.Expanded(
                flex: 15,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    _formatAmount(balancedTotal),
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
                    _formatAmount(balancedTotal),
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

        // Double underline for totals
        pw.Container(
          margin: const pw.EdgeInsets.only(left: 400),
          child: pw.Column(
            children: [
              pw.Container(height: 1, color: PdfColors.black),
              pw.SizedBox(height: 1.5),
              pw.Container(height: 1, color: PdfColors.black),
            ],
          ),
        ),

        pw.SizedBox(height: 8),

        // Opening Balance Row for next period
        if (_closingBalance != 0)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              children: [
                pw.Expanded(flex: 15, child: pw.SizedBox()),
                pw.Expanded(
                  flex: 30,
                  child: pw.Text(
                    _closingBalance > 0 ? 'To  Opening Balance b/d' : 'By  Opening Balance b/d',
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
                      _closingBalance > 0 ? _formatAmount(_closingBalance) : '',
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
                      _closingBalance < 0 ? _formatAmount(_closingBalance.abs()) : '',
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
    final accountProvider = context.watch<AccountProvider>();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final displayTransactions = _ledgerSearchQuery.isEmpty
        ? _transactions
        : _transactions.where((transaction) {
            final desc =
                (transaction['description'] ?? '').toString().toLowerCase();
            final voucherNo =
                (transaction['voucherNo'] ?? '').toString().toLowerCase();
            final vType =
                (transaction['voucherType'] ?? '').toString().toLowerCase();
            final formatter = NumberFormat('#,##,##0.00', 'en_IN');
            return desc.contains(_ledgerSearchQuery) ||
                voucherNo.contains(_ledgerSearchQuery) ||
                vType.contains(_ledgerSearchQuery);
          }).toList();

            final ScrollController localScrollController = ScrollController();


    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: _showLedgerSearch
            ? TextField(
                controller: _ledgerSearchController,
                focusNode: _ledgerSearchFocusNode,
                autofocus: true,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 17),
                decoration: InputDecoration(
                  hintText: 'Search txns..',
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onChanged: (value) {
                  setState(() => _ledgerSearchQuery = value.toLowerCase());
                },
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  _selectedLedgerName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontSize: 15),
                ),
              ),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: widget.onBack,
              )
            : null,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: Theme.of(context).appBarTheme.iconTheme,
        actions: [
         IconButton(
            icon: Icon(Iconsax.send_1,
                color:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
            tooltip: 'Share',
            onPressed: () {
                setState(() => 
                    _sortAscending = true
                  );
                  _sortTransactions();
              _shareLedgerAccount();
            },
          ),
          
          IconButton(
            icon: Icon(
              _showLedgerSearch ? Icons.close : Icons.search,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            onPressed: () {
              setState(() {
                _showLedgerSearch = !_showLedgerSearch;
                if (!_showLedgerSearch) {
                  _ledgerSearchController.clear();
                  _ledgerSearchQuery = '';
                }
              });

              if (_showLedgerSearch) {
                WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _ledgerSearchFocusNode.requestFocus());
              } else {
                _ledgerSearchFocusNode.unfocus();
              }
            },
          ),
           PopupMenuButton<_LedgerActionOption>(
            icon: Icon(
              Icons.more_vert,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            onSelected: (option) {
              switch (option) {
                case _LedgerActionOption.sortAscending:
                  setState(() => _sortAscending = true);
                  _sortTransactions();
                  break;
                case _LedgerActionOption.sortDescending:
                  setState(() => _sortAscending = false);
                  _sortTransactions();
                  break;
                case _LedgerActionOption.print:
                  setState(() => 
                    _sortAscending = true
                  );
                  _sortTransactions();
                  _printLedgerAccount();
                  break;
                
              }
            },
            itemBuilder: (context) => [
              // PopupMenuItem(
              //   value: _LedgerActionOption.sortAscending,
              //   child: Row(
              //     children: [
              //       const Icon(Iconsax.calendar_add, size: 18),
              //       const SizedBox(width: 10),
              //       Text('Sort Ascending', style: Theme.of(context).textTheme.bodyLarge),
              //     ],
              //   ),
              // ),
              PopupMenuItem(
                value: _sortAscending? _LedgerActionOption.sortDescending :
                _LedgerActionOption.sortAscending,
                child: Row(
                  children: [
                    const Icon(Iconsax.calendar_add, size: 18),
                    const SizedBox(width: 10),
                    _sortAscending
                        ? Text('Sort Descending', style: Theme.of(context).textTheme.bodyLarge)
                        : Text('Sort Ascending', style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
              // const PopupMenuDivider(),
              PopupMenuItem(
                value: _LedgerActionOption.print,
                child: Row(
                  children: [
                    const Icon(Icons.print, size: 18),
                    const SizedBox(width: 10),
                    Text('Print', style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
            ],
          ),
         
        ],
      ),
      body: _isLoading
          ?  ListView.builder(
              padding: const EdgeInsets.only(top: 20),
              controller: localScrollController,
              itemCount: 8,
              itemBuilder: (context, index) {
                return ShimmerCard();
              },
            )
          
          : Stack(
              
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 0),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: displayTransactions.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Iconsax.receipt,
                                            size: 64,
                                            color: Theme.of(context).hintColor,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'No transactions found',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.color,
                                                ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : () {
                                      final isDesktop = MediaQuery.of(context).size.width > 800;
                                      final activeSelectedDocId = widget.selectedDocId;

                                      if (isDesktop && activeSelectedDocId != null && activeSelectedDocId.isNotEmpty) {
                                        final selectedIndex = displayTransactions.indexWhere(
                                          (t) => (t['docId']?.toString() ?? '') == activeSelectedDocId,
                                        );

                                        if (selectedIndex != -1) {
                                          final selectedTransaction = displayTransactions[selectedIndex];
                                          final otherTransactions = List<Map<String, dynamic>>.from(displayTransactions)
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
                                                        children: [
                                                          Icon(
                                                            Icons.push_pin,
                                                            size: 14,
                                                            color: Theme.of(context).colorScheme.primary,
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Text(
                                                            'SELECTED TRANSACTION',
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
                                                    ),
                                                    _buildTransactionCard(selectedTransaction, selectedIndex),
                                                  ],
                                                ),
                                              ),
                                              const Divider(height: 1, thickness: 1),
                                              Expanded(
                                                child: ListView.builder(
                                                  padding: const EdgeInsets.only(top: 0, bottom: 20),
                                                  itemCount: otherTransactions.length,
                                                  itemBuilder: (context, index) {
                                                    final transaction = otherTransactions[index];
                                                    return _buildTransactionCard(transaction, index);
                                                  },
                                                ),
                                              ),
                                            ],
                                          );
                                        }
                                      }

                                      return ListView.builder(
                                        itemCount: displayTransactions.length,
                                        itemBuilder: (context, index) {
                                          final transaction =
                                              displayTransactions[index];
                                          return _buildTransactionCard(
                                              transaction, index);
                                        },
                                      );
                                    }(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOutCubic,
                  bottom: showTotal ? bottomInset + 90 : bottomInset + 15,
                  right: 10,
                  child: ClipRRect(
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
                                                   color: const Color.fromARGB(15, 192, 190, 190),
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
                              showTotal ? Icons.close : Iconsax.arrow_down_1,
                              size: 25,
                              color: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOutCubic,
                  bottom: showTotal ? bottomInset + 15 : bottomInset - 220,
                  right: 10,
                  left: 10,
                  child: IgnorePointer(
                    ignoring: !showTotal,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: showTotal ? 1 : 0,
                      child: SizedBox(
                        height: 65,
                        child: Column(
                          children: [
                            Expanded(
                              child: PageView(
                                controller: _totalPageController,
                                onPageChanged: (index) {
                                  setState(() {
                                    _totalPageIndex = index;
                                  });
                                },
                                children: [
                                  // Separate Card 1: Closing Balance
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(50),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                            sigmaX: 10, sigmaY: 10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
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
                                          child: Center(
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Closing Balance',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(
                                                        color: _closingBalance >= 0
                                                        ? Theme.of(context)
                                                            .textTheme
                                                            .titleSmall
                                                            ?.color
                                                        : Theme.of(context)
                                                            .colorScheme
                                                            .error,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            Text(
                                                  '₹ ${_formatAmount(_closingBalance)}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(
                                                        color: _closingBalance >= 0
                                                        ? Theme.of(context)
                                                            .textTheme
                                                            .titleSmall
                                                            ?.color
                                                        : Theme.of(context)
                                                            .colorScheme
                                                            .error,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                              ],
                                            )
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Separate Card 2: Total Sales
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(50),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                            sigmaX: 10, sigmaY: 10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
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
                                          child: Center(
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Total Sales',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall
                                                        ?.color,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                             Text(
                                                  '₹ ${_formatAmount(_totalSales)}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall
                                                        ?.color,
                                                    
                                                    fontSize: 18
                                                    ,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                              ],),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(2, (index) {
                                final bool isActive = _totalPageIndex == index;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  height: 6,
                                  width: isActive ? 14 : 6,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context)
                                            .dividerColor
                                            .withAlpha(90),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showVoucherActionMenu(
  BuildContext context,
  Offset globalPosition,
  String docId,
  Map<String, dynamic> voucher,
) async {
  final selected = await showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      globalPosition.dx,
      globalPosition.dy,
      globalPosition.dx,
      globalPosition.dy,
    ),
    elevation: 8,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    items: [
      PopupMenuItem<String>(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        enabled: false,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Iconsax.send_1, color: Theme.of(context).iconTheme.color),
              tooltip: 'Share',
              onPressed: () => Navigator.of(context).pop('share'),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Iconsax.edit_2, color: Theme.of(context).iconTheme.color),
              tooltip: 'Edit',
              onPressed: () => Navigator.of(context).pop('edit'),
            ),
            
          ],
        ),
      ),
    ],
  );

  if (selected == null) return;

  final voucherNo = voucher['billNo']?.toString() ??
      voucher['paymentNo']?.toString() ??
      voucher['receiptNo']?.toString() ??
      voucher['purchaseNo']?.toString() ??
      voucher['crNoteNo']?.toString() ??
      voucher['dbNoteNo']?.toString() ??
      'N/A';

  final collection = voucher['collection']?.toString() ?? 'bills';

  switch (selected) {
    case 'share':
      await _shareVoucher(docId, voucher);
      break;
    case 'edit':
      _editVoucher(docId, voucher);
      break;
    
  }
}
 

  void _sortTransactions() {
    setState(() {
      _transactions.sort((left, right) {
        final leftDate = (left['sortDate'] as DateTime?) ?? DateTime.now();
        final rightDate = (right['sortDate'] as DateTime?) ?? DateTime.now();
        final comparison = leftDate.compareTo(rightDate);
        return _sortAscending ? comparison : -comparison;
      });
    });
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

  Future<String?> _downloadPdf(String url, Map<String, dynamic> voucher) async {
    try {
      // Use temporary directory (works across all platforms including desktop)
      final directory = await getTemporaryDirectory();

      // Extract original filename with .pdf extension from URL
      final fileName = p.basename(url).toLowerCase();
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

  void _editVoucher(String docId, Map<String, dynamic> voucherData) async {
    final resolvedVoucher = _resolveVoucherData(voucherData);
    final voucherType = resolvedVoucher['voucherType']?.toString() ?? 'Sales';
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVoucher(
          voucherType: voucherType,
          voucherId: docId,
          voucherData: resolvedVoucher,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _shareVoucher(String docId, Map<String, dynamic> voucher) async {
    final resolvedVoucher = _resolveVoucherData(voucher);
    final pdfUrl =
        (resolvedVoucher['url'] ?? resolvedVoucher['pdfUrl'] ?? '').toString();
    final voucherNo = resolvedVoucher['billNo']?.toString() ??
        resolvedVoucher['paymentNo']?.toString() ??
        resolvedVoucher['receiptNo']?.toString() ??
        resolvedVoucher['purchaseNo']?.toString() ??
        'N/A';
    final clientName = resolvedVoucher['clientName']?.toString() ??
        resolvedVoucher['party']?.toString() ??
        'Unknown';


    CustomSnackBar.show(
      context,
      message: 'Sharing Voucher...',
      type: SnackBarType.warning,
    );

    if (pdfUrl.isNotEmpty) {
      try {
        // Download PDF first
        final localPath = await _downloadPdf(pdfUrl, resolvedVoucher);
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

  Widget _buildTransactionCard(Map<String, dynamic> transaction, int index) {
    final date = transaction['date']?.toString() ?? 'N/A';
    final voucherNo = transaction['voucherNo']?.toString() ?? 'N/A';
    final description = transaction['description']?.toString() ?? '-';
    final voucherType = transaction['voucherType']?.toString() ?? '';
    final debit = (transaction['debit'] as num?)?.toDouble() ?? 0.0;
    final credit = (transaction['credit'] as num?)?.toDouble() ?? 0.0;
    final amount = credit > 0 ? credit : debit;
    final pdfUrl = (transaction['pdfUrl'] ?? '').toString();
    final docId = transaction['docId']?.toString() ?? '';
    final party = transaction['party']?.toString() ?? '';
    final billRef = transaction['billRefNo']?.toString() ?? '';

    // Card content widget
    final cardContent = Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(0),
      shadowColor: Colors.transparent,
      
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _tapPosition = details.globalPosition,
        onSecondaryTapDown: (details) {
          _tapPosition = details.globalPosition;
          if (docId.isNotEmpty) {
            _showVoucherActionMenu(
              context,
              details.globalPosition,
              docId,
              transaction,
            );
          }
        },
        child: 
      Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(0),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      description,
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
                  Text(date,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 14,
                          color:
                              Theme.of(context).textTheme.labelLarge?.color)),
                  Text("₹ ${_formatAmount(amount)}",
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
                  Container(
                    padding: EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Text(
                          "$voucherType",
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                  fontSize: 15,
                                  color: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.color),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Text(
                          "$party",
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
            final pdfUrl =
                (transaction['pdfUrl'] ?? transaction['url'] ?? '').toString();
            final docId = transaction['docId']?.toString();
            final voucherType =
                transaction['voucherType']?.toString() ?? 'Sales';

            if (voucherType == 'Payment') {
              _showPaymentScreenshot(transaction);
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
                  _resolveVoucherData(transaction)
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PdfViewScreen(
                      pdfUrl: pdfUrl,
                      title: 'Voucher $voucherNo',
                      docId: docId,
                      voucherData: _resolveVoucherData(transaction),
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
                _showVoucherActionMenu(
                  context,
                  _tapPosition,
                  docId,
                  transaction,
                );
              } else {
                CustomSnackBar.show(
                  context,
                  message: 'Cannot show menu: missing document id',
                  type: SnackBarType.warning,
                );
              }
            },
         
        ),
      ),),
    );

    return Container(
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
       cardContent ],
      ),
    );
  }
}

enum LedgerAutoAction {
  printPreview,
  sharePdf,
}

enum _LedgerActionOption {
  sortAscending,
  sortDescending,
  print,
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
