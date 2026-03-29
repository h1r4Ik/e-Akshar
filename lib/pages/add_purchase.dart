import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:intl/intl.dart'; // For date formatting
// Import your AppWidget, CustomSnackBar, JumpingDots if used

class PurchaseVoucherScreen extends StatefulWidget {
  final String? purchaseId;
  final Map<String, dynamic>? purchaseData;
  const PurchaseVoucherScreen({super.key, this.purchaseId,this.purchaseData});

  @override
  State<PurchaseVoucherScreen> createState() => _PurchaseVoucherScreenState();
}

class _PurchaseVoucherScreenState extends State<PurchaseVoucherScreen> {
  final _formKey = GlobalKey<FormState>();
  final voucherNoController = TextEditingController();
  final dateController = TextEditingController();
  final supplierNameController = TextEditingController();
  final amountController = TextEditingController();
  final remarksController = TextEditingController();
  final pdfNameController = TextEditingController(); // For rename
  File? _selectedFile;
  String? _previewPath;
  bool _isUploading = false;
  bool _showPreview = false;
  List<Map<String, dynamic>> ledgers = [];
  String selectedLedgerId = '';
  String parentFolder = '';
  bool isLoadingLedgers = true;
   bool _isEditing = false;
  String? _purchaseId;
@override
void initState() {
  super.initState();
  debugPrint('🔍 initState: widget.purchaseId = ${widget.purchaseId}'); // ADD THIS
  
  dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
  _loadLedgers();
  
  if (widget.purchaseId != null) {
    debugPrint('🔍 Starting EDIT mode'); // ADD THIS
    _purchaseId = widget.purchaseId;
    _isEditing = true;
    _loadAndEditPurchase();
  } else {
    debugPrint('🔍 CREATE mode'); // ADD THIS
    _getNextVoucherNumber();
  }
}

Future<void> _loadAndEditPurchase() async {
  debugPrint('🔍 _loadAndEditPurchase called with _purchaseId: $_purchaseId'); // ADD
  try {
    final doc = await FirebaseFirestore.instance
        .collection('purchases')
        .doc(_purchaseId!)
        .get();
    
    debugPrint('🔍 Document exists: ${doc.exists}'); // ADD
    debugPrint('🔍 Document data: ${doc.data()}'); // ADD
    
    if (!doc.exists) return;

    final data = doc.data()!;
    debugPrint('🔍 Setting form data: $data'); // ADD
    
    setState(() {
      _isEditing = true;
      voucherNoController.text = data['purchaseNo']?.toString() ?? '';
      dateController.text = data['date']?.toString() ?? '';
      supplierNameController.text = data['party']?.toString() ?? '';
      amountController.text = (data['amount'] ?? 0.0).toString();
      remarksController.text = data['remarks']?.toString() ?? '';
      pdfNameController.text = data['pdfFilename']?.toString() ?? '';
      
      // NEW: Pre‑fill ledger like Payment screen
      selectedLedgerId = data['ledgerId']?.toString() ?? '';
      parentFolder = data['parentFolder']?.toString() ?? '';
      // Trigger autocomplete to show selected supplier
      supplierNameController.text = data['party']?.toString() ?? '';
    });
  } catch (e) {
    debugPrint('🔍 ERROR loading purchase: $e'); // CHANGE TO debugPrint()
  }
}
  

  Future<void> _loadLedgers() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('ledgers').get();
      setState(() {
        ledgers = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'name': data['name']?.toString() ?? 'Unknown',
            'parentFolder': data['parentFolder']?.toString()?? 'Unkonown',
            // Add other fields like GSTIN, address from paste.txt
          };
        }).toList();
        isLoadingLedgers = false;
      });
    } catch (e) {
      debugPrint('Error loading ledgers: $e');
      setState(() => isLoadingLedgers = false);
    }
  }

  Future<void> _getNextVoucherNumber() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('purchases')
          .where('voucherType', isEqualTo: 'Purchase')
          .orderBy('purchaseNo', descending: true)
          .limit(1)
          .get();
      int nextNumber = 1;
      if (snapshot.docs.isNotEmpty) {
        final lastNoStr = snapshot.docs.first.data()['purchaseNo']?.toString() ?? '0';
        final lastNo = int.tryParse(lastNoStr) ?? 0;
        nextNumber = lastNo + 1;
      }
      voucherNoController.text = nextNumber.toString().padLeft(3, '0');
    } catch (e) {
      debugPrint('Error getting next voucher: $e');
    }
  }

  Future<void> _pickPdf() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      _selectedFile = File(result.files.single.path!);
      // Suggest default name from picked file
      pdfNameController.text = '${supplierNameController.text}-${voucherNoController.text}.pdf';
      
      // Temp preview
      final dir = await getApplicationDocumentsDirectory();
      _previewPath = '${dir.path}/preview_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _selectedFile!.copy(_previewPath!);
      
      setState(() => _showPreview = true);
    }
  }

Future<void> _savePurchase() async {
  if (!_formKey.currentState!.validate() ||
      (_selectedFile != null && pdfNameController.text.isEmpty)) {
    CustomSnackBar.show(
      context,
      message: 'Please fill required fields',
      type: SnackBarType.info,
    );
    return;
  }

  setState(() => _isUploading = true);

  try {
    final Map<String, dynamic> purchaseData = {
      'purchaseNo': voucherNoController.text,
      'date': dateController.text,
      'party': supplierNameController.text,
      'amount': double.tryParse(amountController.text) ?? 0.0,
      'remarks': remarksController.text,
      'voucherType': 'Purchase',
      'parentFolder': parentFolder,
      'ledgerId': selectedLedgerId,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (_selectedFile != null) {
      // Upload or re‑upload PDF
      final filename = pdfNameController.text.trim();
      final storageRef = FirebaseStorage.instance.ref().child('purchases/$filename');
      final uploadTask = await storageRef.putFile(_selectedFile!);
      final pdfUrl = await uploadTask.ref.getDownloadURL();

      purchaseData['pdfFilename'] = filename;
      purchaseData['url'] = pdfUrl;
    }

    if (_isEditing && _purchaseId != null) {
      // Update existing
      await FirebaseFirestore.instance
          .collection('purchases')
          .doc(widget.purchaseId)
          .update(purchaseData);
      if (mounted) {
          CustomSnackBar.show(
                                  context,
                                  message: 'Purchase Voucher Updated Successfully',
                                  type: SnackBarType.success,
                                );
      }
    } else {
      // Create new
      await FirebaseFirestore.instance.collection('purchases').add(purchaseData);
      if (mounted) {
            CustomSnackBar.show(
                                  context,
                                  message: 'Purchase Voucher Saved Successfully',
                                  type: SnackBarType.success,
                                );
      }
    }

    // Optionally navigate back if you are on a page that opens this form
    if (mounted) {
      // Clear the form so the user can add another purchase without
      // navigating back to the previous screen.
      setState(() {
        _isEditing = false;
        _purchaseId = null;
        voucherNoController.clear();
        dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
        supplierNameController.clear();
        amountController.clear();
        remarksController.clear();
        pdfNameController.clear();
        _selectedFile = null;
        _previewPath = null;
        _showPreview = false;
        selectedLedgerId = '';
        parentFolder = '';
      });

      // Prepare next voucher number for a new entry
      await _getNextVoucherNumber();
    }
  } catch (e) {
    if (mounted) {
          CustomSnackBar.show(
                                  context,
                                  message: 'Error: $e',
                                  type: SnackBarType.error,
                                );
    }
  } finally {
    if (mounted) {
      setState(() => _isUploading = false);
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
      dateController.text = DateFormat('dd/MM/yyyy').format(picked);
    }
  }

  @override
  void dispose() {
    voucherNoController.dispose();
    dateController.dispose();
    supplierNameController.dispose();
    amountController.dispose();
    remarksController.dispose();
    pdfNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    return Scaffold(
      backgroundColor: const Color(0xFFf9fdff),
      appBar: !isMobile? AppBar(
        title: const Text('New Purchase Voucher', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ):null,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Voucher No & Date Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: voucherNoController,
                          decoration: const InputDecoration(
                            labelText: 'Voucher No',
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                            filled: true,
                            fillColor: Color(0xFFEFEFEF),
                          ),
                          validator: (v) => v?.isEmpty ?? true ? 'Enter voucher no' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: dateController,
                          readOnly: false,
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            suffixIcon: Icon(Icons.calendar_today),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                            filled: true,
                            fillColor: Color(0xFFEFEFEF),
                          ),
                          onTap: _selectDate,
                          validator: (v) => v?.isEmpty ?? true ? 'Select date' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Supplier (Ledger Autocomplete like paste.txt)
                  if (isLoadingLedgers)
                    const Center(child: CircularProgressIndicator())
                  else
                    Autocomplete<Map<String, dynamic>>(
                      optionsBuilder: (textEditingValue) {
                        if (textEditingValue.text.isEmpty) return const Iterable.empty();
                        return ledgers.where((ledger) =>
                            ledger['name'].toLowerCase().contains(textEditingValue.text.toLowerCase()));
                      },
                      displayStringForOption: (option) => option['name'],
                      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: const InputDecoration(
                            labelText: 'Supplier Name *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                            filled: true,
                            fillColor: Color(0xFFEFEFEF),
                          ),
                          validator: (v) => v?.isEmpty ?? true ? 'Select supplier' : null,
                          onChanged: (value) => supplierNameController.text = value,
                        );
                      },
                      onSelected: (selection) {
                        setState(() => selectedLedgerId = selection['id']);
                        supplierNameController.text = selection['name'];
                        parentFolder = selection['parentFolder'];
                      },
                    ),
                  const SizedBox(height: 16),

                  // Amount
                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: '₹ ',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                      filled: true,
                      fillColor: Color(0xFFEFEFEF),
                    ),
                    validator: (v) {
                      if (v?.isEmpty ?? true) return 'Enter amount';
                      if (double.tryParse(v!) == null) return 'Invalid amount';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Remarks
                  TextFormField(
                    controller: remarksController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Remarks',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                      filled: true,
                      fillColor: Color(0xFFEFEFEF),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // PDF Upload & Rename
                  OutlinedButton.icon(
                    onPressed: _pickPdf,
                    icon: const Icon(Icons.upload_file),
                    label: Text(_selectedFile == null ? 'Upload Invoice' : _selectedFile!.path.split('/').last),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
                  ),
                  const SizedBox(height: 16),
                  if (_selectedFile != null)
                    TextFormField(
                      controller: pdfNameController,
                      decoration: const InputDecoration(
                        labelText: 'Rename',
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                        filled: true,
                        fillColor: Color(0xFFEFEFEF),
                      ),
                      validator: (v) => v?.isEmpty ?? true ? 'Enter file name' : null,
                    ),
                  const SizedBox(height: 16),

                  // Preview

                  if (_showPreview && _previewPath != null && Platform.isAndroid)
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.blue),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: PDFView(
                        filePath: _previewPath!,
                        enableSwipe: true,
                        swipeHorizontal: false,
                        autoSpacing: false,
                        pageFling: false,
                      ),
                    ),
                  const SizedBox(height: 24),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isUploading ? null : _savePurchase,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A5F),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                      ),
                      child: _isUploading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                            )
                          : const Text('Save Purchase', style: TextStyle(fontSize: 16, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isUploading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
