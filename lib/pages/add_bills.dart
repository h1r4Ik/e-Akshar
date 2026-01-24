import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/utils/pdf_generator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';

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
  final _lrNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _clientGstinController = TextEditingController();
  final _clientAdressController = TextEditingController();
  final _discountController = TextEditingController();
  final _totalController = TextEditingController();
  final _sgstController = TextEditingController();
  final _cgstController = TextEditingController();
  final _igstController = TextEditingController();
  final _roundoffController = TextEditingController();
  final _grandTotalController = TextEditingController();

  List<Product> products = [Product()]; // Start with one product

  @override
  void initState() {
    super.initState();
    _setupProductListeners(products.first);
    _discountController.addListener(_calculateTotal);
    _sgstController.addListener(_calculateGrandTotal);
    _cgstController.addListener(_calculateGrandTotal);
    _igstController.addListener(_calculateGrandTotal);
    // Listen to clients collection for autocomplete suggestions
    FirebaseFirestore.instance.collection('clients').snapshots().listen(
      (snapshot) {
        try {
          final loaded = <Map<String, dynamic>>[];
          for (var d in snapshot.docs) {
            final data = d.data();
            // ensure map type
            loaded.add(Map<String, dynamic>.from(data as Map));
          }
          setState(() {
            _clients = loaded;
          });
          // debug: print loaded client names
          // ignore: avoid_print
          print('Loaded clients: ${_clients
                  .map((c) =>
                      (c['displayName'] ?? c['legalName'] ?? '').toString())
                  .join(', ')}');
        } catch (e, st) {
          // ignore errors from unexpected data shapes
          // ignore: avoid_print
          print('Error loading clients: $e\n$st');
        }
      },
    );
  }

  List<Map<String, dynamic>> _clients = [];
  TextEditingController? _autocompleteController;

  void _setupProductListeners(Product product) {
    product.rateController.addListener(() => _calculateAmount(product));
    product.qtyController.addListener(() => _calculateAmount(product));
  }

  @override
  void dispose() {
    // Clear our reference to the Autocomplete controller; listener will be GC'd.
    _autocompleteController = null;
    _billNoController.dispose();
    _dateController.dispose();
    _lrNoController.dispose();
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
    for (var product in products) {
      product.dispose();
    }
    super.dispose();
  }

  void _calculateAmount(Product product) {
    final double rate = double.tryParse(product.rateController.text) ?? 0;
    final double qty = double.tryParse(product.qtyController.text) ?? 0;
    final double amount = rate * qty;
    product.amountController.text = amount.toStringAsFixed(2);
    _calculateTotal();
  }

  void _calculateTotal() {
    double totalAmount = 0;
    for (var product in products) {
      totalAmount += double.tryParse(product.amountController.text) ?? 0;
    }
    final double discount = double.tryParse(_discountController.text) ?? 0;
    final double total = totalAmount - (discount / 100) * totalAmount;
    _totalController.text = total.toStringAsFixed(2);
    _calculateGrandTotal();
  }

  void _calculateGrandTotal() {
    final double total = double.tryParse(_totalController.text) ?? 0;
    final double sgst = double.tryParse(_sgstController.text) ?? 0;
    final double cgst = double.tryParse(_cgstController.text) ?? 0;
    final double igst = double.tryParse(_igstController.text) ?? 0;
    final double grandTotal = total +
        (sgst / 100) * total +
        (cgst / 100) * total +
        (igst / 100) * total;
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
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  void _generateBill() {
    if (_formKey.currentState!.validate()) {
      List<Map<String, String>> productList =
          products.map((p) => p.toMap()).toList();
      PdfGenerator.generateAndOpenPdf(
        billNo: _billNoController.text,
        lrNo: _lrNoController.text,
        date: _dateController.text,
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAdressController.text,
        products: productList,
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

  void _demoBill() {
    List<Map<String, String>> demoProducts = [
      {
        'description': 'Demo Product 1',
        'hsn': '1234',
        'qty': '2',
        'box': '1',
        'rate': '100',
        'amount': '200',
      },
      {
        'description': 'Demo Product 2',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 3',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 4',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 5',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 6',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 7',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 8',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 9',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 10',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 11',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 12',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 13',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 14',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 15',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 16',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
      {
        'description': 'Demo Product 17',
        'hsn': '5678',
        'qty': '1',
        'box': '1',
        'rate': '150',
        'amount': '150',
      },
    ];
    PdfGenerator.generateAndOpenPdf(
      billNo: '234',
      lrNo: '423',
      date: '2/2/2025',
      clientName: 'MSM',
      clientGstin: 'adhdh26354662',
      clientAddress: 'Ahd',
      products: demoProducts,
      discount: '10',
      total: '320',
      sgst: '18',
      cgst: '18',
      igst: '0',
      roundOff: '0.00',
      grandTotal: '374.40',
    );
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
                                controller: _lrNoController,
                                label: 'LR No.',
                                validator: (v) =>
                                    v?.isEmpty ?? true ? 'Enter LR no.' : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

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
                          // Expanded(
                          //   child: Padding(
                          //     padding: const EdgeInsets.only(left: 8),
                          //     child: MyStyledTextField(
                          //       controller: _hsnCodeController,
                          //       label: 'HSN Code',
                          //     ),
                          //   ),
                          // ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      Autocomplete<Map<String, dynamic>>(
                        optionsBuilder: (TextEditingValue textEditingValue) {
                          if (textEditingValue.text == '') {
                            return const Iterable.empty();
                          }
                          final query = textEditingValue.text.toLowerCase();
                          return _clients.where((c) {
                            final name =
                                (c['displayName'] ?? c['legalName'] ?? '')
                                    .toString()
                                    .toLowerCase();
                            return name.contains(query);
                          });
                        },
                        displayStringForOption: (option) =>
                            (option['displayName'] ?? option['legalName'] ?? '')
                                .toString(),
                        fieldViewBuilder: (context, textEditingController,
                            focusNode, onFieldSubmitted) {
                          // Attach a single Autocomplete controller and keep our _clientNameController in sync
                          if (_autocompleteController == null) {
                            _autocompleteController = textEditingController;
                            _autocompleteController!.addListener(() {
                              _clientNameController.text =
                                  _autocompleteController!.text;
                            });
                          }
                          return TextFormField(
                            controller: textEditingController,
                            focusNode: focusNode,
                            decoration: InputDecoration(
                              labelText: 'Client Name',
                              labelStyle: TextStyle(
                                color: Colors.grey[600],
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.normal,
                                fontSize: 13.0,
                              ),
                              filled: true,
                              fillColor:
                                  const Color.fromARGB(255, 239, 239, 239),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color.fromARGB(255, 141, 198, 251),
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: const BorderSide(
                                    color: Color(0xFF1A2D90), width: 1.5),
                              ),
                            ),
                            validator: (v) =>
                                v?.isEmpty ?? true ? 'Enter client name' : null,
                          );
                        },
                        onSelected: (selection) {
                          setState(() {
                            final name = (selection['displayName'] ??
                                    selection['legalName'] ??
                                    '')
                                .toString();
                            _clientNameController.text = name;
                            _clientGstinController.text =
                                (selection['gstin'] ?? selection['gstin'] ?? '')
                                    .toString();
                            _clientAdressController.text =
                                (selection['billingAddress'] ??
                                        selection['billingAddress'] ??
                                        '')
                                    .toString();
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      MyStyledTextField(
                        controller: _clientGstinController,
                        label: 'Client GSTIN',
                        validator: (v) =>
                            v?.isEmpty ?? true ? 'Enter client GSTIN' : null,
                      ),
                      const SizedBox(height: 16),
                      MyStyledTextField(
                        controller: _clientAdressController,
                        label: 'Client Address',
                        validator: (v) =>
                            v?.isEmpty ?? true ? 'Enter client address' : null,
                      ),

                      const SizedBox(height: 16),
                      const Text(
                        'Products:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...products.asMap().entries.map((entry) {
                        int index = entry.key;
                        Product product = entry.value;
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text('Product ${index + 1}'),
                                ),
                                if (products.length > 1)
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () {
                                      setState(() {
                                        products.removeAt(index);
                                        _calculateTotal();
                                      });
                                    },
                                  ),
                              ],
                            ),
                            MyStyledTextField(
                              controller: product.descriptionController,
                              label: 'Product Description',
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: MyStyledTextField(
                                    controller: product.hsnController,
                                    label: 'HSN Code',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: MyStyledTextField(
                                    controller: product.qtyController,
                                    label: 'Quantity',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: MyStyledTextField(
                                    controller: product.boxController,
                                    label: 'Boxes',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: MyStyledTextField(
                                    controller: product.rateController,
                                    label: 'Rate',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            MyStyledTextField(
                              controller: product.amountController,
                              label: 'Amount',
                              readOnly: true,
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            Product newProduct = Product();
                            products.add(newProduct);
                            _setupProductListeners(newProduct);
                          });
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Product'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            191,
                            224,
                            255,
                          ),
                          foregroundColor: const Color(0xFF1A2D90),
                        ),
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
                            // onPressed: _generateBill,
                            onPressed: _generateBill,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A2D90),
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
                              style: AppWidget.headerTextFieldStyle().copyWith(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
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
