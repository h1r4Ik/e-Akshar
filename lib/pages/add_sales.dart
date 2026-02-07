import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/utils/pdf_generator.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/widget/snakebar.dart';

class Product {
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController hsnController = TextEditingController();
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController boxController = TextEditingController();
  final TextEditingController rateController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  void dispose() {
    descriptionController.dispose();
    hsnController.dispose();
    qtyController.dispose();
    boxController.dispose();
    rateController.dispose();
    amountController.dispose();
  }

  Map<String, String> toMap() {
    return {
      'description': descriptionController.text,
      'hsn': hsnController.text,
      'qty': qtyController.text,
      'box': boxController.text,
      'rate': rateController.text,
      'amount': amountController.text,
    };
  }
}

class AddBills extends StatefulWidget {
  final String? billId;
  final Map<String, dynamic>? billData;
  final bool showAppBar;

  const AddBills({
    super.key,
    this.billId,
    this.billData,
    this.showAppBar = false,
  });

  @override
  State<AddBills> createState() => _AddBillsState();
}

class _AddBillsState extends State<AddBills> {
  final _formKey = GlobalKey<FormState>();

  final _billNoController = TextEditingController();
  final _lrNoController = TextEditingController();
  final _dateController = TextEditingController();

  final _clientNameController = TextEditingController();
  final _clientGstinController = TextEditingController();
  final _clientAdressController = TextEditingController();

  final _discountController = TextEditingController(text: '0');
  final _totalController = TextEditingController(text: '0');
  final _sgstController = TextEditingController(text: '0');
  final _cgstController = TextEditingController(text: '0');
  final _igstController = TextEditingController(text: '0');
  final _roundoffController = TextEditingController(text: '0');
  final _grandTotalController = TextEditingController(text: '0');

  String _selectedParentFolder = 'Uncategorized';
  String _selectedVoucherType = 'Sales';

  final List<String> voucherTypes = [
    'Sales',
    'Purchase',
    'Credit Note',
    'Debit Note',
    'Journal',
    'Contra',
  ];

  bool get isEditMode => widget.billId != null;
  bool _isLoadingClients = true;
  TextEditingController? _autocompleteController;

  List<Map<String, dynamic>> _ledgers = [];
  List<Product> products = [];

  @override
  void initState() {
    super.initState();

    // Default date
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

    // Start with few rows like tally
    products = [Product()];
    _setupProductListeners(products[0]);

    _discountController.addListener(_calculateTotal);
    _sgstController.addListener(_calculateGrandTotal);
    _cgstController.addListener(_calculateGrandTotal);
    _igstController.addListener(_calculateGrandTotal);

    _loadLedgers();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isEditMode && widget.billData != null) {
        _loadBillData(widget.billData!);
      } else {
        _getNextBillNumber();
      }
    });
  }

  Future<void> _loadLedgers() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('ledgers').get();

      setState(() {
        _ledgers = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'name': data['name']?.toString() ?? 'Unknown',
            'gstin': data['salesTaxNo']?.toString() ?? '',
            'address': data['address']?.toString() ?? '',
            'parentFolder': data['parentFolder']?.toString() ?? 'Uncategorized',
          };
        }).toList();
        _isLoadingClients = false;
        print('ledgers loaded successfully!');
      });
    } catch (e) {
      setState(() => _isLoadingClients = false);
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Ledgers couldn' 'nt be loaded!',
        type: SnackBarType.error,
      );
    }
  }

  void _setupProductListeners(Product product) {
    product.rateController.addListener(() => _calculateAmount(product));
    product.qtyController.addListener(() => _calculateAmount(product));

    // ✅ Add listener to Amount field to detect Enter key
    product.amountController.addListener(() {
      // Check if this is the last product row
      final isLastRow = products.indexOf(product) == products.length - 1;

      // If user is on the last row and has entered data, add new row
      if (isLastRow && product.descriptionController.text.isNotEmpty) {
        _addNewProductRow();
      }
    });
  }

// ✅ Add new product row dynamically
  void _addNewProductRow() {
    setState(() {
      final newProduct = Product();
      products.add(newProduct);
      _setupProductListeners(newProduct);
    });
  }

// ✅ Remove empty rows (optional - for clean bill generation)
  void _removeEmptyRows() {
    setState(() {
      products.removeWhere((p) =>
          p.descriptionController.text.trim().isEmpty &&
          p.qtyController.text.trim().isEmpty &&
          p.rateController.text.trim().isEmpty);

      // Always keep at least 1 row
      if (products.isEmpty) {
        products.add(Product());
        _setupProductListeners(products[0]);
      }
    });
  }

  void _calculateAmount(Product product) {
    final rate = double.tryParse(product.rateController.text) ?? 0;
    final qty = double.tryParse(product.qtyController.text) ?? 0;
    final amount = rate * qty;
    product.amountController.text = amount.toStringAsFixed(2);
    _calculateTotal();
  }

  void _calculateTotal() {
    double totalAmount = 0;
    for (final p in products) {
      totalAmount += double.tryParse(p.amountController.text) ?? 0;
    }
    final discount = double.tryParse(_discountController.text) ?? 0;
    final total = totalAmount - (discount / 100) * totalAmount;
    _totalController.text = total.toStringAsFixed(2);
    _calculateGrandTotal();
  }

  void _calculateGrandTotal() {
    final total = double.tryParse(_totalController.text) ?? 0;
    final sgst = double.tryParse(_sgstController.text) ?? 0;
    final cgst = double.tryParse(_cgstController.text) ?? 0;
    final igst = double.tryParse(_igstController.text) ?? 0;

    final grandTotal = total +
        (sgst / 100) * total +
        (cgst / 100) * total +
        (igst / 100) * total;

    final rounded = grandTotal.roundToDouble();
    final roundOff = rounded - grandTotal;

    _grandTotalController.text = rounded.toStringAsFixed(2);
    _roundoffController.text = roundOff.toStringAsFixed(2);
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

  void _loadBillData(Map<String, dynamic> data) {
    _billNoController.text = (data['billNo'] ?? '').toString();
    _lrNoController.text = (data['lrNo'] ?? '').toString();
    _dateController.text = (data['date'] ?? '').toString();

    _clientNameController.text = (data['clientName'] ??
            data['partyName'] ??
            data['ledgerName'] ??
            data['name'] ??
            '')
        .toString();

    _clientGstinController.text = (data['clientGstin'] ?? '').toString();
    _clientAdressController.text = (data['clientAddress'] ?? '').toString();

    _selectedVoucherType = (data['voucherType'] ?? 'Sales').toString();
    _selectedParentFolder =
        (data['parentFolder'] ?? 'Uncategorized').toString();

    _discountController.text = (data['discount'] ?? '0').toString();
    _sgstController.text = (data['sgst'] ?? '0').toString();
    _cgstController.text = (data['cgst'] ?? '0').toString();
    _igstController.text = (data['igst'] ?? '0').toString();

    _totalController.text = (data['total'] ?? '0').toString();
    _roundoffController.text = (data['roundOff'] ?? '0').toString();
    _grandTotalController.text = (data['grandTotal'] ?? '0').toString();

    // Products
    // Products
    for (final p in products) {
      p.dispose();
    }
    products = [];

    final list = data['products'];
    if (list is List) {
      for (final productData in list) {
        final p = Product();
        p.descriptionController.text =
            (productData['description'] ?? '').toString();
        p.hsnController.text = (productData['hsn'] ?? '').toString();
        p.qtyController.text = (productData['qty'] ?? '0').toString();
        p.boxController.text = (productData['box'] ?? '').toString();
        p.rateController.text = (productData['rate'] ?? '0').toString();
        p.amountController.text = (productData['amount'] ?? '0').toString();
        products.add(p);
        _setupProductListeners(p);
      }
    }

// ✅ Ensure at least 1 empty row at the end
    if (products.isEmpty ||
        products.last.descriptionController.text.isNotEmpty) {
      final p = Product();
      products.add(p);
      _setupProductListeners(p);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final p in products) {
        _calculateAmount(p);
      }

      if (mounted) setState(() {});
    });
  }

  // ✅ CHECK FOR DUPLICATE BILL NUMBER
  Future<bool> _isDuplicateBillNumber(String billNo) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('billNo', isEqualTo: billNo)
          .get();

      // If in edit mode, exclude the current bill from duplicate check
      if (isEditMode && widget.billId != null) {
        final filteredDocs =
            snapshot.docs.where((doc) => doc.id != widget.billId).toList();
        return filteredDocs.isNotEmpty;
      }

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking duplicate bill: $e');
      return false;
    }
  }

  Future<void> _generateBill() async {
    final formState = _formKey.currentState;
    debugPrint('🚀 generateBill() STARTED');

    debugPrint('Form state: $formState');

    if (formState == null || !formState.validate()) {
      debugPrint('❌ Validation failed');
      CustomSnackBar.show(
        context,
        message: 'Please fill required fields',
        type: SnackBarType.error,
      );

      return;
    }
    debugPrint('✅ Validation passed');

    // ✅ CHECK FOR DUPLICATE BILL NUMBER
    final isDuplicate = await _isDuplicateBillNumber(_billNoController.text);
    if (isDuplicate) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message:
              'Bill number ${_billNoController.text} already exists! Please use a different number.',
          type: SnackBarType.error,
        );
      }
      return;
    }

    final nonEmptyProducts = products
        .where(
          (p) =>
              p.descriptionController.text.trim().isNotEmpty ||
              p.qtyController.text.trim().isNotEmpty ||
              p.rateController.text.trim().isNotEmpty,
        )
        .toList();

    final productList = nonEmptyProducts.map((p) => p.toMap()).toList();

    try {
      await PdfGenerator.generateAndOpenPdf(
        billNo: _billNoController.text,
        lrNo: _lrNoController.text,
        date: _dateController.text,
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAdressController.text,
        voucherType: _selectedVoucherType,
        parentFolder: _selectedParentFolder.isEmpty
            ? 'Uncategorized'
            : _selectedParentFolder,
        products: productList,
        discount: _discountController.text,
        total: _totalController.text,
        sgst: _sgstController.text,
        cgst: _cgstController.text,
        igst: _igstController.text,
        roundOff: _roundoffController.text,
        grandTotal: _grandTotalController.text,
        existingBillId: widget.billId,
      );

      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: isEditMode
            ? 'Voucher updated successfully!'
            : 'Voucher created successfully!',
        type: SnackBarType.success,
      );

      // ✅ CLEAR FORM AFTER SUCCESSFUL GENERATION
      if (!isEditMode) {
        _clearForm();
      }
    } catch (e) {
      if (mounted) {
        debugPrint('Bill error: $e'); // For logs
        CustomSnackBar.show(
          context,
          message: 'Error $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Widget _partyAutocomplete() {
    if (_isLoadingClients) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Autocomplete<Map<String, dynamic>>(
      optionsBuilder: (TextEditingValue v) {
        if (v.text.isEmpty) return const Iterable.empty();
        final q = v.text.toLowerCase();
        return _ledgers.where(
          (l) => (l['name'] ?? '').toString().toLowerCase().contains(q),
        );
      },
      displayStringForOption: (o) => (o['name'] ?? '').toString(),
      fieldViewBuilder:
          (context, textEditingController, focusNode, onFieldSubmitted) {
        // ✅ Store reference to the autocomplete controller
        _autocompleteController = textEditingController;

        // ✅ In edit mode, pre-fill the autocomplete field
        if (isEditMode && _clientNameController.text.isNotEmpty) {
          textEditingController.text = _clientNameController.text;
        }

        // ✅ Sync changes back to main controller
        textEditingController.addListener(() {
          _clientNameController.text = textEditingController.text;
        });

        return TextFormField(
          controller:
              textEditingController, // ✅ Always use the autocomplete controller
          focusNode: focusNode,
          readOnly: false, // ✅ MUST be false to allow typing
          style: const TextStyle(fontSize: 15),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            // hintText: 'Type to search...', // ✅ Added hint
          ),
          validator: (v) =>
              (v?.trim().isEmpty ?? true) ? 'Enter Party A/c Name' : null,
        );
      },
      onSelected: (selection) {
        setState(() {
          _clientNameController.text = (selection['name'] ?? '').toString();
          _clientGstinController.text = (selection['gstin'] ?? '').toString();
          _clientAdressController.text =
              (selection['address'] ?? '').toString();

          final pf = selection['parentFolder'];
          _selectedParentFolder = (pf != null &&
                  pf.toString().trim().isNotEmpty &&
                  pf.toString() != 'null')
              ? pf.toString()
              : 'Uncategorized';
        });
      },
    );
  }

  @override
  void dispose() {
    _billNoController.dispose();
    _lrNoController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _clientGstinController.dispose();
    _clientAdressController.dispose();
    _discountController.dispose();
    _totalController.dispose();
    _sgstController.dispose();
    _cgstController.dispose();
    _igstController.dispose();
    _roundoffController.dispose();
    _grandTotalController.dispose();

    for (final p in products) {
      p.dispose();
    }
    super.dispose();
  }

  static Widget _headerCell(String text) {
    return Container(
      height: 30,
      margin: const EdgeInsets.all(4),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
          border: Border(
        bottom: BorderSide(width: 1, color: Colors.black),
      )),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  static TableRow _taxRow(
      String label, String rightSmall, TextEditingController controller) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 15)),
              Text(rightSmall, style: const TextStyle(fontSize: 15)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(4),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 15),
            readOnly: false,
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }

  // ✅ CLEAR FORM AFTER SUCCESSFUL GENERATION
  void _clearForm() {
    _billNoController.clear();
    _lrNoController.clear();
    _clientNameController.clear();
    _clientGstinController.clear();
    _clientAdressController.clear();
    _discountController.text = '0';
    _totalController.text = '0';
    _sgstController.text = '0';
    _cgstController.text = '0';
    _igstController.text = '0';
    _roundoffController.text = '0';
    _grandTotalController.text = '0';
    _selectedParentFolder = 'Uncategorized';
    _selectedVoucherType = 'Sales';
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

    // Clear all product rows
    for (final p in products) {
      p.dispose();
    }
    products = [Product()];
    _setupProductListeners(products[0]);

    // Get next bill number for the next entry
    _getNextBillNumber();

    if (_autocompleteController != null) {
      _autocompleteController!.clear();
    }
  }

// ✅ AUTO-INCREMENT BILL NUMBER
  Future<void> _getNextBillNumber() async {
    try {
      // Get the highest bill number for this voucher type
      final snapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('voucherType', isEqualTo: _selectedVoucherType)
          .orderBy('billNo', descending: true)
          .limit(1)
          .get();

      int nextNumber = 1; // Start from 1 if no bills exist

      if (snapshot.docs.isNotEmpty) {
        final lastBillNo =
            snapshot.docs.first.data()['billNo']?.toString() ?? '0';
        // Extract number from formats like "INV001", "001", or "1"
        final match = RegExp(r'\d+').firstMatch(lastBillNo);
        if (match != null) {
          final lastNumber = int.tryParse(match.group(0)!) ?? 0;
          nextNumber = lastNumber + 1;
        }
      }

      setState(() {
        // Format: INV001, INV002, etc. (or just numbers if you prefer)
        _billNoController.text = nextNumber.toString().padLeft(3, '0');
        // Alternative formats:
        // billNoController.text = 'INV${nextNumber.toString().padLeft(3, '0')}';
        // billNoController.text = nextNumber.toString(); // Plain number
      });

      print('✅ Next bill number: ${_billNoController.text}');
    } catch (e) {
      print('❌ Error getting next bill number: $e');
      // Fallback to timestamp-based number
      setState(() {
        _billNoController.text =
            DateTime.now().millisecondsSinceEpoch.toString().substring(7);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Enter behaves like Tab (Tally-like)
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
            final currentFocus = FocusManager.instance.primaryFocus;

            // ✅ Check if we're on the last product's amount field
            if (currentFocus?.context?.widget is TextField) {
              final textField = currentFocus?.context?.widget as TextField;
              final isAmountField = products
                  .any((p) => p.amountController == textField.controller);
              final isLastProduct = products.isNotEmpty &&
                  textField.controller == products.last.amountController;

              if (isAmountField && isLastProduct) {
                // ✅ Add new row when pressing Enter on last product's amount
                _addNewProductRow();
                // Give focus to new row's description field after a short delay
                Future.delayed(const Duration(milliseconds: 100), () {
                  FocusManager.instance.primaryFocus?.nextFocus();
                });
                return null;
              }
            }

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
            backgroundColor: Colors.white,
            appBar: widget.showAppBar // ✅ Conditional AppBar
                ? AppBar(
                    title: Text(
                      isEditMode ? "Edit Bill" : "Bill Creation",
                      style: AppWidget.boldTextFieldStyle(),
                    ),
                    backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                    foregroundColor: Colors.white,
                  )
                : null,
            body: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Column(
                    children: [
                      // Top section with client info and bill details
                      // Top section with client info and bill details
                      Container(
                        padding: const EdgeInsets.only(top: 6, bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ✅ LEFT: Client details (Ms, Address, GSTIN)
                            Expanded(
                              flex: 2,
                              child: Container(
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(width: 1, color: Colors.black),
                                ),
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Ms. with Autocomplete
                                    Row(
                                      children: [
                                        const Text(
                                          "Ms.",
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child:
                                              _partyAutocomplete(), // ✅ Auto-complete
                                        ),
                                      ],
                                    ),
                                    Container(height: 0.5, color: Colors.black),
                                    const SizedBox(height: 10),

                                    // Address (auto-filled)
                                    Row(
                                      children: [
                                        const SizedBox(width: 40),
                                        Expanded(
                                          child: TextField(
                                            controller: _clientAdressController,
                                            style:
                                                const TextStyle(fontSize: 15),
                                            readOnly: true,
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(height: 0.5, color: Colors.black),
                                    const SizedBox(height: 10),

                                    // Buyer's GSTIN (auto-filled)
                                    Row(
                                      children: [
                                        const Text(
                                          "Buyer's GSTIN. ",
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: TextField(
                                            controller: _clientGstinController,
                                            style:
                                                const TextStyle(fontSize: 15),
                                            readOnly: true,
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(height: 0.5, color: Colors.black),
                                  ],
                                ),
                              ),
                            ),

                            // ✅ RIGHT: Bill No, Date, LR No
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 7),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          width: 1, color: Colors.black),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Bill No. ',
                                          style: TextStyle(fontSize: 15),
                                        ),
                                        Expanded(
                                          child: TextField(
                                            controller: _billNoController,
                                            style:
                                                const TextStyle(fontSize: 15),
                                            readOnly: false,
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 7),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          width: 1, color: Colors.black),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Date : ',
                                            style: TextStyle(fontSize: 15)),
                                        Expanded(
                                          child: TextField(
                                            controller: _dateController,
                                            style:
                                                const TextStyle(fontSize: 15),
                                            readOnly:
                                                false, // ✅ Allow manual typing
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                              hintText: 'dd/MM/yyyy',
                                            ),
                                          ),
                                        ),
                                        // ✅ Calendar icon button
                                        InkWell(
                                          onTap: _selectDate,
                                          child: const Padding(
                                            padding: EdgeInsets.only(left: 4),
                                            child: Icon(
                                              Icons.calendar_today,
                                              size: 16,
                                              color: Color.fromARGB(
                                                  255, 63, 63, 63),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 7),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          width: 1, color: Colors.black),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'L.R. No. ',
                                          style: TextStyle(fontSize: 15),
                                        ),
                                        Expanded(
                                          child: TextField(
                                            controller: _lrNoController,
                                            style:
                                                const TextStyle(fontSize: 15),
                                            readOnly: false,
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Products table
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left narrow column: No.
                          Container(
                            width: 40,
                            decoration: BoxDecoration(
                                border: Border.all(
                              width: 1,
                              color: Colors.black,
                            )),
                            child: Column(
                              children: [
                                _headerCell('No.'),
                                ...products.asMap().entries.map((entry) {
                                  int index =
                                      entry.key + 1; // 1-based numbering
                                  return Container(
                                    height:
                                        50, // Fixed row height for consistency
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$index',
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Products column
                          Expanded(
                            flex: 3,
                            child: Container(
                              decoration: BoxDecoration(
                                border:
                                    Border.all(width: 1, color: Colors.black),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _headerCell('Products'),
                                  ...products.map((product) {
                                    return Container(
                                      height: 50,
                                      padding: const EdgeInsets.all(4),
                                      alignment: Alignment.centerLeft,
                                      child: TextField(
                                        controller:
                                            product.descriptionController,
                                        style: const TextStyle(fontSize: 15),
                                        readOnly: false,
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                          // HSN
                          Container(
                            width: 55,
                            decoration: BoxDecoration(
                              border: Border.all(width: 1, color: Colors.black),
                            ),
                            child: Column(
                              children: [
                                _headerCell('HSN'),
                                ...products.map((product) {
                                  return Container(
                                    height: 50,
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: product.hsnController,
                                      style: const TextStyle(fontSize: 15),
                                      readOnly: false,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(4),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Qty
                          Container(
                            width: 50,
                            decoration: BoxDecoration(
                              border: Border.all(width: 1, color: Colors.black),
                            ),
                            child: Column(
                              children: [
                                _headerCell('Qty.'),
                                ...products.map((product) {
                                  return Container(
                                    height: 50,
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: product.qtyController,
                                      style: const TextStyle(fontSize: 15),
                                      readOnly: false,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(4),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Box
                          Container(
                            width: 60,
                            decoration: BoxDecoration(
                              border: Border.all(width: 1, color: Colors.black),
                            ),
                            child: Column(
                              children: [
                                _headerCell('Boxes'),
                                ...products.map((product) {
                                  return Container(
                                    height: 50,
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: product.boxController,
                                      style: const TextStyle(fontSize: 15),
                                      readOnly: false,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(4),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Rate
                          Container(
                            width: 70,
                            decoration: BoxDecoration(
                              border: Border.all(width: 1, color: Colors.black),
                            ),
                            child: Column(
                              children: [
                                _headerCell('Rate'),
                                ...products.map((product) {
                                  return Container(
                                    height: 50,
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: product.rateController,
                                      style: const TextStyle(fontSize: 15),
                                      readOnly: false,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(4),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          // Amount Rs Ps
                          Container(
                            width: 90,
                            decoration: BoxDecoration(
                              border: Border.all(width: 1, color: Colors.black),
                            ),
                            child: Column(
                              children: [
                                _headerCell('Amount\nRs.     Ps.'),
                                ...products.map((product) {
                                  return Container(
                                    height: 50,
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: product.amountController,
                                      style: const TextStyle(fontSize: 15),
                                      readOnly: false,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(4),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Bottom section with bank details and tax calculations
                      SizedBox(
                        height: 160,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Right: Discount / Taxes table
                            Expanded(
                              flex: 1,
                              child: Table(
                                border: TableBorder.all(
                                    width: 1, color: Colors.black),
                                columnWidths: const {
                                  0: FlexColumnWidth(2),
                                  1: FlexColumnWidth(1),
                                },
                                children: [
                                  _taxRow('Discount', '%', _discountController),
                                  _taxRow('TOTAL', '', _totalController),
                                  _taxRow('SGST', '2.5%', _sgstController),
                                  _taxRow('CGST', '2.5%', _cgstController),
                                  _taxRow('IGST', '5%', _igstController),
                                  _taxRow('ROUND OFF', '', _roundoffController),
                                  TableRow(
                                    decoration:
                                        const BoxDecoration(color: Colors.grey),
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Text(
                                          'G.Total',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: TextField(
                                          controller: _grandTotalController,
                                          style: const TextStyle(fontSize: 15),
                                          readOnly: false,
                                          decoration: const InputDecoration(
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 100,
                      ),
                      SizedBox(
                        height: 40,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ElevatedButton(
                              onPressed: _generateBill,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1A2D90),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              child: Text(isEditMode ? 'Update' : 'Generate'),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
