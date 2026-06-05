import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/utils/pdf_generator.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:iconsax/iconsax.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';

import 'dart:ui';
class Product {
  final String id = DateTime.now().microsecondsSinceEpoch.toString() +
      (math.Random().nextInt(10000)).toString();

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
    };
  }
}

class AddCreditNote extends StatefulWidget {
  final String? noteId;
  final Map<String, dynamic>? noteData;

  const AddCreditNote({
    super.key,
    this.noteId,
    this.noteData,
  });

  @override
  State<AddCreditNote> createState() => _AddCreditNoteState();
}

class _AddCreditNoteState extends State<AddCreditNote> {
  final _formKey = GlobalKey<FormState>();
  final _noteNoController = TextEditingController();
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

  bool _isGeneratingPdf = false;
  List<Product> products = [];
  String _selectedParentFolder = 'Uncategorized';
  int _selectedFormat = 1;

  bool get isEditMode => widget.noteId != null;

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isEditMode && widget.noteData != null) {
        _loadNoteData(widget.noteData!);
      } else {
        _getNextNoteNumber();
      }
    });
  }

  Future<void> _loadBillReference(String billNo) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('billNo', isEqualTo: billNo)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final billData = snapshot.docs.first.data();
        _populateFromBill(billData);
      }
    } catch (e) {
      debugPrint('Error loading bill reference: $e');
    }
  }

  void _populateFromBill(Map<String, dynamic> billData) {
    for (final p in products) {
      p.dispose();
    }
    products = [];

    _partyController.text = (billData['party'] ?? '').toString();
    _clientNameController.text = (billData['clientName'] ?? '').toString();
    _clientGstinController.text = (billData['clientGstin'] ?? '').toString();
    _clientAddressController.text = (billData['clientAddress'] ?? '').toString();
    _clientCityController.text = (billData['clientCity'] ?? '').toString();
    _clientPinController.text = (billData['clientPin'] ?? '').toString();
    _clientStateController.text = (billData['clientState'] ?? '').toString();
    _selectedFormat = billData['billFormat'] ?? 1;

    _clientCPSController.text = _formatCityPinState(
      city: (billData['clientCity'] ?? '').toString(),
      pin: (billData['clientPin'] ?? '').toString(),
      state: (billData['clientState'] ?? '').toString(),
    );

    final list = billData['products'];
    if (list is List) {
      for (final productData in list) {
        final p = Product();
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateTotal();
      if (mounted) setState(() {});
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
      totalAmount += double.tryParse(p.amountController.text) ?? 0;
    }

    _totalController.text = totalAmount.toStringAsFixed(2);
    _calculateGrandTotal();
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
      final snapshot = await FirebaseFirestore.instance
          .collection('credit_notes')
          .orderBy('noteNo', descending: true)
          .limit(1)
          .get();

      int nextNumber = 1;
      if (snapshot.docs.isNotEmpty) {
        final lastNote = snapshot.docs.first.data();
        final lastNo = int.tryParse((lastNote['noteNo'] ?? '0').toString()) ?? 0;
        nextNumber = lastNo + 1;
      }

      if (mounted) {
        setState(() {
          _noteNoController.text = nextNumber.toString().padLeft(3, '0');
        });
      }
    } catch (e) {
      debugPrint('Error getting next note number: $e');
    }
  }

  void _loadNoteData(Map<String, dynamic> data) {
    _noteNoController.text = (data['noteNo'] ?? '').toString();
    _dateController.text = (data['date'] ?? '').toString();
    _billRefController.text = (data['billRef'] ?? '').toString();
    _reasonController.text = (data['reason'] ?? '').toString();
    _partyController.text = (data['party'] ?? '').toString();
    
    for (final p in products) {
      p.dispose();
    }
    products = [];

    final list = data['products'];
    if (list is List) {
      for (final productData in list) {
        final p = Product();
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
  }

  Future<bool> _isDuplicateNoteNumber(String noteNo) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('credit_notes')
          .where('noteNo', isEqualTo: noteNo)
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

  Future<void> _generateCreditNote() async {
    final formState = _formKey.currentState;

    if (formState == null || !formState.validate()) {
      CustomSnackBar.show(
        context,
        message: 'Please fill required fields',
        type: SnackBarType.error,
      );
      return;
    }

    final isDuplicate = await _isDuplicateNoteNumber(_noteNoController.text);
    if (isDuplicate) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Credit Note number ${_noteNoController.text} already exists!',
          type: SnackBarType.error,
        );
      }
      return;
    }

    final nonEmptyProducts = products
        .where(
          (p) =>
              p.descriptionController.text.trim().isNotEmpty ||
              p.qtyController.text.trim().isNotEmpty,
        )
        .toList();

    final productList = nonEmptyProducts.map((p) => p.toMap()).toList();
    setState(() => _isGeneratingPdf = true);

    try {
      await DebitCreditNotePdfService.generateAndSaveNote(
        noteType: NoteType.creditNote,
        noteNo: _noteNoController.text,
        date: _dateController.text,
        billRef: _billRefController.text,
        reason: '',
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAddressController.text,
        clientCPS: _clientCPSController.text,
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
      );

      if (!mounted) return;

      final creditNoteData = {
        'noteNo': _noteNoController.text,
        'date': _dateController.text,
        'billRef': _billRefController.text,
        'reason': _reasonController.text,
        'party': _partyController.text,
        'clientName': _clientNameController.text,
        'clientGstin': _clientGstinController.text,
        'clientAddress': _clientAddressController.text,
        'clientCity': _clientCityController.text,
        'clientPin': _clientPinController.text,
        'clientState': _clientStateController.text,
        'products': productList,
        'discount': _discountAllController.text,
        'discountAmount': _discountedAmountController.text,
        'taxableAmount': _taxableAmountController.text,
        'total': _totalController.text,
        'sgstAmount': _sgstAmountController.text,
        'cgstAmount': _cgstAmountController.text,
        'igstAmount': _igstAmountController.text,
        'sgst': _sgstController.text,
        'cgst': _cgstController.text,
        'igst': _igstController.text,
        'roundOff': _roundoffController.text,
        'grandTotal': _grandTotalController.text,
        'createdAt': Timestamp.now(),
      };

      if (isEditMode && widget.noteId != null) {
        await FirebaseFirestore.instance
            .collection('credit_notes')
            .doc(widget.noteId)
            .update(creditNoteData);
      } else {
        await FirebaseFirestore.instance
            .collection('credit_notes')
            .add(creditNoteData);
      }

      if (mounted) {
        setState(() => _isGeneratingPdf = false);
        CustomSnackBar.show(
          context,
          message: isEditMode
              ? 'Credit Note updated successfully!'
              : 'Credit Note created successfully!',
          type: SnackBarType.success,
        );
      }

      if (!isEditMode) {
        _clearForm();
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
    _noteNoController.clear();
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
    _billRefController.clear();
    _reasonController.clear();
    _partyController.clear();
    _clientNameController.clear();
    _totalController.text = '0';
    _discountAllController.text = '0';

    for (final p in products) {
      p.dispose();
    }
    products = [];
    products = [Product()];
    _setupProductListeners(products[0]);

    _getNextNoteNumber();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _noteNoController.dispose();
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

    for (final p in products) {
      p.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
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
                                      'Credit Note No.',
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
                controller: _noteNoController,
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
                          suffixIcon: IconButton(onPressed: _selectDate, icon:  Icon(Iconsax.calendar,color: Theme.of(context).iconTheme.color,)),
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
                   decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: '22' ,
                            hintStyle: TextStyle(color: Theme.of(context).secondaryHeaderColor),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,))
                            ,enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)),borderSide:  BorderSide(color: Theme.of(context).secondaryHeaderColor,)),
                            filled: true,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.search),
                              onPressed: () {
                                final billNo = _billRefController.text.trim();
                                if (billNo.isNotEmpty) {
                                  _loadBillReference(billNo);
                                }
                              },
                            ),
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
                    (v?.trim().isEmpty ?? true) ? 'Enter bill reference' : null,
              ),],),),
              const SizedBox(height: 12),
 SizedBox(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Party/Ledger Name',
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
                readOnly: true,
                   decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            hintText: 'Party Name',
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

              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: products.length,
                itemBuilder: (context, index) =>
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,borderRadius: BorderRadius.circular(10),),
                  
                child:
                    _buildProductRow(products[index], index),),
              ),
              const SizedBox(height: 24),

              _buildTotalsSection(),
              const SizedBox(height: 24),

            ],
          ),
        ),
      ),
       bottomNavigationBar: SafeArea(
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
                          onTap: _isGeneratingPdf ? null :_generateCreditNote,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 100,vertical: 10),
                            decoration:  BoxDecoration(
                              color: Theme.of(context).colorScheme.secondary.withAlpha(60),

                              border: Border.all(width: 1, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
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
            ),
      
    );
  }

  Widget _buildProductRow(Product product, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
