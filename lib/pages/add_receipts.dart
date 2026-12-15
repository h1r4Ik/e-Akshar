import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import '../utils/receipt_pdf_service.dart'; // Adjust path
import 'package:iconsax/iconsax.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';

import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:http/http.dart' as http;

class AddReceipt extends StatefulWidget {
  final String? receiptId;
  final Map<String, dynamic>? receiptData;

  const AddReceipt({
    super.key,
    this.receiptId,
    this.receiptData,
  });

  @override
  State<AddReceipt> createState() => _AddReceiptState();
}

class _AddReceiptState extends State<AddReceipt> {
  final _formKey = GlobalKey<FormState>();
  final _voucherNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _remarksController = TextEditingController();
  final _clientGstinController = TextEditingController();
  final _clientAddressController = TextEditingController();
  final _clientPinController = TextEditingController();
  final _clientCityController = TextEditingController();
  final _clientStateController = TextEditingController();
  final _clientCPSController = TextEditingController();
  static const String _defaultAccountId = '';
    Uint8List? logoData;
     MemoryImage? voucherLogoImage;
String _accountGstin = '';
  String _accountBank = '';
  String _accountBankAc = '';
  String _accountIfsc = '';
  String _accountName = '';
  String _accountAddress = '';
  String _accountContactNo = '';
  String _accountPhone = '';
  bool isView = false;

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
  FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

  Future<void> _loadBranding(String accountId) async {
    try {
      final accountDoc = await FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .get();
      final accountData = accountDoc.data() ?? {};
      final gstin = (accountData['gstin'] ?? accountData['salesTaxNo'] ?? '')
          .toString();
      final bank = (accountData['bank'] ?? '').toString();
      final bankAc = (accountData['bankAc'] ?? '').toString();
      final ifsc = (accountData['ifsc'] ?? '').toString();
      final name = (accountData['name'] ?? accountData['companyName'] ?? '').toString();
      final address = (accountData['address'] ?? accountData['location'] ?? '').toString();
      final contactNo = (accountData['contactNo'] ?? accountData['phone'] ?? accountData['mobile'] ?? '').toString();
      final phone = (accountData['phone'] ?? '').toString();
      final voucherLogoAsset = (accountData['voucherLogoAsset'] ?? 
                               accountData['logoAsset'] ?? 
                               '').toString();
      final voucherLogoUrl = (accountData['voucherLogoUrl'] ?? 
                             accountData['logoUrl'] ?? 
                             accountData['accountlogo'] ?? 
                             accountData['accountLogo'] ?? 
                             '').toString();

      Uint8List? bytes;
      if (voucherLogoUrl.isNotEmpty) {
        final response = await http.get(Uri.parse(voucherLogoUrl));
        if (response.statusCode == 200) {
          bytes = response.bodyBytes;
        }
      } else if (voucherLogoAsset.isNotEmpty) {
        final data = await rootBundle.load(voucherLogoAsset);
        bytes = data.buffer.asUint8List();
      }

      setState(() {
        _accountGstin = gstin;
        _accountBank = bank;
        _accountBankAc = bankAc;
        _accountIfsc = ifsc;
        _accountName = name;
        _accountAddress = address;
        _accountContactNo = contactNo;
        _accountPhone = phone;

        if (bytes != null) {
          logoData = bytes;
          voucherLogoImage = MemoryImage(bytes);
        } else {
          logoData = null;
          voucherLogoImage = null;
        }
      });
    } catch (e) {
      debugPrint(' Error loading branding: $e');
    }
  }



  void _handleAccountSwitch(String accountId) {
    if (_accountId == accountId) return;
    setState(() {
      _accountId = accountId;
      _ledgers = [];
      _pendingBills = [];
      _isLoadingClients = true;
      _isLoadingBills = false;
      _selectedLedgerId = '';
      _selectedBillId = '';
      billAmount = '0';
      billParty = '';
      _ledgerOutstandingBalance = 0;
      _totalBillPending = 0;
      _autocompleteController?.dispose();
      _autocompleteController = null;
        logoData = null;
      voucherLogoImage = null;
    
      _accountGstin = '';
    });
    _loadLedgers().then((_) {
      if (mounted) {
        _getNextVoucherNumber();
      }
    });
  }
  bool _isGeneratingPdf = false;

  String _selectedReceiptMode = 'Cash';
  String _selectedParentFolder = 'Uncategorized';
  String _selectedLedgerId = '';
  String _selectedBillId = '';
  String accountName = '';
  Timestamp updatedAt = Timestamp.now();

  late TextEditingController _updatedAtController;

  List<Map<String, dynamic>> _ledgers = [];
  List<Map<String, dynamic>> _pendingBills = [];
  bool _isLoadingClients = true;
  bool _isLoadingBills = false;
  TextEditingController? _autocompleteController;
  String billAmount = '0';
  String billParty = '';
  double _ledgerOutstandingBalance = 0;
  double _totalBillPending = 0;
  double _totalAllocated = 0.0;
  double _advanceAmount = 0.0;

  bool get isEditMode => widget.receiptId != null;

  double _asDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

   @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountId = context.watch<AccountProvider>().activeAccountId;
    _handleAccountSwitch(accountId);

      final accountProvider = context.watch<AccountProvider>();
    final activeAccount = accountProvider.activeAccountData;
    final resolvedName = activeAccount?['name']?.toString() ??
        activeAccount?['displayName']?.toString() ??
        activeAccount?['id']?.toString() ??
        '';
    if (_accountId != accountId || accountName != resolvedName) {
      setState(() {
        _accountId = accountId;
        accountName = resolvedName;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final accountProvider = Provider.of<AccountProvider>(context, listen: false);
    _accountId = accountProvider.activeAccountId;
    final activeAccount = accountProvider.activeAccountData;
    accountName = activeAccount?['name']?.toString() ??
        activeAccount?['displayName']?.toString() ??
        activeAccount?['id']?.toString() ??
        '';

    _loadBranding(_accountId);
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

    _updatedAtController = TextEditingController(text: _formatUpdatedAt());

    _loadLedgers().then((_) async {
      if (isEditMode && widget.receiptData != null) {
        _loadReceiptData(widget.receiptData!);

        //  After ledgers are loaded, re-select ledger to compute outstanding
        final ledgerId = widget.receiptData!['ledgerId']?.toString() ?? '';
        if (ledgerId.isNotEmpty) {
          final match =
              _ledgers.where((l) => l['id']?.toString() == ledgerId).toList();
          if (match.isNotEmpty) {
            await _onLedgerSelected(
                match.first); //  this loads outstanding + bills
          }
        } else {
          // Fallback: match by clientName
          final name = widget.receiptData!['clientName']?.toString() ?? '';
          final match = _ledgers
              .where((l) => (l['name']?.toString() ?? '') == name)
              .toList();
          if (match.isNotEmpty) {
            await _onLedgerSelected(match.first);
          }
        }
      } else {
        _getNextVoucherNumber();
      }
    });
  }

 String _formatUpdatedAt() {
  try {
    return DateFormat('dd/MM/yyyy hh:mm a').format(updatedAt.toDate());
  } catch (e) {
    return DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());
  }
}

  void _autoAllocate() {
    double paymentAmount = double.tryParse(_amountController.text) ?? 0.0;
    double remaining = paymentAmount;
    
    // Reset all allocations
    for (var bill in _pendingBills) {
      bill['allocatedAmount'] = 0.0;
    }

    if (remaining <= 0) {
      setState(() {
        _totalAllocated = 0.0;
        _advanceAmount = 0.0;
      });
      return;
    }

    // Pass 1: Exact match
    bool exactMatchFound = false;
    for (var bill in _pendingBills) {
      double outstanding = (bill['outstanding'] as num).toDouble();
      if ((outstanding - remaining).abs() < 0.01 && outstanding > 0) {
        bill['allocatedAmount'] = remaining;
        remaining = 0;
        exactMatchFound = true;
        break;
      }
    }

    // Pass 2: FIFO (if no exact match)
    if (!exactMatchFound) {
      // Create a temporary list to sort by createdAt for strict FIFO
      var sortedBills = List<Map<String, dynamic>>.from(_pendingBills);
      sortedBills.sort((a, b) {
        final aCreated = a['createdAt'] as Timestamp?;
        final bCreated = b['createdAt'] as Timestamp?;
        if (aCreated == null && bCreated == null) return 0;
        if (aCreated == null) return 1;
        if (bCreated == null) return -1;
        return aCreated.compareTo(bCreated);
      });

      for (var bill in sortedBills) {
        if (remaining <= 0) break;
        double outstanding = (bill['outstanding'] as num).toDouble();
        if (outstanding > 0) {
          if (remaining >= outstanding) {
            bill['allocatedAmount'] = outstanding;
            remaining -= outstanding;
          } else {
            bill['allocatedAmount'] = remaining;
            remaining = 0;
          }
        }
      }
      
      // Update original _pendingBills with allocated amounts
      for (var bill in _pendingBills) {
        var match = sortedBills.firstWhere((sb) => sb['id'] == bill['id'], orElse: () => {});
        if (match.isNotEmpty) {
          bill['allocatedAmount'] = match['allocatedAmount'] ?? 0.0;
        }
      }
    }

    setState(() {
      _totalAllocated = paymentAmount - remaining;
      _advanceAmount = remaining;
    });
  }

  void _onAllocationChanged(String billId, String value) {
    double paymentAmount = double.tryParse(_amountController.text) ?? 0.0;
    double newVal = double.tryParse(value) ?? 0.0;

    double newTotal = 0.0;
    for (var bill in _pendingBills) {
      if (bill['id'] == billId) {
        double outstanding = (bill['outstanding'] as num).toDouble();
        if (newVal > outstanding) newVal = outstanding; // can't overpay a bill
        bill['allocatedAmount'] = newVal;
      }
      newTotal += (bill['allocatedAmount'] as num?)?.toDouble() ?? 0.0;
    }

    setState(() {
      _totalAllocated = newTotal;
      _advanceAmount = paymentAmount > newTotal ? paymentAmount - newTotal : 0.0;
    });
  }

  Future<void> _selectUpdatedAt() async {
    final initial = updatedAt.toDate();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      updatedAt = Timestamp.fromDate(combined);
      _updatedAtController.text = _formatUpdatedAt();
    });
  }

  void _syncUpdatedAtFromController() {
    try {
      final parsed = DateFormat('dd/MM/yyyy hh:mm a')
          .parseStrict(_updatedAtController.text.trim());
      updatedAt = Timestamp.fromDate(parsed);
    } catch (e) {
      debugPrint('Invalid updatedAt value: $e');
    }
  }

  static String formatCityPinState({
    String city = '',
    String pin = '',
    String state = '',
  }) {
    final cityPin = city.isNotEmpty && pin.isNotEmpty ? '$city-$pin' : '';
    final formatted = cityPin.isNotEmpty && state.isNotEmpty
        ? '$cityPin, $state'
        : cityPin.isNotEmpty
            ? cityPin
            : state;
    return formatted.trim();
  }

  Future<void> _loadLedgers() async {
    try {
      final snapshot =
          await _accountCollection('ledgers').get();

      setState(() {
        _ledgers = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'name': data['name']?.toString() ?? 'Unknown',
            'gstin': data['salesTaxNo']?.toString() ?? '',
            'address': data['address']?.toString() ?? '',
            'city': data['city']?.toString() ?? '',
            'pin': data['pin']?.toString() ?? '',
            'state': data['state']?.toString() ?? '',
            'parentFolder': data['parentFolder']?.toString() ?? 'Uncategorized',
            'openingBalance': _asDouble(data['openingBalance']),
          };
        }).toList()
          ..sort((a, b) => (a['name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo((b['name'] ?? '').toString().toLowerCase()));
        _isLoadingClients = false;
      });
    } catch (e) {
      debugPrint(' Error loading ledgers: $e');
      setState(() => _isLoadingClients = false);
    }
  }

  Future<void> _getNextVoucherNumber() async {
    try {
      // Get the highest bill number for this voucher type
      final snapshot = await _accountCollection('receipts')
          .where('voucherType', isEqualTo: 'Receipt')
          .orderBy('receiptNo', descending: true)
          .limit(1)
          .get();

      int nextNumber = 1; // Start from 1 if no bills exist

      if (snapshot.docs.isNotEmpty) {
        final lastVoucherNo =
            snapshot.docs.first.data()['receiptNo']?.toString() ?? '0';
        // Extract number from formats like "INV001", "001", or "1"
        final match = RegExp(r'\d+').firstMatch(lastVoucherNo);
        if (match != null) {
          final matchedStr = match.group(0);
          if (matchedStr != null) {
            final lastNumber = int.tryParse(matchedStr) ?? 0;
            nextNumber = lastNumber + 1;
          }
        }
      }

      setState(() {
        // Format: INV001, INV002, etc. (or just numbers if you prefer)
        _voucherNoController.text = nextNumber.toString().padLeft(3, '0');
        // Alternative formats:
        // billNoController.text = 'INV${nextNumber.toString().padLeft(3, '0')}';
        // billNoController.text = nextNumber.toString(); // Plain number
      });
    } catch (e) {
      debugPrint(' Error getting next voucher number: $e');
      // Fallback to timestamp-based number
      setState(() {
        _voucherNoController.text =
            DateTime.now().millisecondsSinceEpoch.toString().substring(7);
      });
    }
  }

  //  CHECK FOR DUPLICATE VOUCHER NUMBERS
  Future<bool> _isDuplicateVoucherNumber(String receiptNo) async {
    try {
      final snapshot = await _accountCollection('receipts')
          .where('receiptNo', isEqualTo: receiptNo)
          .get();

      // If in edit mode, exclude the current receipt from duplicate check
      if (isEditMode && widget.receiptId != null) {
        final filteredDocs =
            snapshot.docs.where((doc) => doc.id != widget.receiptId).toList();
        return filteredDocs.isNotEmpty;
      }

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint(' Error checking duplicate voucher: $e');
      return false;
    }
  }

//  FIXED: Auto-fetch ledger details & pending bills
  Future<void> _onLedgerSelected(Map<String, dynamic> ledger) async {
    _clientNameController.text = ledger['name']?.toString() ?? '';
    setState(() {
      _selectedLedgerId = ledger['id']?.toString() ?? '';
      _clientGstinController.text = ledger['gstin']?.toString() ?? '';
      _clientAddressController.text = ledger['address']?.toString() ?? '';
      _clientCityController.text = ledger['city']?.toString() ?? '';
      _clientCPSController.text = formatCityPinState(
        city: (ledger['city'] ?? '').toString(),
        pin: (ledger['pin'] ?? '').toString(),
        state: (ledger['state'] ?? '').toString(),
      );
      _clientPinController.text = ledger['pPin']?.toString() ?? '';
      _clientStateController.text = ledger['state']?.toString() ?? '';
      _selectedParentFolder =
          ledger['parentFolder']?.toString() ?? 'Uncategorized';
      _isLoadingBills = true;
    });

    // Fetch pending bills for this ledger
    try {
      final ledgerName = ledger['name']?.toString() ?? '';
      if (ledgerName.isEmpty) {
        setState(() => _isLoadingBills = false);
        return;
      }

      final billsSnapshot = await _accountCollection('bills')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final receiptsSnapshot = await _accountCollection('receipts')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final purchasesSnapshot = await _accountCollection('purchases')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final paymentsSnapshot = await _accountCollection('payments')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final creditNotesSnapshot = await _accountCollection('credit_notes')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final parentFolder = (ledger['parentFolder'] ?? '').toString();
      final isCreditor = parentFolder.toLowerCase().contains('creditor');
      final openingBalance = _asDouble(ledger['openingBalance']);
      double ledgerBalance = isCreditor ? -openingBalance : openingBalance;

      for (final doc in billsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final isDebit = voucherType == 'Sales' || voucherType == 'Debit Note';
        ledgerBalance += isDebit ? amount : 0.0;
        ledgerBalance -= isDebit ? 0.0 : amount;
      }
      for (final doc in receiptsSnapshot.docs) {
        if (isEditMode && doc.id == widget.receiptId) continue;
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Receipt';
        final amount = _asDouble(data['amount']);
        final isCredit = voucherType == 'Receipt';
        ledgerBalance += isCredit ? 0.0 : amount;
        ledgerBalance -= isCredit ? amount : 0.0;
      }
      for (final doc in purchasesSnapshot.docs) {
        final data = doc.data();
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        ledgerBalance -= amount;
      }
      for (final doc in paymentsSnapshot.docs) {
        final data = doc.data();
        final amount = _asDouble(data['amount']);
        ledgerBalance += amount;
      }
      for (final doc in creditNotesSnapshot.docs) {
        final data = doc.data();
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        ledgerBalance -= amount;
      }

      // Calculate outstanding per bill
      final billsData = <Map<String, dynamic>>[];
      double totalBillPending = openingBalance;

      for (var billDoc in billsSnapshot.docs) {
        final bill = billDoc.data();
        final billAmount =
            double.tryParse(bill['grandTotal']?.toString() ?? '0') ?? 0;

        // Check if this bill has any receipts
        double paidAmount = 0;
        Timestamp? latestTransactionAt;
        for (var receiptDoc in receiptsSnapshot.docs) {
          if (isEditMode && receiptDoc.id == widget.receiptId) {
            continue; // Exclude the current receipt from outstanding calculations
          }
          final receipt = receiptDoc.data();
          bool matched = false;

          if (receipt.containsKey('allocations') && receipt['allocations'] is List) {
            final allocations = receipt['allocations'] as List;
            for (var alloc in allocations) {
              if (alloc is Map && alloc['billId']?.toString() == billDoc.id) {
                paidAmount += _asDouble(alloc['allocatedAmount']);
                matched = true;
              }
            }
          } else if (receipt['billId']?.toString() == billDoc.id) {
            // Legacy format fallback
            paidAmount += _asDouble(receipt['amount']);
            matched = true;
          }

          if (matched) {
            final receiptUpdatedAt = receipt['updatedAt'];
            final receiptCreatedAt = receipt['createdAt'];
            final candidateTimestamp = receiptUpdatedAt is Timestamp
                ? receiptUpdatedAt
                : receiptCreatedAt is Timestamp
                    ? receiptCreatedAt
                    : null;

            if (candidateTimestamp != null &&
                (latestTransactionAt == null ||
                    candidateTimestamp.compareTo(latestTransactionAt) > 0)) {
              latestTransactionAt = candidateTimestamp;
            }
          }
        }

        for (var cnDoc in creditNotesSnapshot.docs) {
          final cn = cnDoc.data();
          final billNo = bill['billNo']?.toString().trim() ?? '';
          final cnBillRefs = cn['billRefs'];
          final matchesBill = billNo.isNotEmpty &&
              ((cnBillRefs is List &&
                      cnBillRefs.map((e) => e.toString().trim()).contains(billNo)) ||
                  (cn['billRef']?.toString() ?? '')
                      .split(',')
                      .map((e) => e.trim())
                      .contains(billNo));
          if (matchesBill) {
            paidAmount += double.tryParse(cn['grandTotal']?.toString() ?? '0') ?? 0;
            
            final cnUpdatedAt = cn['updatedAt'];
            final cnCreatedAt = cn['createdAt'];
            final candidateTimestamp = cnUpdatedAt is Timestamp
                ? cnUpdatedAt
                : cnCreatedAt is Timestamp
                    ? cnCreatedAt
                    : null;

            if (candidateTimestamp != null &&
                (latestTransactionAt == null ||
                    candidateTimestamp.compareTo(latestTransactionAt) > 0)) {
              latestTransactionAt = candidateTimestamp;
            }
          }
        }

        final outstanding = billAmount - paidAmount;
        if (outstanding > 0) {
          billsData.add({
            'id': billDoc.id,
            'billNo': bill['billNo']?.toString() ?? 'N/A',
            'date': bill['date']?.toString() ?? '',
            'amount': billAmount,
            'paid': paidAmount,
            'party': bill['party']?.toString() ?? '',
            'outstanding': outstanding,
            'createdAt': bill['createdAt'] is Timestamp
                ? bill['createdAt'] as Timestamp
                : bill['updatedAt'] is Timestamp
                    ? bill['updatedAt'] as Timestamp
                    : null,
            'hasRecentActivity': latestTransactionAt != null,
            'latestTransactionAt': latestTransactionAt ??
                (bill['updatedAt'] is Timestamp
                    ? bill['updatedAt'] as Timestamp
                    : bill['createdAt'] is Timestamp
                        ? bill['createdAt'] as Timestamp
                        : null),
          });
          totalBillPending += outstanding;
        }
      }

      if (isEditMode && _selectedBillId.isNotEmpty) {
        final alreadyIncluded = billsData.any((bill) =>
            (bill['id']?.toString() ?? '') == _selectedBillId);
        if (!alreadyIncluded) {
          Map<String, dynamic>? selectedBill;
          String selectedBillDocId = _selectedBillId;

          for (final doc in billsSnapshot.docs) {
            if (doc.id == _selectedBillId) {
              selectedBill = doc.data();
              break;
            }
          }

          if (selectedBill == null) {
            final doc = await _accountCollection('bills')
                .doc(_selectedBillId)
                .get();
            if (doc.exists) {
              selectedBill = doc.data();
            }
          }

          if (selectedBill == null) {
            debugPrint(' Selected bill not found: $_selectedBillId');
          } else {
          final selectedBillAmount =
              double.tryParse(selectedBill['grandTotal']?.toString() ?? '0') ?? 0;
          billsData.add({
            'id': selectedBillDocId,
            'billNo': selectedBill['billNo']?.toString() ?? 'N/A',
            'date': selectedBill['date']?.toString() ?? '',
            'amount': selectedBillAmount,
            'paid': selectedBillAmount,
            'outstanding': 0.0,
            'createdAt': selectedBill['createdAt'] is Timestamp
                ? selectedBill['createdAt'] as Timestamp
                : selectedBill['updatedAt'] is Timestamp
                    ? selectedBill['updatedAt'] as Timestamp
                    : null,
            'hasRecentActivity': true,
            'latestTransactionAt': selectedBill['updatedAt'] is Timestamp
                ? selectedBill['updatedAt'] as Timestamp
                : selectedBill['createdAt'] is Timestamp
                    ? selectedBill['createdAt'] as Timestamp
                    : null,
            'isSelectedClosed': true,
          });
          }
        }
      }

      billsData.sort((a, b) {
        final aLatest = a['latestTransactionAt'] as Timestamp?;
        final bLatest = b['latestTransactionAt'] as Timestamp?;
        final aCreated = a['createdAt'] as Timestamp?;
        final bCreated = b['createdAt'] as Timestamp?;

        final aHasTransaction = aLatest != null;
        final bHasTransaction = bLatest != null;

        if (aHasTransaction && bHasTransaction) {
          return bLatest.compareTo(aLatest);
        }

        if (aHasTransaction != bHasTransaction) {
          return aHasTransaction ? -1 : 1;
        }

        if (aCreated == null && bCreated == null) return 0;
        if (aCreated == null) return 1;
        if (bCreated == null) return -1;
        return aCreated.compareTo(bCreated);
      });

      setState(() {
        if (isEditMode && widget.receiptData != null && widget.receiptData!['allocations'] is List) {
          final savedAllocations = widget.receiptData!['allocations'] as List;
          for (var bill in billsData) {
            for (var savedAlloc in savedAllocations) {
              if (savedAlloc is Map && savedAlloc['billId']?.toString() == bill['id']) {
                bill['allocatedAmount'] = _asDouble(savedAlloc['allocatedAmount']);
              }
            }
          }
        }
        _pendingBills = billsData;
        _ledgerOutstandingBalance = ledgerBalance;
        _totalBillPending = totalBillPending;
        _isLoadingBills = false;
      });
    } catch (e) {
      debugPrint(' Error loading bills: $e');
      setState(() => _isLoadingBills = false);
    }
  }

  void _loadReceiptData(Map<String, dynamic> data) {
    _voucherNoController.text = data['receiptNo'] ?? '';
    _dateController.text = data['date'] ?? '';
    _clientNameController.text = data['clientName'] ?? '';
    _clientGstinController.text = data['clientGstin'] ?? '';
    _clientAddressController.text = data['clientAddress'] ?? '';
    _clientCityController.text = data['clientCity'] ?? '';
    _clientPinController.text = data['clientPin'] ?? '';
    _clientStateController.text = data['clientState'] ?? '';
    _clientCPSController.text = formatCityPinState(
      city: (data['clientCity'] ?? '').toString(),
      pin: (data['clientPin'] ?? '').toString(),
      state: (data['clientState'] ?? '').toString(),
    );
    _amountController.text = data['amount']?.toString() ?? '';
    _remarksController.text = data['remarks'] ?? '';
    _selectedReceiptMode = data['receiptMode'] ?? 'Cash';
    _selectedParentFolder = data['parentFolder'] ?? 'Uncategorized';
    _selectedBillId = data['billId'] ?? '';
    
    if (data['updatedAt'] != null) {
      if (data['updatedAt'] is Timestamp) {
        updatedAt = data['updatedAt'];
        _updatedAtController.text = _formatUpdatedAt();
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _saveReceipt() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    //  CHECK FOR DUPLICATE VOUCHER NUMBER
    final isDuplicate =
        await _isDuplicateVoucherNumber(_voucherNoController.text);
    if (isDuplicate) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message:
              'Voucher number ${_voucherNoController.text} already exists! Please use a different number.',
          type: SnackBarType.error,
        );
      }
      return;
    }

    setState(() => _isGeneratingPdf = true);

    try {
      final amount = double.parse(_amountController.text);
      _syncUpdatedAtFromController();
      
      List<Map<String, dynamic>> allocations = [];
      List<String> billRefNos = [];
      
      for (var bill in _pendingBills) {
        double alloc = (bill['allocatedAmount'] as num?)?.toDouble() ?? 0.0;
        if (alloc > 0) {
          allocations.add({
            'billId': bill['id'],
            'billNo': bill['billNo'],
            'allocatedAmount': alloc,
            'billTotalAmount': bill['amount'],
          });
          billRefNos.add(bill['billNo']?.toString() ?? 'N/A');
          billParty = bill['party']?.toString() ?? ''; // Take party from the last allocated bill
        }
      }
      
      String billRefNo = allocations.isNotEmpty 
          ? billRefNos.join(', ') 
          : 'General Receipt (No Bill)';
          
      String? legacyBillId = allocations.length == 1 ? allocations.first['billId'] : null;
      if (allocations.length == 1) {
         billAmount = allocations.first['billTotalAmount']?.toString() ?? '0';
      } else {
         billAmount = '0';
      }

      final receiptData = {
        'receiptNo': _voucherNoController.text,
        'date': _dateController.text,
        'ledgerId': _selectedLedgerId,
        'party': billParty,
        'clientName': _clientNameController.text,
        'clientGstin': _clientGstinController.text,
        'clientAddress': _clientAddressController.text,
        'clientCity': _clientCityController.text,
        'clientPin': _clientPinController.text,
        'clientState': _clientStateController.text,
        'clientCPS': _clientCPSController.text,
        'billId': legacyBillId,
        'billRefNo': billRefNo,
        'allocations': allocations,
        'amount': amount,
        'receiptMode': _selectedReceiptMode,
        'remarks': _remarksController.text,
        'voucherType': 'Receipt',
        'parentFolder': _selectedParentFolder,
        'updatedAt': updatedAt,
      };

      String receiptDocId;
      if (isEditMode) {
        await _accountCollection('receipts')
            .doc(widget.receiptId)
            .update(receiptData);
        receiptDocId = widget.receiptId!;
        if(!kDebugMode){
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.updated,
          title: '$accountName: Receipt ${receiptData['receiptNo']} updated',
          body: '$accountName: Receipt ${receiptData['receiptNo']} was updated successfully.',
          source: 'Receipt Voucher',
          payload: {
            'module': 'voucher',
            'entityType': 'Receipt',
            'entityName': receiptData['receiptNo']?.toString(),
            'identifier': receiptData['receiptNo']?.toString(),
            'partyName': receiptData['clientName']?.toString(),
            'primaryDetail': '₹$amount',
            'secondaryDetail': receiptData['date']?.toString() ?? '',
            'collection': 'receipts',
            'voucherType': 'Receipt',
            'voucherId': receiptDocId,
          },
        );
        }}
      } else {
        receiptData['createdAt'] = DateTime.now();
        final docRef = await _accountCollection('receipts').add(receiptData);
        receiptDocId = docRef.id;
        if(!kDebugMode){
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.created,
          title: '$accountName: Receipt ${receiptData['receiptNo']} created',
          body: '$accountName: Receipt ${receiptData['receiptNo']} was created successfully.',
          source: 'Receipt Voucher',
          payload: {
            'module': 'voucher',
            'entityType': 'Receipt',
            'entityName': receiptData['receiptNo']?.toString(),
            'identifier': receiptData['receiptNo']?.toString(),
            'partyName': receiptData['clientName']?.toString(),
            'primaryDetail': '₹$amount',
            'secondaryDetail': receiptData['date']?.toString() ?? '',
            'collection': 'receipts',
            'voucherType': 'Receipt',
            'voucherId': receiptDocId,
          },
        );
        }}}

      // Generate + Upload PDF
      final pdfBytes = await ReceiptPdfService.generateReceiptReceipt(
        context: context,
        receiptNo: _voucherNoController.text,
        date: _dateController.text,
        updatedAt: updatedAt,
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAddressController.text,
        clientCPS: _clientCPSController.text,
        amount: _amountController.text,
        receiptMode: _selectedReceiptMode,
        remarks: _remarksController.text,
        billRefNo: billRefNo,
        billAmount: billAmount,
          accountBranding: {
          'logoData': logoData,
          'logoAsset': voucherLogoImage,
          'gstin': _accountGstin,
          'bank': _accountBank,
          'bankAc': _accountBankAc,
          'ifsc': _accountIfsc,
          'name': _accountName,
          'address': _accountAddress,
          'contactNo': _accountContactNo,
          'phone': _accountPhone,
         
        },);

      final pdfUrl = await ReceiptPdfService.uploadReceiptPdfToFirebase(
        pdfBytes: pdfBytes,
        receiptNo: _voucherNoController.text,
        clientName: _clientNameController.text,
        accountId: _accountId,
      );


      // Save PDF URL to Firestore
      await _accountCollection('receipts')
          .doc(receiptDocId)
          .update({
        'url': pdfUrl,
        'pdfGeneratedAt': DateTime.now(),
      });

      if (mounted) {
        setState(() => _isGeneratingPdf = false);

        CustomSnackBar.show(
          context,
          message: isEditMode
              ? 'Payment Receipt updated successfully'
              : 'Payment Receipt saved successfully',
          type: SnackBarType.success,
        );

        //  CLEAR FORM AFTER SUCCESSFUL SAVE
        if (!isEditMode) {
          _clearForm();
        }
      final isMobile = MediaQuery.of(context).size.width <= 600;

        if(isEditMode && mounted && isMobile){
          Navigator.of(context).pop(); // Close the form after editing
        }
      }
    } catch (e) {
      debugPrint(' Error: $e');
      if (mounted) setState(() => _isGeneratingPdf = false);
      CustomSnackBar.show(
        context,
        message: 'error: $e',
        type: SnackBarType.error,
      );
    }
  }

  //  CLEAR FORM AFTER SUCCESSFUL SUBMISSION
  void _clearForm() {
    _voucherNoController.clear();
    _clientNameController.clear();
    _amountController.clear();
    _remarksController.clear();
    _clientGstinController.clear();
    _clientAddressController.clear();
    _selectedBillId = '';
    _selectedReceiptMode = 'Cash';
    _selectedLedgerId = '';
    _ledgerOutstandingBalance = 0;
    _pendingBills.clear();
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

    // Get next voucher number for the next entry
    _getNextVoucherNumber();

    if (_autocompleteController != null) {
      _autocompleteController!.clear();
    }
  }

  @override
  void dispose() {
    _voucherNoController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _amountController.dispose();
    _remarksController.dispose();
    _clientGstinController.dispose();
    _clientAddressController.dispose();
    _updatedAtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
        bool isMobile =  MediaQuery.of(context).size.width <= 600;

    return Shortcuts(
      shortcuts: <LogicalKeySet, Intent>{
        LogicalKeySet(LogicalKeyboardKey.enter): const NextFocusIntent(),
        LogicalKeySet(LogicalKeyboardKey.numpadEnter): const NextFocusIntent(),
        LogicalKeySet(LogicalKeyboardKey.tab): const NextFocusIntent(),
        LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.enter):
            const PreviousFocusIntent(),
        LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.tab):
            const PreviousFocusIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          NextFocusIntent: CallbackAction<NextFocusIntent>(onInvoke: (intent) {
            // Normal tab behavior
            FocusManager.instance.primaryFocus?.nextFocus();
            return null;
          }),
          PreviousFocusIntent:
              CallbackAction<PreviousFocusIntent>(onInvoke: (_) {
            FocusManager.instance.primaryFocus?.previousFocus();
            return null;
          }),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            // appBar: AppBar(
            //   title: Text(
            //     isEditMode ? 'Edit Payment' : 'Payment Receipt',
            //     style: Theme.of(context).textTheme.titleLarge,
            //   ),
            //   backgroundColor: Theme.of(context).colorScheme.surface,
            //   elevation: 0,
            // ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  child: 
                
                  Container(
                   margin: isMobile? const EdgeInsets.only(
                        left: 10, right: 10):
                        const EdgeInsets.only(
                        top: 50, left: 20, right: 20, bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    border:  isMobile?Border.all(width: 0): Border.all(
                        color: Theme.of(context).colorScheme.secondary,
                        width: 1.5,
                      ),
                      
                      // boxShadow: [
                      //   BoxShadow(
                      //     color: Theme.of(context).shadowColor,
                      //     blurRadius: 8,
                      //     spreadRadius: 2,
                      //   ),
                      // ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Voucher Number & Date
                          Row(
                            children: [
                                SizedBox(
                        width: isMobile ? 140 : 180,
                        child: 
                               Column(
                            children: [
                               Align(
                                alignment: Alignment.centerLeft,
                                
                                child: Text('No.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),),
                              const SizedBox(height: 6),
                          _buildTextField(
                                  controller: _voucherNoController,
                                  label: '',
                                  validator: (v) => v?.isEmpty ?? true
                                      ? 'Enter voucher no.'
                                      : null,
                                ),
                              
                            ],),
                                ),
                              const SizedBox(width: 12),
                              Expanded(child: 
                                 SizedBox(
                                   child: 
                               Column(
                            children: [
                               Align(
                                alignment: Alignment.centerLeft,
                                
                                child: Text('Date', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),),
                              const SizedBox(height: 6),
                            _buildTextField(
                                  controller: _dateController,
                                  label: '',
                                  readOnly: false,
                                  suffixIcon: Icon(Iconsax.calendar_2, size: 22, color: Theme.of(context).iconTheme.color),
                                  onTap: _selectDate,
                                  validator: (v) =>
                                      v?.isEmpty ?? true ? 'Select date' : null,
                                ),
                              
                            ],
                          ),
                                 )
                          ),],
                          ),
                         
                          const SizedBox(height: 16),
                          // Editable Receipt generated at (date + time) used for PDF
                       
                              SizedBox(
                                child: Column(
                                  children: [
                                     Align(
                                alignment: Alignment.centerLeft,
                                
                                child: Row(
                                  children: [
                                    Text(
                                      'Generated At',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                  const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),],),
                                     ),
                                 const SizedBox(height: 6),
                            _buildTextField(
                                  controller: _updatedAtController,
                                  label: 'dd/MM/yyyy hh:mm a',
                                  suffixIcon: IconButton(
                                    icon: Icon(Iconsax.clock, size: 22, color: Theme.of(context).iconTheme.color),
                                    onPressed: _selectUpdatedAt,
                                  ),
                                  onChanged: (value) {
                                    try {
                                      final dt = DateFormat('dd/MM/yyyy hh:mm a').parseStrict(value);
                                      updatedAt = Timestamp.fromDate(dt);
                                    } catch (e) {
                                      // ignore parse errors; keep previous value or handle during save
                                    }
                                  },
                                ),
                            ],),
                              ),


                          const SizedBox(height: 16),

                          //  ledger AUTOCOMPLETE (Auto-fetch details)
    SizedBox(child:
                            Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child:
                                Row(
                                  children: [
                                    Text(
                                      'Ledger Name',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                  const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),],),),
                      const SizedBox(height: 6),  DropdownSearch<Map<String, dynamic>>(
                            items: _ledgers,
                            itemAsString: (ledger) =>
                                ledger['name']?.toString() ?? '',
                            selectedItem: _selectedLedgerId.isEmpty
                                ? null
                                : (() {
                                    try {
                                      return _ledgers.firstWhere(
                                        (l) =>
                                            (l['id']?.toString() ?? '') ==
                                            _selectedLedgerId,
                                      );
                                    } catch (_) {
                                      return null;
                                    }
                                  })(),
                            compareFn: (a, b) =>
                                (a['id']?.toString() ?? '') ==
                                (b['id']?.toString() ?? ''),
                            dropdownBuilder: (context, selectedItem) {
                              final text = (selectedItem == null)
                                  ? 'Select Ledger'
                                  : (selectedItem['name']?.toString() ?? '');
                              return Text(
                                text,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                            dropdownDecoratorProps: DropDownDecoratorProps(
                              baseStyle: TextStyle(
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                              ),
                              dropdownSearchDecoration: InputDecoration(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 0,
                                ),
                                filled: true,
                                fillColor: Theme.of(context).cardColor,
                                hintText: 'Select supplier',
                                hintStyle: TextStyle(
                                  color: Theme.of(context).hintColor,
                                ),
                                border: const OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(10)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(10),
                                  ),
                                  borderSide: BorderSide(
                                    color: Theme.of(context)
                                        .secondaryHeaderColor,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary,
                                    width: 0.5,
                                  ),
                                ),
                              ),
                            ),
                            popupProps: PopupProps.menu(
                              showSearchBox: true,
                              menuProps: MenuProps(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              searchFieldProps: TextFieldProps(
                                autofocus: true,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontSize: 13,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search supplier',
                                  hintStyle: TextStyle(
                                    color: Theme.of(context).hintColor,
                                  ),
                                ),
                              ),
                              itemBuilder: (context, item, isSelected) {
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    item['name']?.toString() ?? '',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                );
                              },
                            ),
                            validator: (ledger) =>
                                ledger == null ? 'Select supplier' : null,
                            onChanged: (ledger) async {
                              if (ledger == null) {
                                setState(() {
                                  _selectedLedgerId = '';
                                  _selectedParentFolder = 'Uncategorized';
                                  _clientNameController.clear();
                                  _clientGstinController.clear();
                                  _clientAddressController.clear();
                                  _clientCityController.clear();
                                  _clientPinController.clear();
                                  _clientStateController.clear();
                                  _clientCPSController.clear();
                                  _selectedBillId = '';
                                  _ledgerOutstandingBalance = 0;
                                  _pendingBills.clear();
                                });
                                return;
                              }

                              await _onLedgerSelected(ledger);
                            },
                          ),
                              ],),),
                          const SizedBox(height: 16),

                          //  AUTO-POPULATED FIELDS
                          Row(
                            children: [
                               Expanded(
                          child:
                               SizedBox(child:
                            Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child:
                                Text('GSTIN',style:  Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),),),
                      const SizedBox(height: 6), 
                       
                             _buildTextField(
                                  controller: _clientGstinController,
                                  label: 'GSTIN',
                                  readOnly: true,
                                ),
                              ],),),
                        ),
                              const SizedBox(width: 12),
                              if (MediaQuery.of(context).size.width >= 600)
                                Expanded(
                                  child:  SizedBox(child:
                            Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child:
                                Text('GSTIN',style:  Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),),),
                      const SizedBox(height: 6), 
                                   Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                        color: Theme.of(context)
                                          .cardColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Ledger Balance',
                                              style: Theme.of(context).textTheme.titleMedium ?.copyWith(
                                                fontSize: 13,
                                              ),
                                            ),
                                            if ((_totalBillPending - _ledgerOutstandingBalance).abs() > 0.01)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 2),
                                                child: Text(
                                                  'Unallocated: ₹ ${(_totalBillPending - _ledgerOutstandingBalance).toStringAsFixed(2)}',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: Theme.of(context).colorScheme.error,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        Text(
                                          isEditMode
                                              ? '₹ ${_ledgerOutstandingBalance.toDouble()}'
                                              : '₹ ${_ledgerOutstandingBalance.toStringAsFixed(2)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                fontSize: 17,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],),),
                                ),
                            
                              if (MediaQuery.of(context).size.width < 600)
                                Expanded(
                                 child:
                            SizedBox(child:
                            Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child:
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Ledger Balance',style:  Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: Theme.of(context).textTheme.bodySmall?.color,
                                        ),),
                                        if ((_totalBillPending - _ledgerOutstandingBalance).abs() > 0.01)
                                          Text(
                                            'Unallocated: ₹ ${(_totalBillPending - _ledgerOutstandingBalance).toStringAsFixed(2)}',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Theme.of(context).colorScheme.error,
                                              fontSize: 11,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                      const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .secondaryHeaderColor,
                                      ),
                                    ),
                                    child:
                                        
                                        Text(
                                          isEditMode
                                              ? '₹ ${_ledgerOutstandingBalance.toDouble()}'
                                              : '₹ ${_ledgerOutstandingBalance.toStringAsFixed(2)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                fontSize: 16,
                                              ),
                                      
                                    
                                    ),
                                  ),
                              ],),),
                                ),
                            ],
                          ),
                            if(_pendingBills.isNotEmpty)

                          const SizedBox(height: 16),

               ...[
                            if(_pendingBills.isNotEmpty)
                            SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Pending Bills',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                  const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),

                                GestureDetector(
                                  onTap:() {
                                    setState(() {
                                      isView = !isView;
                                    });
                                  },
                                  child:Row(
                                    children:[
                                      isView?Text('Close',style: TextStyle(
                                        color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                                      )): Text('View',style: TextStyle(
                                        color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                                      )),
                                      const SizedBox(width: 3),
                                      Icon(isView? Icons.keyboard_arrow_up: Icons.keyboard_arrow_down)
                                      ]),)
                                
                                ],),

                                  ),
                                  const SizedBox(height: 6),
                                  if (_pendingBills.isNotEmpty && isView)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: Theme.of(context).secondaryHeaderColor),
                                      ),
                                      child: Column(
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Row(
                                              children: [
                                                Expanded(flex: 3, child: Text('Bill Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
                                                Expanded(flex: 2, child: Text('Outstanding', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
                                                Expanded(flex: 2, child: Text('Allocated', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
                                              ],
                                            ),
                                          ),
                                          Divider(height: 1),
                                          ..._pendingBills.map((bill) {
                                            final billRefNo = bill['billNo']?.toString() ?? 'N/A';
                                            final date = bill['date']?.toString() ?? '';
                                            final originalOutstanding = (bill['outstanding'] as num?)?.toDouble() ?? 0;
                                            final allocated = (bill['allocatedAmount'] as num?)?.toDouble() ?? 0.0;
                                            final remainingOutstanding = originalOutstanding - allocated;
                                            
                                            return Padding(
                                              padding: const EdgeInsets.all(8.0),
                                              child: Row(
                                                children: [
                                                  Expanded(flex: 3, child: Text('$billRefNo\n$date', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface))),
                                                  Expanded(flex: 2, child: Text('₹${remainingOutstanding.toStringAsFixed(2)}', style: TextStyle(fontSize: 13, color: remainingOutstanding == 0 ? Colors.green : Theme.of(context).colorScheme.onSurface))),
                                                  Expanded(
                                                    flex: 2, 
                                                    child: TextFormField(
                                                      // Use initialValue so it updates correctly when state changes
                                                      key: Key('${bill['id']}_$allocated'), 
                                                      initialValue: allocated > 0 ? allocated.toStringAsFixed(2) : '',
                                                      keyboardType: TextInputType.number,
                                                      style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
                                                      decoration: InputDecoration(
                                                        isDense: true,
                                                        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                                        border: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).secondaryHeaderColor)),
                                                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).secondaryHeaderColor)),
                                                      ),
                                                      onChanged: (val) {
                                                        _onAllocationChanged(bill['id']?.toString() ?? '', val);
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                          Divider(height: 1),
                                          Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Row(
                                              children: [
                                                Expanded(flex: 5, child: Text('Total Allocated:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.right)),
                                                Expanded(flex: 2, child: Padding(padding: EdgeInsets.only(left: 8), child: Text('₹${_totalAllocated.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.onSurface)))),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Row(
                                              children: [
                                                Expanded(flex: 5, child: Text('Advance (Unallocated):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.right)),
                                                Expanded(flex: 2, child: Padding(padding: EdgeInsets.only(left: 8), child: Text('₹${_advanceAmount.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green)))),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (_pendingBills.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          'No pending bills',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color
                                                    ?.withValues(alpha: 0.8),
                                              ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                            
                        

                          // Amount  SizedBox(child:
                            SizedBox(
                                child: Column(
                                  children: [
                                     Align(
                                alignment: Alignment.centerLeft,
                                
                                 child: Row(
                                  children: [
                                    Text(
                                      'Amount',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                  const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),],),
                                     ),
                                 const SizedBox(height: 6),
                          _buildTextField(
                            controller: _amountController,
                            label: 'Amount Received',
                            prefixText: '₹ ',
                            keyboardType: TextInputType.number,
                            onChanged: (val) => _autoAllocate(),
                            validator: (v) {
                              if (v?.isEmpty ?? true) return 'Enter amount';
                              if (double.tryParse(v!) == null) {
                                return 'Invalid amount';
                              }
                              return null;
                            },
                          ),
                         ], ),),
                          const SizedBox(height: 16),

                          SizedBox(
                                child: Column(
                                  children: [
                                     Align(
                                alignment: Alignment.centerLeft,
                                
                                child: 
                                    Text(
                                      'Payment Mode',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                     ),
                                 const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedReceiptMode,
                            borderRadius: BorderRadius.circular(20),
                                
                          decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                          
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,))
                            ,enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,)),
                            filled: true,
                             focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.secondary,
                          width: 0.5,
                        )
                      ),
                            fillColor: Theme.of(context).cardColor,
                          ),
                            items: [
                              'Cash',
                              'Cheque',
                              'Bank Transfer',
                              'UPI',
                              'Card'
                            ]
                                .map((mode) => DropdownMenuItem(
                                      value: mode,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(25),
                                        ),
                                        child: Text(
                                          mode,
                                          style:
                                             Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontSize: 15,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedReceiptMode = value);
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          // Remarks
                          SizedBox(
                                child: Column(
                                  children: [
                                     Align(
                                alignment: Alignment.centerLeft,
                                
                                child: 
                                    Text(
                                      'Remarks',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                      ),
                                ),
                                     ),
                                 const SizedBox(height: 6),
                          _buildTextField(
                            controller: _remarksController,
                            label: 'Remarks',
                            maxLines: 3,
                          ),
                                  ],),),
                                  ],),),
                          const SizedBox(height: 24),

                          // Buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // ElevatedButton(
                              //   onPressed: () => Navigator.pop(context),
                              //   style: ElevatedButton.styleFrom(
                              //     backgroundColor: const Color.fromARGB(255, 217, 217, 217),
                              //     foregroundColor: const Color.fromARGB(255, 34, 34, 34),
                              //     padding: const EdgeInsets.symmetric(
                              //       horizontal: 24,
                              //       vertical: 12,
                              //     ),
                              //     shape: RoundedRectangleBorder(
                              //       borderRadius: BorderRadius.circular(25),
                              //     ),
                              //   ),
                              //   child: const Text('Cancel'),
                              // ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                 if (_isGeneratingPdf | _isLoadingBills | _isLoadingClients )
          
            Container(
              color: Colors.black.withValues(alpha: 0.80),
              child: const Center(child: JumpingDotsLoader()),
            ),
              ],
            ),
             bottomNavigationBar:
             !_isGeneratingPdf?
              SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child:ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                       GestureDetector(
                          onTap: _isGeneratingPdf ? null : _saveReceipt,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 100,vertical: 10),
                            decoration:  BoxDecoration(
                              color: Theme.of(context).colorScheme.secondary.withAlpha(60),

                              border: Border.all(width: 1, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
                              borderRadius: BorderRadius.circular(10),
                              
                            ),
                            child: 
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              
                                Text(
                                  'Generate',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ):
            const SizedBox.shrink(),
      
          ),
        ),
      ),
    );
  }

  //  HELPER: Build TextField
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? prefixText,
    bool readOnly = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    int maxLines = 1,
    FocusNode? focusNode,
    VoidCallback? onTap,
    void Function(String)? onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
       style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      readOnly: readOnly,
      keyboardType: keyboardType,
      maxLines: maxLines,
      focusNode: focusNode,
      onTap: onTap,
      onChanged: onChanged,
       decoration: InputDecoration(
          hintText: label,
        prefixText: prefixText,
        suffixIcon: suffixIcon,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,))
                            ,enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,)),
                            filled: true,
                             focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.secondary,
                          width: 0.5,
                        )
                      ),
                      fillColor: Theme.of(context).cardColor,
       ),
      validator: validator,
    );
  }
}
