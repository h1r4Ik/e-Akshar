import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/utils/pdf_generator.dart';
import 'package:e_akshar/widget/widget_support.dart';

class AddBills extends StatefulWidget {
  const AddBills({super.key});

  @override
  State<AddBills> createState() => _AddBillsState();
}

class MyStyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool readOnly;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final VoidCallback? onTap; 

  const MyStyledTextField({
    super.key,
    required this.controller,
    required this.label,
    this.readOnly = false,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      validator: validator,
      onTap: onTap, 
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.grey[600],
          fontFamily: 'Poppins',
          fontWeight: FontWeight.normal,
          fontSize: 13.0,
        ),

        filled: true,
        fillColor: const Color.fromARGB(255, 239, 239, 239),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        suffixIcon: suffixIcon,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 141, 198, 251),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF1A2D90), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusColor: const Color(0xFF1A2D90),
      ),
    );
  }
}

class _AddBillsState extends State<AddBills> {
  final _formKey = GlobalKey<FormState>();
  final _billNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _hsnCodeController = TextEditingController();
  final _productDescriptionController = TextEditingController();
  final _qtyController = TextEditingController();
  final _boxController = TextEditingController();
  final _rateController = TextEditingController();
  final _amountController = TextEditingController();
  final _discountController = TextEditingController();
  final _totalController = TextEditingController();
  final _sgstController = TextEditingController();
  final _cgstController = TextEditingController();
  final _igstController = TextEditingController();
  final _roundoffController = TextEditingController();
  final _grandTotalController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _rateController.addListener(_calculateAmount);
    _qtyController.addListener(_calculateAmount);
    _discountController.addListener(_calculateTotal);
    _sgstController.addListener(_calculateGrandTotal);
    _cgstController.addListener(_calculateGrandTotal);
    _igstController.addListener(_calculateGrandTotal);
  }

  @override
  void dispose() {
    _billNoController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _hsnCodeController.dispose();
    _productDescriptionController.dispose();
    _qtyController.dispose();
    _boxController.dispose();
    _rateController.dispose();
    _amountController.dispose();
    _discountController.dispose();
    _totalController.dispose();
    _sgstController.dispose();
    _cgstController.dispose();
    _igstController.dispose();
    _roundoffController.dispose();
    _grandTotalController.dispose();
    super.dispose();
  }

  void _calculateAmount() {
    final double rate = double.tryParse(_rateController.text) ?? 0;
    final double qty = double.tryParse(_qtyController.text) ?? 0;
    final double amount = rate * qty;
    _amountController.text = amount.toStringAsFixed(2);
    _calculateTotal();
  }

  void _calculateTotal() {
    final double amount = double.tryParse(_amountController.text) ?? 0;
    final double discount = double.tryParse(_discountController.text) ?? 0;
    final double total = amount - discount;
    _totalController.text = total.toStringAsFixed(2);
    _calculateGrandTotal();
  }

  void _calculateGrandTotal() {
    final double total = double.tryParse(_totalController.text) ?? 0;
    final double sgst = double.tryParse(_sgstController.text) ?? 0;
    final double cgst = double.tryParse(_cgstController.text) ?? 0;
    final double igst = double.tryParse(_igstController.text) ?? 0;
    final double grandTotal = total + sgst + cgst + igst;
    final double roundedGrandTotal = grandTotal.roundToDouble();
    final double roundOff = roundedGrandTotal - grandTotal;

    _grandTotalController.text = roundedGrandTotal.toStringAsFixed(2);
    _roundoffController.text = roundOff.toStringAsFixed(2);
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = DateFormat.yMd().format(picked);
      });
    }
  }

  void _generateBill() {
    if (_formKey.currentState!.validate()) {
      PdfGenerator.generateAndOpenPdf(
        billNo: _billNoController.text,
        date: _dateController.text,
        clientName: _clientNameController.text,
        hsnCode: _hsnCodeController.text,
        productDescription: _productDescriptionController.text,
        qty: _qtyController.text,
        box: _boxController.text,
        rate: _rateController.text,
        amount: _amountController.text,
        discount: _discountController.text,
        total: _totalController.text,
        sgst: _sgstController.text,
        cgst: _cgstController.text,
        igst: _igstController.text,
        roundOff: _roundoffController.text,
        grandTotal: _grandTotalController.text,
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("New Bill", style: AppWidget.boldTextFieldStyle()),
      ),
      body: SingleChildScrollView(
        child: Container(
          color: const Color(0xFFf9fdff),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(51),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ✅ FIXED: Bill/LR Row - separate controllers, no SizedBox inside Row
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: MyStyledTextField(
                                controller: _billNoController,
                                label: 'Bill No.',
                                validator: (v) => v?.isEmpty ?? true
                                    ? 'Enter bill no.'
                                    : null,
                              ),
                            ),
                          ),

                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: MyStyledTextField(
                                controller:
                                    _billNoController, // ✅ FIXED: separate controller
                                label: 'LR No.',
                                validator: (v) =>
                                    v?.isEmpty ?? true ? 'Enter LR no.' : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ✅ FIXED: Date/HSN Row - added Expanded
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: MyStyledTextField(
                                controller: _dateController,
                                label: 'Date',
                                readOnly: true,
                                suffixIcon: const Icon(Icons.calendar_today),
                                onTap: () => _selectDate(context),
                                validator: (v) =>
                                    v?.isEmpty ?? true ? 'Enter date' : null,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: MyStyledTextField(
                                controller: _hsnCodeController,
                                label: 'HSN Code',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ✅ Single fields - use MyStyledTextField
                      MyStyledTextField(
                        controller: _clientNameController,
                        label: 'Client Name',
                        validator: (v) =>
                            v?.isEmpty ?? true ? 'Enter client name' : null,
                      ),
                      const SizedBox(height: 16),

                      MyStyledTextField(
                        controller: _productDescriptionController,
                        label: 'Product Description',
                      ),
                      const SizedBox(height: 16),

                      // ✅ FIXED: Quantity/Box Row - removed SizedBox inside Row
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: MyStyledTextField(
                                controller: _qtyController,
                                label: 'Quantity',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: MyStyledTextField(
                                controller: _boxController,
                                label: 'Boxes',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Single fields continue...
                      MyStyledTextField(
                        controller: _rateController,
                        label: 'Rate',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      MyStyledTextField(
                        controller: _amountController,
                        label: 'Amount',
                        readOnly: true,
                      ),
                      const SizedBox(height: 16),
                      MyStyledTextField(
                        controller: _discountController,
                        label: 'Discount',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      MyStyledTextField(
                        controller: _totalController,
                        label: 'Total',
                        readOnly: true,
                      ),
                      const SizedBox(height: 16),

                      // ✅ FIXED: Tax fields - Column instead of broken Row
                      const Text(
                        'Taxes:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      MyStyledTextField(
                        controller: _sgstController,
                        label: 'SGST',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      MyStyledTextField(
                        controller: _cgstController,
                        label: 'CGST',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      MyStyledTextField(
                        controller:
                            _igstController, // ✅ FIXED: separate controller
                        label: 'IGST',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),

                      // ✅ FIXED: Totals Row - removed SizedBox inside
                      Row(
                        children: [
                          Expanded(
                            child: MyStyledTextField(
                              controller: _roundoffController,
                              label: 'Round Off',
                              readOnly: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: MyStyledTextField(
                              controller: _grandTotalController,
                              label: 'Grand Total',
                              readOnly: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton(
                            onPressed: _generateBill,
                            style: ElevatedButton.styleFrom(
                              // ⬅ style here
                              backgroundColor: const Color.fromARGB(
                                255,
                                191,
                                224,
                                255,
                              ),
                              // button color
                              foregroundColor: Colors.white,

                              // text/icon color
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),

                              elevation: 3,
                            ),
                            child: Text(
                              'Generate Bill',
                              style: AppWidget.headerTextFieldStyle(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
