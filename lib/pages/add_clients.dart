import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Add this import
import 'package:firebase_auth/firebase_auth.dart'; // For current user ID
import 'package:e_akshar/widget/snakebar.dart';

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

class AddClientsPage extends StatelessWidget {
  const AddClientsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const AddClientsBody(),
    );
  }
}

class AddClientsBody extends StatefulWidget {
  const AddClientsBody({super.key});

  @override
  State<AddClientsBody> createState() => _AddClientsBodyState();
}

class _AddClientsBodyState extends State<AddClientsBody> {
  final _formKey = GlobalKey<FormState>();

// Add this controller listener after initState()
  @override
  void initState() {
    super.initState();
    // _gstinController.addListener(_verifyGSTIN); // Auto-verify on typing
  }

// Future<void> _verifyGSTIN() async {
//   final gstin = _gstinController.text.trim();

//   // Step 1: Basic offline validation (15 chars, correct format)
//   if (gstin.length != 15 || !RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][0-9A-Z][Z][0-9A-Z]$').hasMatch(gstin)) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invalid GSTIN format'), backgroundColor: Colors.orange));
//     return;
//   }

//   // Step 2: Try 3 APIs in order (one will work)
//   final apis = [
//     'https://gstapi.microvistatech.com/gst/$gstin',
//       // Bulkpe
//   ];

//   for (String apiUrl in apis) {
//     try {
//       final response = await http.get(Uri.parse(apiUrl)).timeout(Duration(seconds: 5));

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         _fillClientData(data);
//         return; // Success!
//       }
//     } catch (e) {
//       debugPrint('API $apiUrl failed: $e'); // Continue to next
//     }
//   }

//   ScaffoldMessenger.of(context).showSnackBar(
//     SnackBar(content: Text('Cannot verify online. Please check GSTIN.'), backgroundColor: Colors.red),
//   );
// }

// void _fillClientData(dynamic data) {
//   setState(() {
//     // Handle different API response formats
//     _legalNameController.text = data['lgname'] ??
//                                data['data']?['lgname'] ??
//                                data['data']?['legalName'] ??
//                                data['legal_name'] ?? '';

//     _billingAddressController.text = data['bplace'] ??
//                                     data['data']?['bplace'] ??
//                                     data['data']?['address'] ?? '';

//     _panController.text = data['pan'] ?? data['data']?['pan'] ?? '';
//   });

//   ScaffoldMessenger.of(context).showSnackBar(
//     SnackBar(content: Text('GSTIN verified! Data filled ✅'), backgroundColor: Colors.green),
//   );
// }

  void _saveClient() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Create client document with auto-ID
        await FirebaseFirestore.instance.collection('clients').add({
          'legalName': _legalNameController.text,
          'displayName': _displayNameController.text,
          'entityType': _entityTypeController.text,
          'industry': _industryController.text,
          'primaryContact': _primaryContactController.text,
          'primaryEmail': _primaryEmailController.text,
          'billingEmail': _billingEmailController.text,
          'phone': _phoneController.text,
          'billingAddress': _billingAddressController.text,
          'shippingAddress': _shippingAddressController.text,
          'gstin': _gstinController.text,
          'pan': _panController.text,
          'msmeReg': _msmeController.text,
          'tan': _tanController.text,
          'creditTerms': _creditTermsController.text,
          'ifsc': _ifscController.text,
          'accountNo': _accountNoController.text,
          'openingBalance':
              double.tryParse(_openingBalanceController.text) ?? 0.0,
          'balance': double.tryParse(_openingBalanceController.text) ?? 0.0,
          'createdAt': FieldValue.serverTimestamp(), // Auto timestamp
          'createdBy':
              FirebaseAuth.instance.currentUser?.uid ?? '', // Current user
          'isActive': true,
        });

        CustomSnackBar.show(
          context,
          message: 'Client Saved Successfully',
          type: SnackBarType.success,
        );
        Navigator.pop(context); // Go back to clients list
      } catch (e) {
        CustomSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  // Controllers for all 16 fields
  final _legalNameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _entityTypeController = TextEditingController();
  final _industryController = TextEditingController();
  final _primaryContactController = TextEditingController();
  final _primaryEmailController = TextEditingController();
  final _billingEmailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _billingAddressController = TextEditingController();
  final _shippingAddressController = TextEditingController();
  final _gstinController = TextEditingController();
  final _panController = TextEditingController();
  final _msmeController = TextEditingController();
  final _tanController = TextEditingController();
  final _creditTermsController = TextEditingController();
  final _ifscController = TextEditingController();
  final _accountNoController = TextEditingController();
  final _openingBalanceController = TextEditingController();

  @override
  void dispose() {
    // Dispose all controllers
    _legalNameController.dispose();
    _displayNameController.dispose();
    // ... add all others
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("New Client", style: AppWidget.boldTextFieldStyle()),
        backgroundColor: Color(0xFFf9fdff),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Section 1: Basic Identity
              _buildSectionHeader("Basic Identity & Branding"),
              MyStyledTextField(
                  controller: _legalNameController,
                  label: 'Legal Business Name*'),
              SizedBox(height: 12),
              MyStyledTextField(
                  controller: _displayNameController, label: 'Display Name'),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: MyStyledTextField(
                          controller: _entityTypeController,
                          label: 'Entity Type*')),
                  SizedBox(width: 12),
                  Expanded(
                      child: MyStyledTextField(
                          controller: _industryController, label: 'Industry')),
                ],
              ),

              SizedBox(height: 24),

              // Section 2: Contact Info
              _buildSectionHeader("Contact Information"),
              MyStyledTextField(
                  controller: _primaryContactController,
                  label: 'Primary Contact Person'),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: MyStyledTextField(
                          controller: _primaryEmailController,
                          label: 'Primary Email')),
                  SizedBox(width: 12),
                  Expanded(
                      child: MyStyledTextField(
                          controller: _billingEmailController,
                          label: 'Billing Email')),
                ],
              ),
              SizedBox(height: 12),
              MyStyledTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  keyboardType: TextInputType.phone),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: MyStyledTextField(
                          controller: _billingAddressController,
                          label: 'Billing Address')),
                  SizedBox(width: 12),
                  Expanded(
                      child: MyStyledTextField(
                          controller: _shippingAddressController,
                          label: 'Shipping Address')),
                ],
              ),

              SizedBox(height: 24),

              // Section 3: Compliance & Tax
              _buildSectionHeader("Compliance & Tax (India)"),
              Row(
                children: [
                  Expanded(
                    child: MyStyledTextField(
                      controller: _gstinController,
                      label: 'GSTIN*',
                      // suffixIcon: IconButton(
                      //   icon: Icon(Icons.verified, color: Colors.green),
                      //   onPressed: _verifyGSTIN,
                      // ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12),
              MyStyledTextField(controller: _panController, label: 'PAN*'),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: MyStyledTextField(
                          controller: _msmeController,
                          label: 'MSME/Udyam Reg.')),
                  SizedBox(width: 12),
                  Expanded(
                      child: MyStyledTextField(
                          controller: _tanController, label: 'TAN (Optional)')),
                ],
              ),

              SizedBox(height: 24),

              // Section 4: Financial Terms
              _buildSectionHeader("Financial & Payment Terms"),
              MyStyledTextField(
                  controller: _creditTermsController,
                  label: 'Credit Terms (Net 30)'),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: MyStyledTextField(
                          controller: _ifscController, label: 'IFSC Code')),
                  SizedBox(width: 12),
                  Expanded(
                      child: MyStyledTextField(
                          controller: _accountNoController,
                          label: 'Account Number')),
                ],
              ),
              SizedBox(height: 12),
              MyStyledTextField(
                  controller: _openingBalanceController,
                  label: 'Opening Balance',
                  keyboardType: TextInputType.number),

              SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Save Button
                  ElevatedButton(
                    onPressed: _saveClient,
                    style: ElevatedButton.styleFrom(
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
                      'Save Client',
                      style: AppWidget.headerTextFieldStyle(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            color: Color(0xFF8DC6FB),
          ),
          SizedBox(width: 12),
          Text(title,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A2D90))),
        ],
      ),
    );
  }
}
