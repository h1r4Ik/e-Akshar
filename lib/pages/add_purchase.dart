import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';

class PurchaseVoucherScreen extends StatefulWidget {
  final String? purchaseId;
  final Map<String, dynamic>? purchaseData;

  const PurchaseVoucherScreen({
    super.key,
    this.purchaseId,
    this.purchaseData,
  });

  @override
  State<PurchaseVoucherScreen> createState() => _PurchaseVoucherScreenState();
}

class _PurchaseVoucherScreenState extends State<PurchaseVoucherScreen> {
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

  bool _isGeneratingPdf = false;
  bool _isUploadingScreenshot = false;

  String _selectedpaymentMode = 'Cash';
  String _selectedParentFolder = 'Uncategorized';
  String _selectedLedgerId = '';
  String _selectedBillId = '';
  Timestamp updatedAt = Timestamp.now();

  late TextEditingController _updatedAtController;

  List<Map<String, dynamic>> _ledgers = [];
  List<Map<String, dynamic>> _pendingBills = [];
  bool _isLoadingClients = true;
  bool _isLoadingBills = false;
  TextEditingController? _autocompleteController;
  String billAmount = '0';
  double _ledgerOutstandingBalance = 0;
  File? _paymentScreenshotFile;
  String? _paymentScreenshotUrl;

  bool get isEditMode => widget.purchaseId != null;

  @override
  void initState() {
    super.initState();

    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

    _updatedAtController = TextEditingController(text: _formatUpdatedAt());

    _loadLedgers().then((_) async {
      if (isEditMode && widget.purchaseData != null) {
        _loadpaymentData(widget.purchaseData!);

        //  After ledgers are loaded, re-select ledger to compute outstanding
        final ledgerId = widget.purchaseData!['ledgerId']?.toString() ?? '';
        if (ledgerId.isNotEmpty) {
          final match =
              _ledgers.where((l) => l['id']?.toString() == ledgerId).toList();
          if (match.isNotEmpty) {
            await _onLedgerSelected(
                match.first); //  this loads outstanding + bills
          }
        } else {
          // Fallback: match by clientName
          final name = widget.purchaseData!['clientName']?.toString() ?? '';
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
      final dt = updatedAt.toDate();
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (e) {
      return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    }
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
          await FirebaseFirestore.instance.collection('ledgers').get();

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
            'openingBalance': (data['openingBalance'] ?? 0).toDouble(),
          };
        }).toList();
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
      final snapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('voucherType', isEqualTo: 'Payment')
          .orderBy('paymentNo', descending: true)
          .limit(1)
          .get();

      int nextNumber = 1; // Start from 1 if no bills exist

      if (snapshot.docs.isNotEmpty) {
        final lastVoucherNo = snapshot.docs.first.data()['paymentNo']?.toString() ??
            snapshot.docs.first.data()['paymentNo']?.toString() ??
            '0';
        // Extract number from formats like "INV001", "001", or "1"
        final match = RegExp(r'\d+').firstMatch(lastVoucherNo);
        if (match != null) {
          final lastNumber = int.tryParse(match.group(0)!) ?? 0;
          nextNumber = lastNumber + 1;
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
  Future<bool> _isDuplicateVoucherNumber(String paymentNo) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('paymentNo', isEqualTo: paymentNo)
          .get();

      // If in edit mode, exclude the current payment from duplicate check
      if (isEditMode && widget.purchaseId != null) {
        final filteredDocs =
            snapshot.docs.where((doc) => doc.id != widget.purchaseId).toList();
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

      final billsSnapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      final paymentsSnapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('clientName', isEqualTo: ledgerName)
          .get();

      // Calculate outstanding per bill
      final billsData = <Map<String, dynamic>>[];
      double totalOutstanding =
          (ledger['openingBalance'] as num?)?.toDouble() ?? 0;

      for (var billDoc in billsSnapshot.docs) {
        final bill = billDoc.data();
        final billAmount =
            double.tryParse(bill['grandTotal']?.toString() ?? '0') ?? 0;

        // Check if this bill has any payments
        double paidAmount = 0;
        for (var paymentDoc in paymentsSnapshot.docs) {
          final payment = paymentDoc.data();
          if (payment['billId']?.toString() == billDoc.id) {
            paidAmount += ((payment['amount'] as num?)?.toDouble() ?? 0);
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
            'outstanding': outstanding,
          });
          totalOutstanding += outstanding;
        }
      }

      setState(() {
        _pendingBills = billsData;
        _ledgerOutstandingBalance = totalOutstanding;
        _isLoadingBills = false;
      });
    } catch (e) {
      debugPrint(' Error loading bills: $e');
      setState(() => _isLoadingBills = false);
    }
  }

  void _loadpaymentData(Map<String, dynamic> data) {
    _voucherNoController.text = data['paymentNo'] ?? data['paymentNo'] ?? '';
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
    _selectedpaymentMode = data['paymentMode'] ?? 'Cash';
    updatedAt = data['updatedAt'] ?? Timestamp.now();
    // Keep the editable controller in sync when loading existing data
    _updatedAtController.text = _formatUpdatedAt();
    _selectedParentFolder = data['parentFolder'] ?? 'Uncategorized';
    _selectedBillId = data['billId'] ?? '';
    _paymentScreenshotUrl = data['paymentScreenshotUrl']?.toString();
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

  Future<void> _pickPaymentScreenshot() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );

    if (result == null || result.files.single.path == null) return;

    setState(() {
      _paymentScreenshotFile = File(result.files.single.path!);
      _paymentScreenshotUrl = null;
    });
  }

  void _clearPaymentScreenshot() {
    setState(() {
      _paymentScreenshotFile = null;
      _paymentScreenshotUrl = null;
    });
  }

  Future<void> _savePayment() async {
    if (!_formKey.currentState!.validate()) return;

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
      String billRefNo = 'General Payment (No Bill)';

      if (_selectedBillId.isNotEmpty) {
        final matchingBill =
            _pendingBills.where((b) => b['id'] == _selectedBillId).toList();
        if (matchingBill.isNotEmpty) {
          billRefNo = matchingBill.first['billNo']?.toString() ?? 'N/A';
          billAmount = matchingBill.first['billAmount']?.toString() ?? '0';
        }
      }

      final paymentData = {
        'paymentNo': _voucherNoController.text,
        'date': _dateController.text,
        'ledgerId': _selectedLedgerId,
        'clientName': _clientNameController.text,
        'clientGstin': _clientGstinController.text,
        'clientAddress': _clientAddressController.text,
        'clientCity': _clientCityController.text,
        'clientPin': _clientPinController.text,
        'clientState': _clientStateController.text,
        'clientCPS': _clientCPSController.text,
        'billId': _selectedBillId.isEmpty ? null : _selectedBillId,
        'billRefNo': billRefNo,
        'amount': amount,
        'paymentMode': _selectedpaymentMode,
        'remarks': _remarksController.text,
        'voucherType': 'Payment',
        'parentFolder': _selectedParentFolder,
        'updatedAt': updatedAt,
      };

      if (_paymentScreenshotFile != null) {
        setState(() => _isUploadingScreenshot = true);
        final ext = p.extension(_paymentScreenshotFile!.path).toLowerCase();
        final safeExt = ext.isNotEmpty ? ext : '.png';
        final filename =
            'payment_${_voucherNoController.text}_${DateTime.now().millisecondsSinceEpoch}$safeExt';
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('payments/$filename');
        final uploadTask = await storageRef.putFile(_paymentScreenshotFile!);
        final screenshotUrl = await uploadTask.ref.getDownloadURL();
        paymentData['paymentScreenshotUrl'] = screenshotUrl;
        paymentData['paymentScreenshotName'] = filename;
        setState(() => _isUploadingScreenshot = false);
      } else if (_paymentScreenshotUrl != null && _paymentScreenshotUrl!.isNotEmpty) {
        paymentData['paymentScreenshotUrl'] = _paymentScreenshotUrl;
      }

      String paymentDocId;
      if (isEditMode) {
        await FirebaseFirestore.instance
            .collection('payments')
            .doc(widget.purchaseId)
            .update(paymentData);
        paymentDocId = widget.purchaseId!;
      } else {
        paymentData['createdAt'] = DateTime.now();
        final docRef = await FirebaseFirestore.instance
            .collection('payments')
            .add(paymentData);
        paymentDocId = docRef.id;
      }

      if (mounted) {
        setState(() => _isGeneratingPdf = false);
        CustomSnackBar.show(
          context,
          message: isEditMode
              ? 'Payment voucher updated successfully'
              : 'Payment voucher saved successfully',
          type: SnackBarType.success,
        );

        //  CLEAR FORM AFTER SUCCESSFUL SAVE
        if (!isEditMode) {
          _clearForm();
        }
      }
    } catch (e) {
      debugPrint(' Error: $e');
      if (mounted) setState(() => _isGeneratingPdf = false);
      if (mounted) setState(() => _isUploadingScreenshot = false);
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
    _selectedpaymentMode = 'Cash';
    _selectedLedgerId = '';
    _ledgerOutstandingBalance = 0;
    _pendingBills.clear();
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
    _paymentScreenshotFile = null;
    _paymentScreenshotUrl = null;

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
            backgroundColor: const Color(0xFFf9fdff),
            // appBar: AppBar(
            //   title: Text(
            //     isEditMode ? 'Edit Payment' : 'Payment payment',
            //     style: AppWidget.boldTextFieldStyle(),
            //   ),
            //   backgroundColor: Colors.white,
            //   elevation: 0,
            // ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  child: Container(
                    margin: const EdgeInsets.only(
                        top: 50, left: 20, right: 20, bottom: 16),
                    padding: const EdgeInsets.all(16),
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
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Voucher Number & Date
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _voucherNoController,
                                  label: 'Payment No.',
                                  validator: (v) => v?.isEmpty ?? true
                                      ? 'Enter voucher no.'
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: _dateController,
                                  label: 'Date',
                                  readOnly: false,
                                  suffixIcon: const Icon(Icons.calendar_today),
                                  onTap: _selectDate,
                                  validator: (v) =>
                                      v?.isEmpty ?? true ? 'Select date' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Editable Payment generated at (date + time)
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _updatedAtController,
                                  decoration: InputDecoration(
                                    labelText: 'Payment Generation time',
                                    filled: true,
                                    fillColor: const Color(0xFFEFEFEF),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF8DC6FB),
                                        width: 1.0,
                                      ),
                                    ),
                                    suffixIcon: IconButton(
                                      icon: const Icon(Icons.calendar_today),
                                      onPressed: _selectUpdatedAt,
                                    ),
                                  ),
                                  onFieldSubmitted: (value) {
                                    try {
                                      final dt = DateFormat('dd/MM/yyyy HH:mm')
                                          .parseStrict(value);
                                      setState(() {
                                        updatedAt = Timestamp.fromDate(dt);
                                      });
                                    } catch (e) {
                                      // ignore parse errors; keep previous value
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          //  ledger AUTOCOMPLETE (Auto-fetch details)
                          _isLoadingClients
                              ? Center(
                                  child: JumpingDots(
                                  color: Colors.grey,
                                  numberOfDots: 4,
                                  innerPadding: 4,
                                ))
                              : Autocomplete<Map<String, dynamic>>(
                                  optionsBuilder:
                                      (TextEditingValue textEditingValue) {
                                    if (textEditingValue.text.isEmpty) {
                                      return const Iterable.empty();
                                    }
                                    final query =
                                        textEditingValue.text.toLowerCase();
                                    return _ledgers.where((ledger) {
                                      final name = ledger['name']
                                          .toString()
                                          .toLowerCase();
                                      return name.contains(query);
                                    });
                                  },
                                  displayStringForOption: (option) =>
                                      option['name'].toString(),
                                  fieldViewBuilder: (context,
                                      textEditingController,
                                      focusNode,
                                      onFieldSubmitted) {
                                    if (_autocompleteController == null) {
                                      _autocompleteController =
                                          textEditingController;
                                      if (!isEditMode) {
                                        _autocompleteController!
                                            .addListener(() {
                                          _clientNameController.text =
                                              _autocompleteController!.text;
                                        });
                                      }
                                    }
                                    return _buildTextField(
                                      controller: isEditMode
                                          ? _clientNameController
                                          : textEditingController,
                                      label: 'Name',
                                      focusNode: focusNode,
                                      validator: (v) => v?.isEmpty ?? true
                                          ? 'Select Ledger'
                                          : null,
                                    );
                                  },
                                  onSelected: (selection) {
                                    _onLedgerSelected(selection);
                                    _clientNameController.text =
                                        selection['name']?.toString() ?? '';
                                  },
                                ),
                          const SizedBox(height: 16),

                          //  AUTO-POPULATED FIELDS
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _clientGstinController,
                                  label: 'GSTIN',
                                  readOnly: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (MediaQuery.of(context).size.width > 600)
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEBF5FB),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color:
                                            const Color.fromARGB(255, 0, 0, 0),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Outstanding Balance',
                                          style: AppWidget.lightTextFieldStyle()
                                              .copyWith(
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          isEditMode
                                              ? '₹ ${_ledgerOutstandingBalance.toDouble()}'
                                              : '₹ ${_ledgerOutstandingBalance.toStringAsFixed(2)}',
                                          style: AppWidget.boldTextFieldStyle()
                                              .copyWith(
                                            color: Color(0xFF1E3A5F),
                                            fontSize: 17,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (MediaQuery.of(context).size.width < 600)
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEBF5FB),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color:
                                            const Color.fromARGB(255, 0, 0, 0),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Outstanding Balance',
                                          style: AppWidget.lightTextFieldStyle()
                                              .copyWith(
                                            fontSize: 10,
                                          ),
                                        ),
                                        Text(
                                          isEditMode
                                              ? '₹ ${_ledgerOutstandingBalance.toDouble()}'
                                              : '₹ ${_ledgerOutstandingBalance.toStringAsFixed(2)}',
                                          style: AppWidget.boldTextFieldStyle()
                                              .copyWith(
                                            color: Color(0xFF1E3A5F),
                                            fontSize: 17,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          //  PENDING BILLS DROPDOWN
                          //  FIXED: Pending bills dropdown with null safety
                          if (_isLoadingBills)
                            Center(
                                child: JumpingDots(
                              color: Colors.grey,
                              numberOfDots: 4,
                              innerPadding: 4,
                            ))
                          else if (_pendingBills.isNotEmpty) ...[
                            DropdownButtonFormField<String>(
                              initialValue: _pendingBills.any((b) =>
                                      (b['id']?.toString() ?? '') ==
                                      _selectedBillId)
                                  ? _selectedBillId
                                  : '',
                              borderRadius: BorderRadius.circular(25),
                              decoration: InputDecoration(
                                labelText: 'Against Bill (Optional)',
                                filled: true,
                                fillColor: const Color(0xFFEFEFEF),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF8DC6FB),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF1A2D90),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<String>(
                                  value: '',
                                  child: Text(
                                    'General Payment (No specific bill)'),
                                ),
                                ..._pendingBills.map((bill) {
                                  final billRefNo =
                                      bill['billNo']?.toString() ?? 'N/A';
                                  final date = bill['date']?.toString() ?? '';
                                  final outstanding =
                                      (bill['outstanding'] as num?)
                                              ?.toDouble() ??
                                          0;

                                  return DropdownMenuItem<String>(
                                    value: bill['id']?.toString() ?? '',
                                    child: Text(
                                      '$billRefNo - $date | Outstanding: ₹${outstanding.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedBillId = value ?? '';
                                  if (_selectedBillId.isNotEmpty) {
                                    final matchingBills = _pendingBills
                                        .where(
                                            (b) => b['id'] == _selectedBillId)
                                        .toList();
                                    if (matchingBills.isNotEmpty) {
                                      final bill = matchingBills.first;
                                      final outstanding =
                                          (bill['outstanding'] as num?)
                                                  ?.toDouble() ??
                                              0;
                                    }
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Amount
                          _buildTextField(
                            controller: _amountController,
                            label: 'Amount Paid',
                            prefixText: '₹ ',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v?.isEmpty ?? true) return 'Enter amount';
                              if (double.tryParse(v!) == null) {
                                return 'Invalid amount';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Payment Mode
                          DropdownButtonFormField<String>(
                            initialValue: _selectedpaymentMode,
                            borderRadius: BorderRadius.circular(20),
                            decoration: InputDecoration(
                              labelText: 'Payment Mode',
                              filled: true,
                              fillColor: const Color(0xFFEFEFEF),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF8DC6FB),
                                  width: 1.5,
                                ),
                              ),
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
                                              AppWidget.settingTextFieldStyle()
                                                  .copyWith(
                                            fontSize: 15,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedpaymentMode = value!);
                            },
                          ),
                          const SizedBox(height: 16),

                          // Payment screenshot upload (optional)
                          Text(
                            'Payment Screenshot (optional)',
                            style: AppWidget.settingTextFieldStyle().copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              ElevatedButton.icon(
                                onPressed: _isUploadingScreenshot
                                    ? null
                                    : _pickPaymentScreenshot,
                                icon: const Icon(Icons.image),
                                label: Text(
                                  _paymentScreenshotFile == null &&
                                          (_paymentScreenshotUrl == null ||
                                              _paymentScreenshotUrl!.isEmpty)
                                      ? 'Upload'
                                      : 'Replace',
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (_paymentScreenshotFile != null ||
                                  (_paymentScreenshotUrl != null &&
                                      _paymentScreenshotUrl!.isNotEmpty))
                                OutlinedButton.icon(
                                  onPressed: _isUploadingScreenshot
                                      ? null
                                      : _clearPaymentScreenshot,
                                  icon: const Icon(Icons.close),
                                  label: const Text('Remove'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_paymentScreenshotFile != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                _paymentScreenshotFile!,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            )
                          else if (_paymentScreenshotUrl != null &&
                              _paymentScreenshotUrl!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _paymentScreenshotUrl!,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                          const SizedBox(height: 16),

                          // Remarks
                          _buildTextField(
                            controller: _remarksController,
                            label: 'Remarks',
                            maxLines: 2,
                          ),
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
                Positioned(
                  right: 10,
                  child: SizedBox(
                    height: 40,
                    width: 150,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color.fromARGB(255, 152, 152, 152),
                            width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: GestureDetector(
                              onTap: _savePayment,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isGeneratingPdf || _isUploadingScreenshot)
                                    SizedBox(
                                      width: 100,
                                      height: 8,
                                      child: JumpingDots(
                                        color: const Color.fromARGB(
                                            255, 56, 56, 56),
                                        numberOfDots: 4,
                                        innerPadding: 0.7,
                                      ),
                                    )
                                  else
                                    Text('Generate',
                                        style: TextStyle(
                                          fontSize: 15,
                                          color: const Color.fromARGB(
                                              255, 39, 39, 39),
                                        )),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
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
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      maxLines: maxLines,
      focusNode: focusNode,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFEFEFEF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFF8DC6FB),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFF1A2D90),
            width: 1.5,
          ),
        ),
      ),
      validator: validator,
    );
  }
}
