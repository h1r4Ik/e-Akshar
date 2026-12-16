import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/utils/debit_credit_note_pdf_service.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:e_akshar/widget/multi_bill_picker_dialog.dart';


class Product {
  final String id = DateTime.now().microsecondsSinceEpoch.toString() +
      (math.Random().nextInt(10000)).toString();
  bool isSelected = false;
  String? sourceBillNo;

  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController hsnController = TextEditingController();
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController boxController = TextEditingController();
  final TextEditingController rateController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController discountIntController = TextEditingController();

  void dispose() {
    descriptionController.dispose();
    hsnController.dispose();
    qtyController.dispose();
    boxController.dispose();
    rateController.dispose();
    amountController.dispose();
    discountIntController.dispose();
  }

  Map<String, String> toMap() {
    return {
      'description': descriptionController.text.trim(),
      'hsn': hsnController.text.trim(),
      'qty': qtyController.text.trim().isNotEmpty ? qtyController.text.trim() : '0',
      'box': boxController.text.trim(),
      'discountInt': discountIntController.text.trim().isNotEmpty ? discountIntController.text.trim() : '0',
      'rate': rateController.text.trim().isNotEmpty ? rateController.text.trim() : '0',
      'amount': amountController.text.trim().isNotEmpty ? amountController.text.trim() : '0',
      if (sourceBillNo != null && sourceBillNo!.trim().isNotEmpty)
        'sourceBillNo': sourceBillNo!.trim(),
    };
  }
}

class AddDebitNote extends StatefulWidget {
  final String? noteId;
  final Map<String, dynamic>? noteData;

  const AddDebitNote({
    super.key,
    this.noteId,
    this.noteData,
  });

  @override
  State<AddDebitNote> createState() => _AddDebitNoteState();
}

class _AddDebitNoteState extends State<AddDebitNote> {
  final _formKey = GlobalKey<FormState>();
  final _productsScrollController = ScrollController();
  final _dbNoteNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _billRefController = TextEditingController();
  final _partyController = TextEditingController();
  final _reasonController = TextEditingController();

  final _clientNameController = TextEditingController();
  final _clientGstinController = TextEditingController();
  final _clientAddressController = TextEditingController();
  final _clientCityController = TextEditingController();
  final _clientPinController = TextEditingController();
  final _clientStateController = TextEditingController();
  final _clientCPSController = TextEditingController();
  
   final _partyNameController = TextEditingController();
  final _partyGstinController = TextEditingController();
  final _partyAddressController = TextEditingController();
  final _partyCityController = TextEditingController();
  final _partyPinController = TextEditingController();
  final _partyStateController = TextEditingController();
  final _partyCPSController = TextEditingController();


  final _totalController = TextEditingController(text: '0');
  final _discountAllController = TextEditingController(text: '0');
  final _discountedAmountController = TextEditingController();
  final _taxableAmountController = TextEditingController(text: '0');
  final _sgstController = TextEditingController(text: '2.5');
  final _cgstController = TextEditingController(text: '2.5');
  final _igstController = TextEditingController(text: '0');
  final _sgstAmountController = TextEditingController();
  final _cgstAmountController = TextEditingController();
  final _igstAmountController = TextEditingController();
  final _roundoffController = TextEditingController(text: '0.00');
  final _grandTotalController = TextEditingController(text: '0');
  static const String _defaultAccountId = 'akshar_depo';

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
  FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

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
  String accountName = '';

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
      if (!isEditMode && !_isLoadingNoteData) {
        _autoCalculateGstRate();
      }
    } catch (e) {
      debugPrint(' Error loading branding: $e');
    }
  }


  void _handleAccountSwitch(String accountId) {
    if (!_didInitAccount) {
      _didInitAccount = true;
      _accountId = accountId;
      _loadBranding(accountId);
      return;
    }
    if (_accountId == accountId) return;
    setState(() {
      _accountId = accountId;
      products = [Product()];
      _setupProductListeners(products[0]);
      _selectedParentFolder = 'Uncategorized';
      _selectedFormat = 1;
      _selectedBillRefs.clear();
      _billRefController.clear();
      _partyController.clear();
      _clientNameController.clear();
      _clientGstinController.clear();
      _clientAddressController.clear();
      _clientCityController.clear();
      _clientPinController.clear();
      _clientStateController.clear();
      _clientCPSController.clear();
      _partyNameController.clear();
      _partyGstinController.clear();
      _partyAddressController.clear();
      _partyCityController.clear();
      _partyPinController.clear();
      _partyStateController.clear();
      _partyCPSController.clear();
    });
    _getNextNoteNumber();
    _loadBranding(accountId);
  }

  bool _isGeneratingPdf = false;
  bool _didInitAccount = false;
  bool _isLoadingNoteData = false;
  List<Product> products = [];
  final List<String> _selectedBillRefs = [];
  String _selectedParentFolder = 'Uncategorized';
  int _selectedFormat = 1;

  bool get isEditMode => widget.noteId != null;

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
  void didUpdateWidget(covariant AddDebitNote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (isEditMode &&
        (widget.noteId != oldWidget.noteId || widget.noteData != oldWidget.noteData)) {
      if (widget.noteData != null) {
        _loadNoteData(widget.noteData!);
      } else if (widget.noteId != null) {
        _loadNoteById(widget.noteId!);
      }
    }
  }

  Future<void> _loadNoteById(String noteId) async {
    try {
      final doc = await _accountCollection('debit_notes').doc(noteId).get();
      if (doc.exists && doc.data() != null && mounted) {
        _loadNoteData(doc.data()!);
      }
    } catch (e) {
      debugPrint('Error loading debit note $noteId: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
    products = [Product()];
    _setupProductListeners(products[0]);

    _discountAllController.addListener(_calculateTotal);
    _sgstController.addListener(_calculateGrandTotal);
    _cgstController.addListener(_calculateGrandTotal);
    _igstController.addListener(_calculateGrandTotal);
    _clientGstinController.addListener(_autoCalculateGstRate);
    _partyGstinController.addListener(_autoCalculateGstRate);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isEditMode) {
        if (widget.noteData != null) {
          _loadNoteData(widget.noteData!);
        } else if (widget.noteId != null) {
          _loadNoteById(widget.noteId!);
        }
      } else {
        _getNextNoteNumber();
      }
    });
  }

  Future<void> _loadBillReferencesFromText(String rawInput) async {
    final billNos = rawInput
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (billNos.isEmpty) return;

    final missing = <String>[];
    for (final billNo in billNos) {
      if (_selectedBillRefs.contains(billNo)) continue;
      try {
        final snapshot = await _accountCollection('bills')
            .where('billNo', isEqualTo: billNo)
            .limit(1)
            .get();

        if (snapshot.docs.isNotEmpty) {
          final billData = snapshot.docs.first.data();
          await _appendFromBill(billData, fallbackBillNo: billNo);
        } else {
          missing.add(billNo);
        }
      } catch (e) {
        debugPrint('Error loading bill reference $billNo: $e');
      }
    }

    if (missing.isNotEmpty && mounted) {
      CustomSnackBar.show(
        context,
        message: 'Bill(s) not found: ${missing.join(', ')}',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _openMultiBillPicker() async {
    final selectedBills = await showDialog<List<Map<String, dynamic>>>(
      context: context,
      builder: (ctx) => MultiBillPickerDialog(
        billsCollection: _accountCollection('bills'),
        initiallySelectedBillNos: _selectedBillRefs,
      ),
    );

    if (selectedBills == null) return;

    final newSelectedNos = selectedBills
        .map((b) => (b['billNo'] ?? '').toString().trim())
        .where((b) => b.isNotEmpty)
        .toSet();

    // Remove bills that were unchecked in the dialog
    final toRemove = _selectedBillRefs
        .where((existing) => !newSelectedNos.contains(existing))
        .toList();
    for (final billNo in toRemove) {
      _removeBillRef(billNo);
    }

    // Append newly checked bills
    for (final billData in selectedBills) {
      final billNo = (billData['billNo'] ?? '').toString().trim();
      if (billNo.isNotEmpty && !_selectedBillRefs.contains(billNo)) {
        await _appendFromBill(billData, fallbackBillNo: billNo);
      }
    }
  }

  Future<void> _appendFromBill(
    Map<String, dynamic> billData, {
    String? fallbackBillNo,
  }) async {
    final billNo = (billData['billNo'] ?? fallbackBillNo ?? '').toString().trim();
    if (billNo.isNotEmpty && _selectedBillRefs.contains(billNo)) {
      return;
    }

    String partyRaw = (billData['party'] ?? '').toString();
    String clientNameRaw = (billData['clientName'] ?? '').toString();
    String clientGstinRaw = (billData['clientGstin'] ?? '').toString();
    String clientAddressRaw = (billData['clientAddress'] ?? '').toString();
    String clientCityRaw = (billData['clientCity'] ?? '').toString();
    String clientPinRaw = (billData['clientPin'] ?? '').toString();
    String clientStateRaw = (billData['clientState'] ?? '').toString();
    String clientCPSRaw = (billData['clientCPS'] ?? '').toString();

    // Extract base party name by splitting at '-' for the Creditor (partyRaw)
    String creditorName = partyRaw;
    if (partyRaw.contains('-')) {
      creditorName = partyRaw.split('-')[0].trim();
    }

    final isFirstBill = _selectedBillRefs.isEmpty;
    if (isFirstBill) {
      _selectedParentFolder = (billData['parentFolder'] ?? 'Uncategorized').toString();

      // Swap: Client (Primary Ledger) becomes the Creditor (creditorName)
      _clientNameController.text = creditorName;

      // Swap: Secondary Party becomes the Debtor (clientNameRaw)
      _partyController.text = clientNameRaw;
      _partyNameController.text = clientNameRaw;
      _partyGstinController.text = clientGstinRaw;
      _partyAddressController.text = clientAddressRaw;
      _partyCityController.text = clientCityRaw;
      _partyPinController.text = clientPinRaw;
      _partyStateController.text = clientStateRaw;
      _partyCPSController.text = clientCPSRaw;
      try {
        final ledgerQuery = await _accountCollection('ledgers')
            .where('name', isEqualTo: creditorName)
            .limit(1)
            .get();

        if (ledgerQuery.docs.isNotEmpty) {
          final ledgerData = ledgerQuery.docs.first.data();

          // Put Creditor details into the Client controllers
          _clientNameController.text = (ledgerData['name'] ?? creditorName).toString();
          _clientGstinController.text = (ledgerData['salesTaxNo'] ?? '').toString();
          _clientAddressController.text = (ledgerData['address'] ?? '').toString();

          final city = (ledgerData['city'] ?? '').toString();
          final pin = (ledgerData['pin'] ?? '').toString();
          final state = (ledgerData['state'] ?? '').toString();

          _clientCityController.text = city;
          _clientPinController.text = pin;
          _clientStateController.text = state;

          _clientCPSController.text = _formatCityPinState(
            city: city,
            pin: pin,
            state: state,
          );
        } else {
          _clientGstinController.clear();
          _clientAddressController.clear();
          _clientCityController.clear();
          _clientPinController.clear();
          _clientStateController.clear();
          _clientCPSController.clear();
          debugPrint('No ledger found for creditor: $creditorName');
        }
      } catch (e) {
        debugPrint('Error fetching ledger details: $e');
      }

      _selectedFormat = billData['billFormat'] ?? 1;
    } else if (creditorName.isNotEmpty &&
        _clientNameController.text.trim().isNotEmpty &&
        creditorName.toLowerCase() != _clientNameController.text.trim().toLowerCase() &&
        mounted) {
      CustomSnackBar.show(
        context,
        message: 'Bill #$billNo belongs to "$creditorName" (different from "${_clientNameController.text.trim()}"). Products were added.',
        type: SnackBarType.info,
      );
    }

    if (billNo.isNotEmpty) {
      _selectedBillRefs.add(billNo);
      _billRefController.text = _selectedBillRefs.join(', ');
    }

    // Remove trailing blank row before appending new bill's products
    final toDispose = <Product>[];
    while (products.isNotEmpty &&
        products.last.descriptionController.text.trim().isEmpty &&
        products.last.qtyController.text.trim().isEmpty &&
        products.last.rateController.text.trim().isEmpty &&
        products.last.sourceBillNo == null) {
      toDispose.add(products.removeLast());
    }

    final list = billData['products'];
    if (list is List) {
      for (final productData in list) {
        final p = Product();
        p.sourceBillNo = billNo;
        p.descriptionController.text = (productData['description'] ?? '').toString();
        p.hsnController.text = (productData['hsn'] ?? '').toString();
        p.qtyController.text = (productData['qty'] ?? '0').toString();
        p.boxController.text = (productData['box'] ?? '').toString();
        p.rateController.text = (productData['rate'] ?? '0').toString();
        p.discountIntController.text = (productData['discountInt'] ?? '0').toString();
        p.amountController.text = (productData['amount'] ?? '0').toString();
        products.add(p);
        _setupProductListeners(p);
      }
    }

    if (products.isEmpty || products.last.descriptionController.text.isNotEmpty) {
      final p = Product();
      products.add(p);
      _setupProductListeners(p);
    }

    _calculateTotal();
    if (mounted) setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final p in toDispose) {
        p.dispose();
      }
    });
  }

  void _removeBillRef(String billNo) {
    _selectedBillRefs.remove(billNo);
    _billRefController.text = _selectedBillRefs.join(', ');

    final removedProducts = products.where((p) => p.sourceBillNo == billNo).toList();
    products.removeWhere((p) => p.sourceBillNo == billNo);

    if (products.isEmpty) {
      final p = Product();
      products.add(p);
      _setupProductListeners(p);
    }

    _calculateTotal();
    if (mounted) setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final p in removedProducts) {
        p.dispose();
      }
    });
  }

  String _formatCityPinState({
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

  void _setupProductListeners(Product product) {
    product.rateController.addListener(() => _calculateAmount(product));
    product.discountIntController.addListener(() => _calculateAmount(product));
    product.qtyController.addListener(() => _calculateAmount(product));

    product.amountController.addListener(() {
      final isLastRow = products.indexOf(product) == products.length - 1;
      if (isLastRow && product.descriptionController.text.isNotEmpty) {
        _addNewProductRow();
      }
    });
  }

  void _addNewProductRow() {
    setState(() {
      final newProduct = Product();
      products.add(newProduct);
      _setupProductListeners(newProduct);
    });
  }

  void _calculateAmount(Product product) {
    final rate = double.tryParse(product.rateController.text) ?? 0;
    final discountedPercent = double.tryParse(product.discountIntController.text) ?? 0;
    final qty = double.tryParse(product.qtyController.text) ?? 0;
    final amount = (rate * qty);
    final discountedPAmount = amount - ((amount * discountedPercent) / 100);

    product.amountController.text = discountedPAmount.toStringAsFixed(2);
    _calculateTotal();
  }

  void _calculateTotal() {
    double totalAmount = 0;
    for (final p in products) {
      if (p.isSelected) {
        totalAmount += double.tryParse(p.amountController.text) ?? 0;
      }
    }

    _totalController.text = totalAmount.toStringAsFixed(2);
    _calculateGrandTotal();
  }

  void _autoCalculateGstRate() {
    if (_isLoadingNoteData) return;
    final accountGstin = _accountGstin.trim();
    final clientGstin = _clientGstinController.text.trim();
    final partyGstin = _partyGstinController.text.trim();
    final targetGstin = partyGstin.isNotEmpty ? partyGstin : clientGstin;

    if (accountGstin.length >= 2 && targetGstin.length >= 2) {
      final accountStateCode = accountGstin.substring(0, 2);
      final targetStateCode = targetGstin.substring(0, 2);

      final currentSgst = double.tryParse(_sgstController.text) ?? 0;
      final currentCgst = double.tryParse(_cgstController.text) ?? 0;
      final currentIgst = double.tryParse(_igstController.text) ?? 0;
      
      final totalGst = currentSgst + currentCgst + currentIgst;

      if (totalGst > 0) {
        if (accountStateCode == targetStateCode) {
          // Intra-state
          if (currentIgst > 0 || currentSgst != currentCgst) {
            _sgstController.text = (totalGst / 2).toStringAsFixed(totalGst % 2 == 0 ? 0 : 2);
            _cgstController.text = (totalGst / 2).toStringAsFixed(totalGst % 2 == 0 ? 0 : 2);
            _igstController.text = '0';
          }
        } else {
          // Inter-state
          if (currentSgst > 0 || currentCgst > 0) {
            _sgstController.text = '0';
            _cgstController.text = '0';
            _igstController.text = totalGst.toStringAsFixed(totalGst % 1 == 0 ? 0 : 2);
          }
        }
      }
    }
  }

  void _calculateGrandTotal() {
    final total = double.tryParse(_totalController.text) ?? 0;
    final discount = double.tryParse(_discountAllController.text) ?? 0;

    final discountedAllAmount = (discount / 100) * total;
    _discountedAmountController.text = discountedAllAmount.toStringAsFixed(2);

    final sgst = double.tryParse(_sgstController.text) ?? 0;
    final cgst = double.tryParse(_cgstController.text) ?? 0;
    final igst = double.tryParse(_igstController.text) ?? 0;
    final discountedTotal = total - discountedAllAmount;
    _taxableAmountController.text = discountedTotal.toStringAsFixed(2);

    final sgstAmount = (sgst / 100) * discountedTotal;
    final cgstAmount = (cgst / 100) * discountedTotal;
    final igstAmount = (igst / 100) * discountedTotal;
    final grandTotal = discountedTotal + sgstAmount + cgstAmount + igstAmount;

    final rounded = grandTotal.roundToDouble();
    final roundOff = rounded - grandTotal;
    _sgstAmountController.text = sgstAmount.toStringAsFixed(2);
    _cgstAmountController.text = cgstAmount.toStringAsFixed(2);
    _igstAmountController.text = igstAmount.toStringAsFixed(2);
    _grandTotalController.text = rounded.toStringAsFixed(2);
    _roundoffController.text = _formatRoundoff(roundOff);
  }

  String _formatRoundoff(double value) {
    if (value.abs() < 0.01) return '0.00';
    return value.toStringAsFixed(2);
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _getNextNoteNumber() async {
    try {
      final snapshot = await _accountCollection('debit_notes')
          .orderBy('dbNoteNo', descending: true)
          .limit(1)
          .get();

      int nextNumber = 1;
      if (snapshot.docs.isNotEmpty) {
        final lastNote = snapshot.docs.first.data();
        final lastNo = int.tryParse((lastNote['dbNoteNo'] ?? '0').toString()) ?? 0;
        nextNumber = lastNo + 1;
      }

      if (mounted) {
        setState(() {
          _dbNoteNoController.text = nextNumber.toString().padLeft(3, '0');
        });
      }
    } catch (e) {
      debugPrint('Error getting next note number: $e');
    }
  }

  void _loadNoteData(Map<String, dynamic> data) {
    _isLoadingNoteData = true;
    try {
      _dbNoteNoController.text = (data['dbNoteNo'] ?? '').toString();
      _dateController.text = (data['date'] ?? '').toString();
      _selectedBillRefs.clear();
      final rawBillRefs = data['billRefs'];
      if (rawBillRefs is List) {
        _selectedBillRefs.addAll(
          rawBillRefs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
        );
      } else {
        final rawRef = (data['billRef'] ?? '').toString();
        _selectedBillRefs.addAll(
          rawRef.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
        );
      }
      _billRefController.text = _selectedBillRefs.isNotEmpty
          ? _selectedBillRefs.join(', ')
          : (data['billRef'] ?? '').toString();
      _reasonController.text = (data['reason'] ?? '').toString();
      _partyController.text = (data['party'] ?? '').toString();

      _clientNameController.text = (data['clientName'] ?? '').toString();
      _clientGstinController.text = (data['clientGstin'] ?? '').toString();
      _clientAddressController.text = (data['clientAddress'] ?? '').toString();
      _clientCPSController.text = (data['clientCPS'] ?? '').toString();
      final rawParentFolder = (data['parentFolder'] ?? '').toString().trim();
      _selectedParentFolder = (rawParentFolder.isEmpty || rawParentFolder == 'null')
          ? 'Uncategorized'
          : rawParentFolder;

      _partyNameController.text = (data['partyName'] ?? '').toString();
      _partyGstinController.text = (data['partyGstin'] ?? '').toString();
      _partyAddressController.text = (data['partyAddress'] ?? '').toString();
      _partyCPSController.text = (data['partyCPS'] ?? '').toString();

      _discountAllController.text = (data['discount'] ?? '0').toString();
      _discountedAmountController.text = (data['discountAmount'] ?? '0').toString();
      _taxableAmountController.text = (data['taxableAmount'] ?? '0').toString();
      _sgstAmountController.text = (data['sgstAmount'] ?? '0').toString();
      _cgstAmountController.text = (data['cgstAmount'] ?? '0').toString();
      _igstAmountController.text = (data['igstAmount'] ?? '0').toString();
      _sgstController.text = (data['sgst'] ?? '2.5').toString();
      _cgstController.text = (data['cgst'] ?? '2.5').toString();
      _igstController.text = (data['igst'] ?? '0').toString();

      _totalController.text = (data['total'] ?? '0').toString();
      final roundoffValue = double.tryParse((data['roundOff'] ?? '0').toString()) ?? 0;
      _roundoffController.text = roundoffValue.toStringAsFixed(2);
      _grandTotalController.text = (data['grandTotal'] ?? '0').toString();

      final oldProducts = products;
      products = [];

      final list = data['products'];
      if (list is List) {
        for (final productData in list) {
          if (productData is! Map) continue;
          if (productData['isSelected'] == false) continue;
          final desc = (productData['description'] ?? '').toString();
          final qtyStr = (productData['qty'] ?? '').toString();
          if (desc.trim().isEmpty && qtyStr.trim().isEmpty) continue;
          final p = Product();
          p.isSelected = true;
          final savedSourceBillNo = productData['sourceBillNo']?.toString().trim();
          if (savedSourceBillNo != null && savedSourceBillNo.isNotEmpty) {
            p.sourceBillNo = savedSourceBillNo;
          } else if (_selectedBillRefs.length == 1) {
            p.sourceBillNo = _selectedBillRefs.first;
          }
          p.descriptionController.text = desc;
          p.hsnController.text = (productData['hsn'] ?? '').toString();
          p.qtyController.text = qtyStr.isNotEmpty ? qtyStr : '0';
          p.boxController.text = (productData['box'] ?? '').toString();
          p.rateController.text = (productData['rate'] ?? '0').toString();
          p.discountIntController.text = (productData['discountInt'] ?? '0').toString();
          final rawAmount = (productData['amount'] ?? '').toString().trim();
          if (rawAmount.isNotEmpty) {
            p.amountController.text = rawAmount;
          } else {
            final qty = double.tryParse(p.qtyController.text) ?? 0;
            final rate = double.tryParse(p.rateController.text) ?? 0;
            final disc = double.tryParse(p.discountIntController.text) ?? 0;
            final computed = (rate * qty) - ((rate * qty * disc) / 100);
            p.amountController.text = computed.toStringAsFixed(2);
          }
          products.add(p);
          _setupProductListeners(p);
        }
      }

      if (products.isEmpty || products.last.descriptionController.text.isNotEmpty) {
        final p = Product();
        products.add(p);
        _setupProductListeners(p);
      }

      _calculateTotal();
      if (mounted) setState(() {});

      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final p in oldProducts) {
          p.dispose();
        }
      });
    } finally {
      _isLoadingNoteData = false;
    }
  }

  Future<bool> _isDuplicateNoteNumber(String dbNoteNo) async {
    try {
      final snapshot = await _accountCollection('debit_notes')
          .where('dbNoteNo', isEqualTo: dbNoteNo)
          .get();

      if (isEditMode && widget.noteId != null) {
        final filteredDocs =
            snapshot.docs.where((doc) => doc.id != widget.noteId).toList();
        return filteredDocs.isNotEmpty;
      }

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking duplicate: $e');
      return false;
    }
  }

  Future<void> _generateDebitNote() async {
    final formState = _formKey.currentState;

    if (formState == null || !formState.validate()) {
      CustomSnackBar.show(
        context,
        message: 'Please fill required fields',
        type: SnackBarType.error,
      );
      return;
    }

    final isDuplicate = await _isDuplicateNoteNumber(_dbNoteNoController.text);
    if (isDuplicate) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Debit Note number ${_dbNoteNoController.text} already exists!',
          type: SnackBarType.error,
        );
      }
      return;
    }

    final nonEmptyProducts = products
        .where(
          (p) =>
              p.isSelected &&
              (p.descriptionController.text.trim().isNotEmpty ||
              p.qtyController.text.trim().isNotEmpty),
        )
        .toList();

    final productList = nonEmptyProducts.map((p) => p.toMap()).toList();
    setState(() => _isGeneratingPdf = true);

    try {
     await DebitCreditNotePdfService.generateAndSaveNote(
        noteType: NoteType.debitNote,
        dbNoteNo: _dbNoteNoController.text,
        date: _dateController.text,
        billRef: _billRefController.text,
        billRefs: List<String>.from(_selectedBillRefs),
        reason: _reasonController.text,
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAddressController.text,
        clientCPS: _clientCPSController.text,
        party: _partyController.text,
        partyName: _partyNameController.text,
        partyGstin: _partyGstinController.text,
        partyAddress: _partyAddressController.text,
          parentFolder: _selectedParentFolder,
        partyCPS: _partyCPSController.text,
        products: productList,
        discount: _discountAllController.text,
        discountAmount: _discountedAmountController.text,
        total: _totalController.text,
        taxableAmount: _taxableAmountController.text,
        sgst: _sgstController.text,
        sgstAmount: _sgstAmountController.text,
        cgst: _cgstController.text,
        cgstAmount: _cgstAmountController.text,
        igst: _igstController.text,
        igstAmount: _igstAmountController.text,
        roundOff: _roundoffController.text,
        grandTotal: _grandTotalController.text,
        context: context,
        existingNoteId: widget.noteId,
        accountId: _accountId,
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
         
        }
        
      );

      if (!mounted) return;

      setState(() => _isGeneratingPdf = false);

      if (!isEditMode) {
        _clearForm();
      }

      final isMobile = MediaQuery.of(context).size.width <= 600;

        if(isEditMode && mounted && isMobile){
          Navigator.of(context).pop(); // Close the form after editing
        }
    } catch (e) {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
        CustomSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  void _clearForm() {
    _dbNoteNoController.clear();
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
    _selectedBillRefs.clear();
    _billRefController.clear();
    _reasonController.clear();
    _partyController.clear();
    _clientNameController.clear();
    _partyNameController.clear();
    _totalController.text = '0';
    _discountAllController.text = '0';

    final oldProducts = products;
    products = [Product()];
    _setupProductListeners(products[0]);

    _getNextNoteNumber();
    if (mounted) setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final p in oldProducts) {
        p.dispose();
      }
    });
  }

  @override
  void dispose() {
    _dbNoteNoController.dispose();
    _dateController.dispose();
    _billRefController.dispose();
    _reasonController.dispose();
    _partyController.dispose();
    _clientNameController.dispose();
    _clientGstinController.dispose();
    _clientAddressController.dispose();
    _clientCityController.dispose();
    _clientPinController.dispose();
    _clientStateController.dispose();
    _clientCPSController.dispose();
     _partyNameController.dispose();
    _partyGstinController.dispose();
    _partyAddressController.dispose();
    _partyCityController.dispose();
    _partyPinController.dispose();
    _partyStateController.dispose();
    _partyCPSController.dispose();
    _totalController.dispose();
    _discountAllController.dispose();
    _discountedAmountController.dispose();
    _taxableAmountController.dispose();
    _sgstController.dispose();
    _cgstController.dispose();
    _igstController.dispose();
    _sgstAmountController.dispose();
    _cgstAmountController.dispose();
    _igstAmountController.dispose();
    _roundoffController.dispose();
    _grandTotalController.dispose();

    _productsScrollController.dispose();
    for (final p in products) {
      p.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     
      body:Stack(
        children: [
      
       Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child:Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child:
                SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Debit Note No.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              TextFormField(
                controller: _dbNoteNoController,
                readOnly: true,
                 style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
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
              ),],),),),
              const SizedBox(width: 8,),
              Expanded(child:
               SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Date',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              GestureDetector(
                onTap: _selectDate,
                child: TextFormField(
                  controller: _dateController,
                  readOnly: true,
                   style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                          suffixIcon: IconButton(onPressed: _selectDate, icon:  Icon(Iconsax.calendar_2,color: Theme.of(context).iconTheme.color,)),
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
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Select date' : null,
                ),
              ),],),),),],),
              const SizedBox(height: 12),
 SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Reference Bill No.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              TextFormField(
                controller: _billRefController,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                onFieldSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    _loadBillReferencesFromText(value);
                  }
                },
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  hintText: '22, 25',
                  hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    borderSide: BorderSide(color: Theme.of(context).secondaryHeaderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    borderSide: BorderSide(color: Theme.of(context).secondaryHeaderColor),
                  ),
                  filled: true,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.playlist_add),
                        tooltip: 'Select multiple bills',
                        onPressed: _openMultiBillPicker,
                      ),
                      IconButton(
                        icon: const Icon(Icons.search),
                        tooltip: 'Load bill(s)',
                        onPressed: () {
                          final raw = _billRefController.text.trim();
                          if (raw.isNotEmpty) {
                            _loadBillReferencesFromText(raw);
                          } else {
                            _openMultiBillPicker();
                          }
                        },
                      ),
                    ],
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.secondary,
                      width: 0.5,
                    ),
                  ),
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) && _selectedBillRefs.isEmpty
                        ? 'Enter bill reference'
                        : null,
              ),
              if (_selectedBillRefs.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _selectedBillRefs
                        .map(
                          (billNo) => InputChip(
                            label: Text('Bill #$billNo'),
                            onDeleted: () => _removeBillRef(billNo),
                            visualDensity: VisualDensity.compact,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],],),),
              const SizedBox(height: 12),
 SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Ledger Name',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              TextFormField(
                controller: _clientNameController,
            style:  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 15),

                readOnly: false,
                   decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Ledger Name',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),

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
              ),],),),
              const SizedBox(height: 12),
 SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Party',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              TextFormField(
                controller: _partyController,
            style:  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 15),

                readOnly: true,
                   decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Party - Bill',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),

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
              ),],),),
              const SizedBox(height: 12),

 SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Reason',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
              TextFormField(
                controller: _reasonController,
                   style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

                maxLines: 4,
                  decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            hintText: 'Reason',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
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
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Enter reason' : null,
              ),],),),
              const SizedBox(height: 24),

              Text('Products',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),

              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 380, // Approximate height for the product card
                    child: ShaderMask(
                      shaderCallback: (Rect bounds) {
                        return const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.black,
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black,
                          ],
                          stops: [0.0, 0.1, 0.9, 1.0],
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.dstOut,
                      child: Scrollbar(
                        controller: _productsScrollController,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _productsScrollController,
                          scrollDirection: Axis.horizontal,
                          itemCount: products.length,
                          itemBuilder: (context, index) =>
                            Container(
                              width: 360, // Fixed width for each card
                              margin: const EdgeInsets.only(right: 20),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: _buildProductRow(products[index], index),
                            ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -10,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          )
                        ],
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          _productsScrollController.animateTo(
                            _productsScrollController.offset - 380,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    right: -10,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          )
                        ],
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () {
                          _productsScrollController.animateTo(
                            _productsScrollController.offset + 380,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _buildTotalsSection(),
              const SizedBox(height: 24),

            ],
          ),
        ),
        
      ),
        if (_isGeneratingPdf)
          
            Container(
              color: Colors.black.withValues(alpha: 0.80),
              child: const Center(child: JumpingDotsLoader()),
            ),
        ]),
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
                          onTap: _isGeneratingPdf ? null :_generateDebitNote,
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
                              if (_isGeneratingPdf)
                                SizedBox(
                                  width: 100,
                                  height: 20,
                                  child: JumpingDots(
                                    color: Theme.of(context).colorScheme.onSurface,
                                    numberOfDots: 3,
                                    innerPadding: 0.7,
                                  ),
                                )
                              else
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
      
    );
  }

  Widget _buildProductRow(Product product, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Product ${index + 1}', style: Theme.of(context).textTheme.titleSmall),
                  Checkbox(
                    value: product.isSelected,
                    onChanged: (bool? value) {
                      setState(() {
                        product.isSelected = value ?? false;
                        _calculateTotal();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Details',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
          TextFormField(
            controller: product.descriptionController,
            style: Theme.of(context).textTheme.bodySmall,
               decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Product description',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                          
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
                                                                                  fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),

                          ), 
          ),],),),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child:  SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'HSN',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                TextFormField(
                  controller: product.hsnController,
                  style: Theme.of(context).textTheme.bodySmall,
                     decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'HSN0134',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                          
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
                                                       fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),

                          ), 
                ),],),),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: 
                SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Qty.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),TextFormField(
                  controller: product.qtyController,
                  style: Theme.of(context).textTheme.bodySmall,
                  keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: '10',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                          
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
                                                                                   fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),

                          ), 
                ),],),),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: 
                SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Rate',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),TextFormField(
                  controller: product.rateController,
                  style: Theme.of(context).textTheme.bodySmall,
                  keyboardType: 
                  
                  TextInputType.number,
                     decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Rate',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                          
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
                                                                                                             fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),


                          ), 
                ),],),),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Amount',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
          TextFormField(
            controller: product.amountController,
            style: Theme.of(context).textTheme.bodySmall,
            readOnly: true,
              decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Amount',
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                          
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
                                                                                  fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),

                           ), 
          ),],),),
        ],
      ),
    );
  }

  Widget _buildTotalsSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
          Expanded(child:
        _buildTotalRow('Total', _totalController),),
        const SizedBox(width: 8),
        Expanded(child:
        _buildTotalRow('Discount %', _discountAllController),
        ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child:
        _buildTotalRow('Taxable Amount', _taxableAmountController, readOnly: true),),
        const SizedBox(width: 8),

        Expanded(child:
        _buildTotalRow('SGST %', _sgstController),),
          ],),
           Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child:
        _buildTotalRow('SGST Amount', _sgstAmountController, readOnly: true),),
        const SizedBox(width: 8),
        Expanded(child:
        _buildTotalRow('CGST %', _cgstController),),
          ],),
         Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: 
        _buildTotalRow('CGST Amount', _cgstAmountController, readOnly: true),),
        const SizedBox(width: 8),
        Expanded(child:
        _buildTotalRow('IGST %', _igstController),),
          ],),
         Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child:
        _buildTotalRow('IGST Amount', _igstAmountController, readOnly: true),),
        const SizedBox(width: 8),
        Expanded(child:
        _buildTotalRow('Round Off', _roundoffController,readOnly: true, highlight: true)), 
           
          ],),
      ],
    );
  }

  Widget _buildTotalRow(String label, TextEditingController controller,
      {bool readOnly = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child:SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '$label',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
           TextFormField(
              controller: controller,
                   style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

              readOnly: readOnly,
              keyboardType: TextInputType.number,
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
            ),],),
          
        
      ),
    );
  }
}
