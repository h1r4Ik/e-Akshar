import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'package:dropdown_search/dropdown_search.dart';
import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';

import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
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
  bool _isGenerating = false;
  bool _showPreview = false;
  List<Map<String, dynamic>> ledgers = [];
  String selectedLedgerId = '';
  String parentFolder = '';
  bool isLoadingLedgers = true;
   bool _isEditing = false;
  String? _purchaseId;
  String accountName = '';
  bool isView = false;

  static const String _defaultAccountId = 'akshar_depo';

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
  FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

  void _handleAccountSwitch(String accountId) {
    if (_accountId == accountId) return;
    setState(() {
      _accountId = accountId;
      ledgers = [];
      isLoadingLedgers = true;
      selectedLedgerId = '';
      parentFolder = '';
      supplierNameController.clear();
      pdfNameController.clear();
    });
    _loadLedgers();
    if (widget.purchaseId != null && widget.purchaseData != null) {
      _loadAndEditPurchase();
    } else {
      _getNextVoucherNumber();
    }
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
    final doc = await _accountCollection('purchases').doc(_purchaseId!).get();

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
      final snapshot = await _accountCollection('ledgers').where('parentFolder', isEqualTo: 'Sundry Creditors').get();
      setState(() {
        ledgers = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'name': data['name']?.toString() ?? 'Unknown',
            'parentFolder': data['parentFolder']?.toString()?? 'Unkonown',
            // Add other fields like GSTIN, address from paste.txt
          };
        }).toList()
          ..sort((a, b) => (a['name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo((b['name'] ?? '').toString().toLowerCase()));
        isLoadingLedgers = false;
      });
    } catch (e) {
      debugPrint('Error loading ledgers: $e');
      setState(() => isLoadingLedgers = false);
    }
  }

  Future<void> _getNextVoucherNumber() async {
    try {
      final snapshot = await _accountCollection('purchases')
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
      setState(() => _isUploading = true);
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
  setState(() => _isUploading = false);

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
    setState(() => _isGenerating = true);


  try {
    final Map<String, dynamic> purchaseData = {
      'purchaseNo': voucherNoController.text,
      'date': dateController.text,
      'party': supplierNameController.text,
      'clientName': supplierNameController.text,
      'amount': double.tryParse(amountController.text) ?? 0.0,
      'grandTotal': double.tryParse(amountController.text) ?? 0.0,
      'remarks': remarksController.text,
      'voucherType': 'Purchase',
      'parentFolder': parentFolder,
      'ledgerId': selectedLedgerId,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (_selectedFile != null) {
      // Upload or re‑upload PDF
      final filename = pdfNameController.text.trim();
      final storageRef = FirebaseStorage.instance.ref().child('accounts/$_accountId/purchases/$filename');
      final uploadTask = await storageRef.putFile(_selectedFile!);
      final pdfUrl = await uploadTask.ref.getDownloadURL();

      purchaseData['pdfFilename'] = filename;
      purchaseData['url'] = pdfUrl;
    }

    if (_isEditing && _purchaseId != null) {
      // Update existing
      await _accountCollection('purchases')
          .doc(widget.purchaseId)
          .update(purchaseData);
      if(!kDebugMode){ await AppNotificationService.instance.record(
        kind: AppNotificationKind.updated,
        title: '$accountName: Purchase ${purchaseData['voucherNo']} updated',
        body: '$accountName: Purchase ${purchaseData['voucherNo']} was updated successfully.',
        source: 'Purchase Voucher',
        payload: {
          'module': 'voucher',
          'entityType': 'Purchase',
          'entityName': purchaseData['voucherNo']?.toString(),
          'identifier': purchaseData['voucherNo']?.toString(),
          'partyName': purchaseData['clientName']?.toString() ?? purchaseData['party']?.toString(),
          'primaryDetail': '₹${purchaseData['grandTotal']?.toString() ?? ''}',
          'secondaryDetail': purchaseData['date']?.toString() ?? '',
          'collection': 'purchases',
          'voucherType': 'Purchase',
          'voucherId': widget.purchaseId,
        },
      );} 
      if (mounted) {
    setState(() => _isGenerating = false);

          CustomSnackBar.show(
                                  context,
                                  message: 'Purchase Voucher Updated Successfully',
                                  type: SnackBarType.success,
                                );
      }}
    else {
      // Create new
      final docRef = await _accountCollection('purchases').add(purchaseData);
      if(!kDebugMode){ await AppNotificationService.instance.record(
        kind: AppNotificationKind.created,
        title: '$accountName: Purchase ${purchaseData['voucherNo']} created',
        body: '$accountName: Purchase ${purchaseData['voucherNo']} was created successfully.',
        source: 'Purchase Voucher',
        payload: {
          'module': 'voucher',
          'entityType': 'Purchase',
          'entityName': purchaseData['voucherNo']?.toString(),
          'identifier': purchaseData['voucherNo']?.toString(),
          'partyName': purchaseData['clientName']?.toString() ?? purchaseData['party']?.toString(),
          'primaryDetail': '₹${purchaseData['grandTotal']?.toString() ?? ''}',
          'secondaryDetail': purchaseData['date']?.toString() ?? '',
          'collection': 'purchases',
          'voucherType': 'Purchase',
          'voucherId': docRef.id,
        },
      );}
      if (mounted) {
           setState(() => _isGenerating = false);

            CustomSnackBar.show(
                                  context,
                                  message: 'Purchase Voucher Saved Successfully',
                                  type: SnackBarType.success,
                                );
      }
    

    // Optionally navigate back if you are on a page that opens this form
    if (mounted) {
      // Clear the form so the user can add another purchase without
      // navigating back to the previous screen.
      setState(() {
        _isEditing = false;
        _purchaseId = null;
        _isGenerating = false;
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

      final isMobile = MediaQuery.of(context).size.width <= 600;

        if(_isEditing && mounted && isMobile){
          Navigator.of(context).pop(); // Close the form after editing
        }
      // Prepare next voucher number for a new entry
      await _getNextVoucherNumber();
    }
  }} catch (e) {
    if (mounted) {
    setState(() => _isGenerating = false);

          CustomSnackBar.show(
                                  context,
                                  message: 'Error: $e',
                                  type: SnackBarType.error,
                                );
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
     
      body: Stack(
        children: [
          SingleChildScrollView(
            child: 
            Container(
                   margin: isMobile? const EdgeInsets.only(
                        top: 20, left: 10, right: 10,):
                        const EdgeInsets.only(
                        top: 50, left: 20, right: 20,),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    // border:  isMobile?Border.all(width: 0): Border.all(
                    //     color: Theme.of(context).colorScheme.secondary,
                    //     width: 1.5,
                    //   ),
                      
                      // boxShadow: [
                      //   BoxShadow(
                      //     color: Theme.of(context).shadowColor,
                      //     blurRadius: 8,
                      //     spreadRadius: 2,
                      //   ),
                      // ],
                    ),
                    child:  Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Voucher No & Date Row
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
                              const SizedBox(height: 6),TextFormField(

                          controller: voucherNoController,
                        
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
                          validator: (v) => v?.isEmpty ?? true ? 'Enter voucher no' : null,
                        ),  
                     ],), ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          child: 
                                 Column(
                            children: [
                               Align(
                                alignment: Alignment.centerLeft,
                                
                                child: Text('Date', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),),
                              const SizedBox(height: 6),TextFormField(
                           style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          controller: dateController,
                          readOnly: false,
                           decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            suffixIcon: Icon(Iconsax.calendar_2, size: 20, color: Theme.of(context).iconTheme.color),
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
                          onTap: _selectDate,
                          validator: (v) => v?.isEmpty ?? true ? 'Select date' : null,
                        ),
                    ],),),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Supplier (Ledger Autocomplete like paste.txt)
                  if(isLoadingLedgers)
                               Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    child: ShimmerSkeleton.rect(
                                      height: 14,
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                  ),
                                )
                              
                  else
                    SizedBox(
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Text(
                                  'Supplier Name',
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
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownSearch<Map<String, dynamic>>(
                            items: ledgers,
                            itemAsString: (ledger) =>
                                ledger['name']?.toString() ?? '',
                            selectedItem: selectedLedgerId.isEmpty
                                ? null
                                : (() {
                                    try {
                                      return ledgers.firstWhere(
                                        (l) =>
                                            (l['id']?.toString() ?? '') ==
                                            selectedLedgerId,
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
                                  ? 'Select supplier'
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
                            onChanged: (ledger) {
                              setState(() {
                                selectedLedgerId =
                                    ledger?['id']?.toString() ?? '';
                                supplierNameController.text =
                                    ledger?['name']?.toString() ?? '';
                                parentFolder =
                                    ledger?['parentFolder']?.toString() ?? '';
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                       
                  const SizedBox(height: 16),

                  // Amount
                  SizedBox(
                          child:
                           Column(
                            children: [
                               Align(
                                child: Row(
                                  children: [
                                    
                                    Text('Amount', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                                  
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(child: Text('*', style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 14),))
                                ],
                              ),),
                              const SizedBox(height: 6),
                  TextFormField(
                    controller: amountController,
                     style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                           hintText: '0.00',
                          hintStyle: TextStyle(color: Theme.of(context).hintColor),
                              prefixText: '₹ ',
                              prefixStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                              suffix:
    Text(
      '.00',
      style: TextStyle(color: Theme.of(context).hintColor),
    ),
                          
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
                    validator: (v) {
                      if (v?.isEmpty ?? true) return 'Enter amount';
                      if (double.tryParse(v!) == null) return 'Invalid amount';
                      return null;
                    },
                  )],),),
                            const SizedBox(height: 16),

                  // Remarks
                  SizedBox(
                          child:
                          Column(
                            children: [
                               Align(
                                alignment: Alignment.centerLeft,
                                
                                child: Text('Remarks', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),),
                              const SizedBox(height: 6),
                  TextFormField(
                    maxLines: 3,
                    controller: remarksController,
                    keyboardType: TextInputType.multiline,
                     style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                           hintText: 'Remarks',
                          hintStyle: TextStyle(color: Theme.of(context).hintColor),
                         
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
                  )],
                  ),
                  ),
                  // PDF Upload & Rename
                  if (_selectedFile != null)
                  
                  const SizedBox(height: 16),
                  if (_selectedFile != null)
                  SizedBox(
                          child:
                    TextFormField(
                       style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      controller: pdfNameController,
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
                      validator: (v) => v?.isEmpty ?? true ? 'Enter file name' : null,
                    )),
                      if (_selectedFile != null)
                  const SizedBox(height: 16),

                  // Preview

                  if (_showPreview && _previewPath != null && Platform.isAndroid)
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).colorScheme.primary),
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

	            ],
	              ),
	            ),
	          ),
          ),

          if (_isUploading | _isGenerating)
          
            Container(
              color: Colors.black.withValues(alpha: 0.80),
              child: const Center(child: JumpingDotsLoader()),
            ),
        ],
      ),
       bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(flex:2,child:
                        GestureDetector(
                          onTap: _pickPdf,
                          child: Container(

                            padding: const EdgeInsets.symmetric(
                              horizontal:50,vertical: 10,
                            ),
                            decoration: BoxDecoration(
                                                            color: Theme.of(context).colorScheme.secondary.withAlpha(60),

                              border: Border.all(
                                width: 1,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: 
                          Text(
                              'Attach',
                              style: TextStyle(
                                fontSize: 15,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                                
                              ),
                              textAlign: TextAlign.center,
                            ),
                          
                        ),
                        ),
                         ),
                        const SizedBox(width: 12),
                        Expanded(flex:2,child:
                        GestureDetector(
                          onTap: () {
                            
                            _savePurchase();
                          },
                         child: Container(
                                  
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.secondary.withAlpha(60),

                                    border: Border.all(
                                      width:1,
                                   color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6), ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      
                                       Text(
                                          'Generate',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight:  FontWeight.normal,
                                          ),
                                        ),
                                      
                                    ],
                                  ),
                                ),
                              ),
                            
                          ),
                        ],),),
                      
                    ),
                  ),
                ),
              )   ;
      
    
  }
}
