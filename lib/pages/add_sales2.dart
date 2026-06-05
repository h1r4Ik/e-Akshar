// import 'dart:ffi';

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:intl/intl.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:e_akshar/utils/pdf_generator.dart';
// import 'package:e_akshar/widget/widget_support.dart';

// import 'package:e_akshar/widget/snackbar.dart';
// import 'dart:io';
// import 'package:file_picker/file_picker.dart';
// import 'package:syncfusion_flutter_pdf/pdf.dart';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'dart:math' as math;
// import 'package:jumping_dot/jumping_dot.dart';
// import 'package:e_akshar/widget/shimmer_skeleton.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'dart:ui';

// class ApiKeyManager {
//   static final ApiKeyManager _instance = ApiKeyManager._internal();
//   factory ApiKeyManager() => _instance;
//   ApiKeyManager._internal();

//   final List<String> _apiKeys = [
//     'AQ.Ab8RN6JzOhc5lSkhbY1xOLtTpCvYz3ICqMDujSsBll4PjN9LVQ',
//     'AQ.Ab8RN6JWLuypn4LbMm1aIQIKofoamm8Xt_NfkGWd5_jqEG_WdA',
//     'AQ.Ab8RN6J0qUEvAVyR7cIb7gEOD1l1rSxg4woLNxrrw9LA6t2WEg',
    
//   ];
//   int _currentIndex = 0;
//   final Set<int> _exhaustedIndices = <int>{};

//   String getNextKey() {
//     // Skip exhausted keys, cycle through available ones
//     int start = _currentIndex;
//     do {
//       if (!_exhaustedIndices.contains(_currentIndex)) {
//         String key = _apiKeys[_currentIndex];
//         _currentIndex = (_currentIndex + 1) % _apiKeys.length;
//         return key;
//       }
//       _currentIndex = (_currentIndex + 1) % _apiKeys.length;
//     } while (_currentIndex != start);

//     // All exhausted - throw or handle
//     throw Exception('All API keys exhausted');
//   }

//   void markExhausted(String failedKey) {
//     int index = _apiKeys.indexOf(failedKey);
//     if (index != -1) _exhaustedIndices.add(index);
//   }

//   // Reset daily (call via Timer at midnight PT or on app start if quota resets)
//   void resetExhausted() => _exhaustedIndices.clear();
// }

// class ModelManager {
//   static final ModelManager _instance = ModelManager._internal();
//   factory ModelManager() => _instance;
//   ModelManager._internal();

//   final List<String> _models = [
//     'gemini-2.5-flash-lite',
//     'gemini-2.5-flash',
//     'gemini-3.0-flash',
//     'gemini-2.5-pro',
//   ];
  
//   int _currentIndex = 0;
//   final Set<int> _exhaustedIndices = <int>{};

//   String getCurrentModel() => _models[_currentIndex];

//   String getNextModel() {
//     // Skip exhausted models, cycle through available ones
//     int start = _currentIndex;
//     do {
//       if (!_exhaustedIndices.contains(_currentIndex)) {
//         String model = _models[_currentIndex];
//         _currentIndex = (_currentIndex + 1) % _models.length;
//         return model;
//       }
//       _currentIndex = (_currentIndex + 1) % _models.length;
//     } while (_currentIndex != start);

//     // All exhausted - reset and try again
//     _exhaustedIndices.clear();
//     String model = _models[_currentIndex];
//     _currentIndex = (_currentIndex + 1) % _models.length;
//     return model;
//   }

//   void markExhausted(String failedModel) {
//     int index = _models.indexOf(failedModel);
//     if (index != -1) {
//       _exhaustedIndices.add(index);
//       debugPrint('Model $failedModel marked as exhausted');
//     }
//   }

//   void resetExhausted() => _exhaustedIndices.clear();
// }

// class Product {
//   final String id = DateTime.now().microsecondsSinceEpoch.toString() +
//       (math.Random().nextInt(10000)).toString();

//   final TextEditingController descriptionController = TextEditingController();
//   final TextEditingController hsnController = TextEditingController();
//   final TextEditingController qtyController = TextEditingController();
//   final TextEditingController boxController = TextEditingController();
//   final TextEditingController rateController = TextEditingController();
//   final TextEditingController amountController = TextEditingController();
//   final TextEditingController discountIntController = TextEditingController();

//   void dispose() {
//     descriptionController.dispose();
//     hsnController.dispose();
//     qtyController.dispose();
//     boxController.dispose();
//     rateController.dispose();
//     amountController.dispose();
//     discountIntController.dispose();
//   }

//   Map<String, String> toMap() {
//     final desc = descriptionController.text.trim();
//     final hsn = hsnController.text.trim();
//     final qty = qtyController.text.trim();
//     final box = boxController.text.trim();
//     final discount = discountIntController.text.trim();
//     final rate = rateController.text.trim();
//     final amount = amountController.text.trim();

//     return {
//       'description': desc,
//       'hsn': hsn,
//       'qty': qty.isNotEmpty ? qty : '0',
//       'box': box,
//       'discountInt': discount.isNotEmpty ? discount : '0',
//       'rate': rate.isNotEmpty ? rate : '0',
//       'amount': amount.isNotEmpty ? amount : '0',
//     };
//   }
// }

// class AddBills extends StatefulWidget {
//   final String? billId;
//   final Map<String, dynamic>? billData;
//   final bool showAppBar;

//   const AddBills({
//     super.key,
//     this.billId,
//     this.billData,
//     this.showAppBar = false,
//   });

//   @override
//   State<AddBills> createState() => _AddBillsState();
// }

// class _AddBillsState extends State<AddBills> {
//   final _formKey = GlobalKey<FormState>();
//   int _selectedFormat = 1;
//   final _billNoController = TextEditingController();
//   final _lrNoController = TextEditingController();
//   final _dateController = TextEditingController();
//   final _partyController = TextEditingController();
//   final _billFormatController = TextEditingController();

//   final _clientNameController = TextEditingController();
//   final _clientGstinController = TextEditingController();
//   final _clientAdressController = TextEditingController();
//   final _clientCityController = TextEditingController();
//   final _clientPinController = TextEditingController();
//   final _clientStateController = TextEditingController();
//   final _clientCPSController = TextEditingController();


//   final _discountAllController = TextEditingController(text: '0');
//   final _discountedAmountController = TextEditingController();
//   final _totalController = TextEditingController(text: '0');
//   final _sgstController = TextEditingController(text: '2.5');
//   final _sgstAmountController = TextEditingController();
//   final _cgstAmountController = TextEditingController();
//   final _igstAmountController = TextEditingController();
//   final _cgstController = TextEditingController(text: '2.5');
//   final _igstController = TextEditingController(text: '0');
//   final _roundoffController = TextEditingController(text: '0.00');
//   final _grandTotalController = TextEditingController(text: '0');
//   final _taxableAmountController = TextEditingController(text: '0');
  

//   Future<String> _callGeminiForText(
//     String prompt, {
//     Uint8List? inlineData,
//     String mimeType = 'image/png',
//     int maxRetries = 3,
//   }) async {
//     String? lastError;

//     for (int attempt = 0; attempt < maxRetries; attempt++) {
//       try {
//         final apiKey = ApiKeyManager().getNextKey();
//         final model = ModelManager().getNextModel();

//         final parts = <Map<String, dynamic>>[
//           {'text': prompt},
//           if (inlineData != null)
//             {
//               'inlineData': {
//                 'mimeType': mimeType,
//                 'data': base64Encode(inlineData),
//               }
//             },
//         ];

//         final response = await http
//             .post(
//               Uri.parse(
//                   'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
//               headers: {'Content-Type': 'application/json'},
//               body: jsonEncode({
//                 'contents': [
//                   {
//                     'parts': parts,
//                   }
//                 ],
//                 'generationConfig': {
//                   'temperature': 0,
//                   'topP': 1,
//                   'topK': 1,
//                   'maxOutputTokens': 8192,
//                 },
//               }),
//             )
//             .timeout(const Duration(seconds: 60));

//         if (response.statusCode == 200) {
//           final data = jsonDecode(response.body);
//           final candidates = data['candidates'] as List<dynamic>?;
//           if (candidates == null || candidates.isEmpty) {
//             return '';
//           }

//           final candidate = candidates.first as Map<String, dynamic>;
//           final content = candidate['content'] as Map<String, dynamic>?;
//           final responseParts = content?['parts'] as List<dynamic>?;
//           final text = responseParts
//                   ?.map((part) => (part as Map<String, dynamic>)['text'] as String? ?? '')
//                   .join('\n')
//                   .trim() ??
//               '';

//           if (text.isNotEmpty) {
//             ApiKeyManager().resetExhausted();
//             return text;
//           }
//           return '';
//         }

//         if (response.statusCode == 429) {
//           ApiKeyManager().markExhausted(apiKey);
//           ModelManager().markExhausted(model);
//           await Future.delayed(const Duration(seconds: 2));
//           lastError = '429 quota exceeded';
//           continue;
//         }

//         if (response.statusCode == 400) {
//           ModelManager().markExhausted(model);
//           lastError = '400 bad request';
//           continue;
//         }

//         if (response.statusCode == 401 || response.statusCode == 403) {
//           ApiKeyManager().markExhausted(apiKey);
//           lastError = '${response.statusCode} auth failure';
//           continue;
//         }

//         lastError = 'Unexpected status ${response.statusCode}';
//       } catch (e) {
//         lastError = e.toString();
//       }
//     }

//     debugPrint('Gemini text extraction failed: $lastError');
//     return '';
//   }

//   String _selectedParentFolder = 'Uncategorized';
//   String _selectedVoucherType = 'Sales';
//   // Add these variables to state class
//   File? _selectedPdf;
//   bool _isProcessingPdf = false;
//   bool _isGeneratingPdf = false;

//   final List<String> voucherTypes = [
//     'Sales',
//     'Purchase',
//     'Credit Note',
//     'Debit Note',
//     'Journal',
//     'Contra',
//   ];

//   bool get isEditMode => widget.billId != null;
//   bool _isLoadingClients = true;
//   TextEditingController? _autocompleteController;
//   Uint8List? logoData;
//   MemoryImage? logoImage;

//   Future<void> _loadLogo() async {
//     try {
//       final data = await rootBundle.load('assets/AksharBill.png');
//       final bytes = data.buffer.asUint8List();
//       setState(() {
//         logoData = bytes;
//         logoImage = MemoryImage(bytes);
//       });
//     } catch (e) {
//       debugPrint(' Error loading logo: $e');
//     }
//   }

//   List<Map<String, dynamic>> _ledgers = [];
//   List<Product> products = [];
//   TextEditingController? _demoController;




//   @override
//   void initState() {
//     super.initState();
//     _loadLogo();

//     // Default date
//     _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
// _demoController = TextEditingController();
//     // Start with few rows like tally
//     products = [Product()];
//     _setupProductListeners(products[0]);

//     _discountAllController.addListener(_calculateTotal);
//     _sgstController.addListener(_calculateGrandTotal);
//     _cgstController.addListener(_calculateGrandTotal);
//     _igstController.addListener(_calculateGrandTotal);

//     _loadLedgers();

//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (isEditMode && widget.billData != null) {
//         _loadBillData(widget.billData!);
//       } else {
//         _getNextBillNumber();
//       }
//     });
//   }

//   static String _numberToWords(int number) {
//     if (number == 0) return 'Zero';

//     const units = [
//       '',
//       'One',
//       'Two',
//       'Three',
//       'Four',
//       'Five',
//       'Six',
//       'Seven',
//       'Eight',
//       'Nine'
//     ];
//     const teens = [
//       'Ten',
//       'Eleven',
//       'Twelve',
//       'Thirteen',
//       'Fourteen',
//       'Fifteen',
//       'Sixteen',
//       'Seventeen',
//       'Eighteen',
//       'Nineteen'
//     ];
//     const tens = [
//       '',
//       '',
//       'Twenty',
//       'Thirty',
//       'Forty',
//       'Fifty',
//       'Sixty',
//       'Seventy',
//       'Eighty',
//       'Ninety'
//     ];

//     String words = '';

//     if (number >= 10000000) {
//       words += '${_numberToWords(number ~/ 10000000)} Crore ';
//       number %= 10000000;
//     }
//     if (number >= 100000) {
//       words += '${_numberToWords(number ~/ 100000)} Lakh ';
//       number %= 100000;
//     }
//     if (number >= 1000) {
//       words += '${_numberToWords(number ~/ 1000)} Thousand ';
//       number %= 1000;
//     }
//     if (number >= 100) {
//       words += '${_numberToWords(number ~/ 100)} Hundred ';
//       number %= 100;
//     }
//     if (number >= 20) {
//       words += '${tens[number ~/ 10]} ';
//       number %= 10;
//     }
//     if (number >= 10) {
//       words += '${teens[number - 10]} ';
//       number = 0;
//     }
//     if (number > 0) {
//       words += '${units[number]} ';
//     }

//     return words.trim();
//   }

//   static String convertToWords(String amount) {
//     double num = double.tryParse(amount) ?? 0;
//     int rupees = num.floor();
//     int paise = ((num - rupees) * 100).round();

//     String words = '${_numberToWords(rupees)} Rupees';
//     if (paise > 0) {
//       words += ' and ${_numberToWords(paise)} Paise';
//     }
//     words += ' Only';
//     return words;
//   }

//   static String formatCityPinState({
//     String city = '',
//     String pin = '',
//     String state = '',
//   }) {
//     final cityPin = city.isNotEmpty && pin.isNotEmpty ? '$city-$pin' : '';
//     final formatted = cityPin.isNotEmpty && state.isNotEmpty
//         ? '$cityPin, $state'
//         : cityPin.isNotEmpty
//             ? cityPin
//             : state;
//     return formatted.trim();
//   }

//   Future<void> _loadLedgers() async {
//     try {
//       final snapshot =
//           await FirebaseFirestore.instance.collection('ledgers').get();

//       setState(() {
//         _ledgers = snapshot.docs.map((doc) {
//           final data = doc.data();

//           return {
//             'name': data['name']?.toString() ?? 'Unknown',
//             'gstin': data['salesTaxNo']?.toString() ?? '',
//             'address': data['address']?.toString() ?? '',
//             'city': data['city']?.toString() ?? '',
//             'pin': data['pin']?.toString() ?? '',
//             'state': data['state']?.toString() ?? '',
//             'billFormat': data['billFormat'],
//             'parentFolder': data['parentFolder']?.toString() ?? 'Uncategorized',
//           };
//         }).toList()
//           ..sort((a, b) => (a['name'] ?? '')
//               .toString()
//               .toLowerCase()
//               .compareTo((b['name'] ?? '').toString().toLowerCase()));
//         _isLoadingClients = false;
//         debugPrint('ledgers loaded successfully!');
//       });
//     } catch (e) {
//       setState(() => _isLoadingClients = false);
//       if (!mounted) return;
//       CustomSnackBar.show(
//         context,
//         message: 'Ledgers couldn' 'nt be loaded!',
//         type: SnackBarType.error,
//       );
//     }
//   }

//   Future<Map<String, dynamic>> callGeminiApi(
//     String prompt, {
//     int maxRetries = 5,
//   }) async {
//     String? lastError;
//     for (int attempt = 0; attempt < maxRetries; attempt++) {
//       try {
//         String apiKey = ApiKeyManager().getNextKey();
//         final url = Uri.parse(
//             'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey');

//         final response = await http.post(
//           url,
//           headers: {'Content-Type': 'application/json'},
//           body: jsonEncode({
//             'contents': [
//               {
//                 'parts': [
//                   {'text': prompt}
//                 ]
//               }
//             ],
//           }),
//         );

//         if (response.statusCode == 429) {
//           // Parse retry delay from response if available [page:0]
//           final body = jsonDecode(response.body);
//           if (body['error']?['details']?[2]?['retryDelay'] != null) {
//             String delayStr =
//                 body['error']['details'][2]['retryDelay']; // e.g., "33s"
//             int delaySeconds =
//                 int.parse(delayStr.replaceAll(RegExp(r'[^0-9]'), ''));
//             await Future.delayed(Duration(seconds: delaySeconds));
//           }
//           ApiKeyManager().markExhausted(apiKey);
//           lastError = '429 quota exceeded for key';
//           continue;
//         }

//         if (response.statusCode == 200) {
//           ApiKeyManager().resetExhausted(); // Success, reset if needed
//           return jsonDecode(response.body);
//         }
//         throw Exception('API error: ${response.statusCode}');
//       } catch (e) {
//         lastError = e.toString();
//       }
//     }
//     throw Exception('Max retries exceeded: $lastError');
//   }

//   void _setupProductListeners(Product product) {
//     product.rateController.addListener(() => _calculateAmount(product));
//     product.discountIntController.addListener(() => _calculateAmount(product));
//     product.qtyController.addListener(() => _calculateAmount(product));

//     //  Add listener to Amount field to detect Enter key
//     product.amountController.addListener(() {
//       // Check if this is the last product row
//       final isLastRow = products.indexOf(product) == products.length - 1;

//       // If user is on the last row and has entered data, add new row
//       if (isLastRow && product.descriptionController.text.isNotEmpty) {
//         _addNewProductRow();
//       }
//     });
//   }

// //  Add new product row dynamically
//   void _addNewProductRow() {
//     setState(() {
//       final newProduct = Product();
//       products.add(newProduct);
//       _setupProductListeners(newProduct);
//     });
//   }

// // (removed unused _removeEmptyRows helper)

//   void _calculateAmount(Product product) {
//     final rate = double.tryParse(product.rateController.text) ?? 0;

//     final discountedPercent =
//         double.tryParse(product.discountIntController.text) ?? 0;
//     final qty = double.tryParse(product.qtyController.text) ?? 0;
//     final amount = (rate * qty);
//     final discountedPAmount = amount - ((amount * discountedPercent) / 100);

//     product.amountController.text = discountedPAmount.toStringAsFixed(2);

//     _calculateTotal();
//   }

//   void _calculateTotal() {
//     double totalAmount = 0;
//     for (final p in products) {
//       totalAmount += double.tryParse(p.amountController.text) ?? 0;
//     }

//     final total = totalAmount;
//     _totalController.text = total.toStringAsFixed(2);
//     _calculateGrandTotal();
//   }

//   void _calculateGrandTotal() {
//     final total = double.tryParse(_totalController.text) ?? 0;
//     final discount = double.tryParse(_discountAllController.text) ?? 0;

//     final discountedAllAmount = (discount / 100) * total;
//     _discountedAmountController.text = discountedAllAmount.toStringAsFixed(2);
  
//     final sgst = double.tryParse(_sgstController.text) ?? 0;
//     final cgst = double.tryParse(_cgstController.text) ?? 0;
//     final igst = double.tryParse(_igstController.text) ?? 0;
//     final discountedTotal = total - discountedAllAmount;
//     _taxableAmountController.text = discountedTotal.toStringAsFixed(2);
//     final sgstAmount = (sgst / 100) * discountedTotal;
//     final cgstAmount = (cgst / 100) * discountedTotal;
//     final igstAmount = (igst / 100) * discountedTotal;
//     final grandTotal = discountedTotal +
//         (sgst / 100) * discountedTotal +
//         (cgst / 100) * discountedTotal +
//         (igst / 100) * discountedTotal;

//     final rounded = grandTotal.roundToDouble();
//     final roundOff = rounded - grandTotal;
//     _sgstAmountController.text = sgstAmount.toStringAsFixed(2);
//     _cgstAmountController.text = cgstAmount.toStringAsFixed(2);
//     _igstAmountController.text = igstAmount.toStringAsFixed(2);
//     _grandTotalController.text = rounded.toStringAsFixed(2);
//     _roundoffController.text = _formatRoundoff(roundOff);
//   }

//   Future<void> _selectDate() async {
//     final picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime(2000),
//       lastDate: DateTime(2101),
//     );
//     if (picked != null) {
//       setState(() {
//         _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
//       });
//     }
//   }

//   void _loadBillData(Map<String, dynamic> data) {
//     debugPrint(
//         'SAVED DATA city="${data['clientCity']}" (${data['clientCity'].runtimeType})');
//     debugPrint('PIN="${data['clientPin']}" (${data['clientPin'].runtimeType})');

//     _billNoController.text = (data['billNo'] ?? '').toString();
//     _lrNoController.text = (data['lrNo'] ?? '').toString();
//     _dateController.text = (data['date'] ?? '').toString();
//     _partyController.text = (data['party'] ?? '').toString();
//     _selectedFormat = data['billFormat'] ?? 1;

//     _clientNameController.text = (data['clientName'] ??
//             data['partyName'] ??
//             data['ledgerName'] ??
//             data['name'] ??
//             '')
//         .toString();

//     _clientGstinController.text = (data['clientGstin'] ?? '').toString();
//     _clientAdressController.text = (data['clientAddress'] ?? '').toString();
//     _clientCityController.text = (data['clientCity'] ?? '').toString();
//     _clientPinController.text = (data['clientPin'] ?? '').toString();
//     _clientStateController.text = (data['clientState'] ?? '').toString();

//     _clientCPSController.text = formatCityPinState(
//       city: (data['clientCity'] ?? '').toString(),
//       pin: (data['clientPin'] ?? '').toString(),
//       state: (data['clientState'] ?? '').toString(),
//     );

//     _selectedVoucherType = (data['voucherType'] ?? 'Sales').toString();
//     _selectedParentFolder =
//         (data['parentFolder'] ?? 'Uncategorized').toString();

//     _discountAllController.text = (data['discount'] ?? '0').toString();
//     _discountedAmountController.text =
//         (data['discountAmount'] ?? '0').toString();
//         _taxableAmountController.text = (data['taxableAmount'] ?? '0').toString();
//     _sgstAmountController.text = (data['sgstAmount'] ?? '2.5').toString();
//     _cgstAmountController.text = (data['cgstAmount'] ?? '2.5').toString();
//     _igstAmountController.text = (data['igstAmount'] ?? '2.5').toString();
//     _sgstController.text = (data['sgst'] ?? '2.5').toString();
//     _cgstController.text = (data['cgst'] ?? '2.5').toString();
//     _igstController.text = (data['igst'] ?? '0').toString();

//     _totalController.text = (data['total'] ?? '0').toString();
//     final roundoffValue = double.tryParse((data['roundOff'] ?? '0').toString()) ?? 0;
//     _roundoffController.text = _formatRoundoff(roundoffValue);
//     _grandTotalController.text = (data['grandTotal'] ?? '0').toString();

//     // Products
//     // Products
//     for (final p in products) {
//       p.dispose();
//     }
//     products = [];

//     final list = data['products'];
//     if (list is List) {
//       for (final productData in list) {
//         final p = Product();
//         p.descriptionController.text =
//             (productData['description'] ?? '').toString();
//         p.hsnController.text = (productData['hsn'] ?? '').toString();
//         p.qtyController.text = (productData['qty'] ?? '0').toString();
//         p.boxController.text = (productData['box'] ?? '').toString();
//         p.rateController.text = (productData['rate'] ?? '0').toString();
//         p.discountIntController.text =
//             (productData['discountInt'] ?? '0').toString();
//         p.amountController.text = (productData['amount'] ?? '0').toString();
//         products.add(p);
//         _setupProductListeners(p);
//       }
//     }

// //  Ensure at least 1 empty row at the end
//     if (products.isEmpty ||
//         products.last.descriptionController.text.isNotEmpty) {
//       final p = Product();
//       products.add(p);
//       _setupProductListeners(p);
//     }

//     //  Just trigger UI update and total recalculation
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _calculateTotal(); // Recalculate totals based on loaded amounts
//       if (mounted) setState(() {});
//     });
//   }

//   //  CHECK FOR DUPLICATE BILL NUMBER
//   Future<bool> _isDuplicateBillNumber(String billNo) async {
//     try {
//       final snapshot = await FirebaseFirestore.instance
//           .collection('bills')
//           .where('billNo', isEqualTo: billNo)
//           .get();

//       // If in edit mode, exclude the current bill from duplicate check
//       if (isEditMode && widget.billId != null) {
//         final filteredDocs =
//             snapshot.docs.where((doc) => doc.id != widget.billId).toList();
//         return filteredDocs.isNotEmpty;
//       }

//       return snapshot.docs.isNotEmpty;
//     } catch (e) {
//       debugPrint(' Error checking duplicate bill: $e');
//       return false;
//     }
//   }

//   Future<void> _generateBill() async {
//     final formState = _formKey.currentState;
//     debugPrint('🚀 generateBill() STARTED');

//     debugPrint('Form state: $formState');

//     if (formState == null || !formState.validate()) {
//       debugPrint(' Validation failed');
//       CustomSnackBar.show(
//         context,
//         message: 'Please fill required fields',
//         type: SnackBarType.error,
//       );

//       return;
//     }
//     debugPrint(' Validation passed');

//     //  CHECK FOR DUPLICATE BILL NUMBER
//     final isDuplicate = await _isDuplicateBillNumber(_billNoController.text);
//     if (isDuplicate) {
//       if (mounted) {
//         CustomSnackBar.show(
//           context,
//           message:
//               'Bill number ${_billNoController.text} already exists! Please use a different number.',
//           type: SnackBarType.error,
//         );
//       }
//       return;
//     }

//     final nonEmptyProducts = products
//         .where(
//           (p) =>
//               p.descriptionController.text.trim().isNotEmpty ||
//               p.qtyController.text.trim().isNotEmpty ||
//               p.discountIntController.text.trim().isNotEmpty ||
//               p.rateController.text.trim().isNotEmpty,
//         )
//         .toList();

//     final productList = nonEmptyProducts.map((p) => p.toMap()).toList();
//     setState(() => _isGeneratingPdf = true);

//     try {
//       await PdfGenerator.generateAndOpenPdf(
//         billNo: _billNoController.text,
//         lrNo: _lrNoController.text,
//         date: _dateController.text,
//         party: _partyController.text,
//         context: context,
//         clientName: _clientNameController.text,
//         clientGstin: _clientGstinController.text,
//         clientAddress: _clientAdressController.text,
//         clientCity: _clientCityController.text,
//         clientCPS: _clientCPSController.text,
//         clientPin: _clientPinController.text,
//         clientState: _clientStateController.text,
//         billFormat: _selectedFormat,
//         voucherType: _selectedVoucherType,
//         parentFolder: _selectedParentFolder.isEmpty
//             ? 'Uncategorized'
//             : _selectedParentFolder,
//         products: productList,
//         discount: _discountAllController.text,
//         discountAmount: _discountedAmountController.text,
//         taxableAmount: _taxableAmountController.text,
//         total: _totalController.text,
//         sgstAmount: _sgstAmountController.text,
//         cgstAmount: _cgstAmountController.text,
//         igstAmount: _igstAmountController.text,
//         sgst: _sgstController.text,
//         cgst: _cgstController.text,
//         igst: _igstController.text,
//         roundOff: _roundoffController.text,
//         grandTotal: _grandTotalController.text,
//         existingBillId: widget.billId,
//         receiptStatus: 'Unpaid',
//       );

//       if (!mounted) return;

//       if (mounted) {
//         setState(() => _isGeneratingPdf = false);

//         CustomSnackBar.show(
//           context,
//           message: isEditMode
//               ? 'Voucher updated successfully!'
//               : 'Voucher created successfully!',
//           type: SnackBarType.success,
//         );
//       }

//       //  CLEAR FORM AFTER SUCCESSFUL GENERATION
//       if (!isEditMode) {
//         _clearForm();
//       }
//     } catch (e) {
//       if (mounted) {
//         debugPrint('Bill error: $e'); // For logs
//         if (mounted) setState(() => _isGeneratingPdf = false);
//         CustomSnackBar.show(
//           context,
//           message: 'Error $e',
//           type: SnackBarType.error,
//         );
//       }
//     }
//   }

//   Widget _ledgerAutocomplete() {
//     final isMobile = MediaQuery.of(context).size.width <= 600;
//     if (_isLoadingClients) {
//       return Center(
//           child: Padding(
//           padding:isMobile ? const EdgeInsets.all(3) : const EdgeInsets.all(8),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               if(!isMobile)
//               ShimmerCircle(size: 28),
//                if(!isMobile)
//               const SizedBox(width: 8),
//                if(!isMobile)
//               SizedBox(
//                 width: 160,
//                 child: ShimmerSkeleton.rect(height: 12),
//               ),
//             ],
//           ),
//         ),
//       );
//     }

//     return Autocomplete<Map<String, dynamic>>(
//       optionsBuilder: (TextEditingValue v) {
//         if (v.text.isEmpty) return const Iterable.empty();
//         final q = v.text.toLowerCase();
//         return _ledgers.where(
//           (l) => (l['name'] ?? '').toString().toLowerCase().contains(q),
//         );
//       },
//       displayStringForOption: (o) => (o['name'] ?? '').toString(),
//       fieldViewBuilder:
//           (context, textEditingController, focusNode, onFieldSubmitted) {
//         //  Store reference to the autocomplete controller
//         _autocompleteController = textEditingController;

//         //  In edit mode, pre-fill the autocomplete field
//         if (isEditMode && _clientNameController.text.isNotEmpty) {
//           textEditingController.text = _clientNameController.text;
//         }

//         //  Sync changes back to main controller
//         textEditingController.addListener(() {
//           _clientNameController.text = textEditingController.text;
//         });

//         return TextFormField(
//           controller:
//               textEditingController, //  Always use the autocomplete controller
//           focusNode: focusNode,
//           readOnly: false, //  MUST be false to allow typing
//           style: TextStyle(
//               fontSize:
//                   FontWidget.getNameSize(_clientNameController.text, 9, 9),fontWeight: FontWeight.bold),
//           decoration: const InputDecoration(
//             border: InputBorder.none,
//             isDense: true,
//             contentPadding: EdgeInsets.zero,
//             // hintText: 'Type to search...', //  Added hint
//           ),
//           validator: (v) =>
//               (v?.trim().isEmpty ?? true) ? 'Enter Party A/c Name' : null,
//         );
//       },
//       onSelected: (selection) {
//         setState(() {
//           _clientNameController.text = (selection['name'] ?? '').toString();
//           _clientGstinController.text = (selection['gstin'] ?? '').toString();
//           _clientAdressController.text =
//               (selection['address'] ?? '').toString();
//           _clientCityController.text = (selection['city'] ?? '').toString();
//           _clientPinController.text = (selection['pin'] ?? '').toString();
//           _clientStateController.text = (selection['state'] ?? '').toString();

//           _clientCPSController.text = formatCityPinState(
//             city: selection['city'] ?? '',
//             pin: selection['pin'] ?? '',
//             state: selection['state'] ?? '',
//           );
//           _clientPinController.text = (selection['pin'] ?? '').toString();
//           _clientStateController.text = (selection['state'] ?? '').toString();

//           final pf = selection['parentFolder'];
//           _selectedParentFolder = (pf != null &&
//                   pf.toString().trim().isNotEmpty &&
//                   pf.toString() != 'null')
//               ? pf.toString()
//               : 'Uncategorized';
//         });
//       },
//     );
//   }

//   Widget _partyAutocomplete() {
//     final isMobile = MediaQuery.of(context).size.width <= 600;
//     if (_isLoadingClients && !isMobile) {
//       return Center(
//         child: Padding(
//           padding: EdgeInsets.all(8),
//           child: JumpingDots(
//             color: const Color.fromARGB(145, 158, 158, 158),
//             numberOfDots: 4,
//           ),
//         ),
//       );
//     }

//     return Autocomplete<Map<String, dynamic>>(
//       optionsBuilder: (TextEditingValue v) {
//         if (v.text.isEmpty) return const Iterable.empty();
//         final q = v.text.toLowerCase();
//         return _ledgers.where(
//            (l) => ((l['name'] ?? '').toString().toLowerCase().contains(q) && (l['parentFolder']?? '').toString() == 'Sundry Creditors'),
//         );
//       },
//       displayStringForOption: (o) => (o['name'] ?? '').toString(),
//       fieldViewBuilder:
//           (context, textEditingController, focusNode, onFieldSubmitted) {
//         //  Store reference to the autocomplete controller
//         _autocompleteController = textEditingController;

//         //  In edit mode, pre-fill the autocomplete field
//         if (isEditMode && _partyController.text.isNotEmpty) {
//           textEditingController.text = _partyController.text;
//         }

//         //  Sync changes back to main controller
//         textEditingController.addListener(() {
//           _partyController.text = textEditingController.text;
//         });

//         return TextFormField(
//           controller: textEditingController,
//           focusNode: focusNode,
//           readOnly: false,
//           style: TextStyle(
//               fontSize:
//                   FontWidget.getNameSize(_clientNameController.text,8, 9)),
//           decoration: const InputDecoration(
//             border: InputBorder.none,
//             isDense: true,
//             contentPadding: EdgeInsets.zero,
//             // hintText: 'Type to search...', //  Added hint
//           ),
//         );
//       },
//       onSelected: (selection) {
//         debugPrint('FULL selection: ${selection.toString()}');
//         debugPrint('Available keys: ${selection.keys.toList()}');
//         setState(() {
//           _partyController.text = (selection['name'] ?? '').toString();
//           final dynamic rawFormat = selection['billFormat'];
//           debugPrint('rawFormat: $rawFormat | type: ${rawFormat.runtimeType}');
//           int format = 1;
//           if (rawFormat is int || rawFormat is Int64) {
//             //  int64 support
//             format = rawFormat.toInt();
//           } else if (rawFormat is String) {
//             format = int.tryParse(rawFormat) ?? 1;
//           }
//           _selectedFormat = format;

//           debugPrint(
//               'rawFormat: $rawFormat | type: ${rawFormat.runtimeType} | final format: $format');

//           final pf = selection['parentFolder'];
//           _selectedParentFolder = (pf != null &&
//                   pf.toString().trim().isNotEmpty &&
//                   pf.toString() != 'null')
//               ? pf.toString()
//               : 'Uncategorized';
//         });
//       },
//     );
//   }

//   @override
//   void dispose() {
//      _demoController?.dispose();
//     _billNoController.dispose();
//     _partyController.dispose();
//     _lrNoController.dispose();
//     _dateController.dispose();
//     _clientNameController.dispose();
//     _clientGstinController.dispose();
//     _clientAdressController.dispose();
//     _clientCityController.dispose();
//     _clientCPSController.dispose();
//     _clientPinController.dispose();
//     _clientStateController.dispose();
//     _discountAllController.dispose();
//     _taxableAmountController.dispose();
//     _discountedAmountController.dispose();
//     _totalController.dispose();
//     _sgstAmountController.dispose();
//     _cgstAmountController.dispose();
//     _igstAmountController.dispose();
//     _sgstController.dispose();
//     _cgstController.dispose();
//     _igstController.dispose();
//     _roundoffController.dispose();
//     _grandTotalController.dispose();
//     // OCR TextRecognizer removed in favor of syncfusion parser

//     for (final p in products) {
//       p.dispose();
//     }
//     super.dispose();
//   }

//   // Show dialog to select between local or Firebase PDFs
//   Future<void> _importFromPdf() async {
//     if (_isProcessingPdf) return;

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Import PDF'),
//         content: const Text('Choose PDF source:'),
//         actions: [
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context);
//               _importFromLocalFile();
//             },
//             child: const Text('Local File'),
//           ),
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context);
//               _importFromFirebase();
//             },
//             child: const Text('Cloud Storage'),
//           ),
//         ],
//       ),
//     );
//   }

//   /// Import PDF/Image from local device (supports PDF, JPG, PNG, etc.)
//   Future<void> _importFromLocalFile() async {
//     if (_isProcessingPdf) return;

//     setState(() => _isProcessingPdf = true);

//     try {
//       FilePickerResult? result = await FilePicker.platform.pickFiles(
//         type: FileType.custom,
//         allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'bmp', 'gif'],
//       );

//       if (result != null && result.files.single.path != null) {
//         final filePath = result.files.single.path!;
//         final fileExtension = filePath.split('.').last.toLowerCase();
//         _selectedPdf = File(filePath);

//         //  FIX: Properly dispose before clearing
//         for (final p in products) {
//           p.dispose();
//         }
//         products.clear();

//         debugPrint('🧹 Cleared existing products');
//         debugPrint('📄 File type: $fileExtension');

//         // Extract data from file (PDF or Image)
//         final extraction = await _extractFromAnyFile(_selectedPdf!, fileExtension);
//         final extractedProductsList =
//             extraction['products'] as List<dynamic>? ?? [];
//         final discountPercent = extraction['discountInt'] as String? ?? '0';
//         final discountAllPercent = extraction['discount'] as String? ?? '0';

//         //  Convert List<dynamic> to List<Map<String, String>>
//         final List<Map<String, String>> extractedProducts =
//             extractedProductsList
//                 .map((item) =>
//                     Map<String, String>.from(item as Map<dynamic, dynamic>))
//                 .toList();

//         debugPrint('📦 Extracted ${extractedProducts.length} products');
//         debugPrint('💰 Extracted discount: $discountPercent%');
//         debugPrint('💰 Extracted discount: $discountAllPercent%');

//         if (extractedProducts.isEmpty) {
//           //  FIX: Add empty product if nothing extracted
//           final emptyProduct = Product();
//           products.add(emptyProduct);
//           _setupProductListeners(emptyProduct);

//           setState(() => _isProcessingPdf = false);
 
//           CustomSnackBar.show(
//             context,
//             message: 'No Products Found in PDF',
//             type: SnackBarType.warning,
//           );
//           return;
//         }

//         // Populate form
//         for (final productData in extractedProducts) {
//           final product = Product();
//           product.descriptionController.text = productData['description'] ?? '';
//           product.hsnController.text = productData['hsn'] ?? '';
//           product.qtyController.text = productData['qty'] ?? '0';
//           product.boxController.text = productData['box'] ?? '';
//           product.rateController.text = productData['rate'] ?? '0';
//           product.discountIntController.text = productData['discountInt']?? '0';
//           product.amountController.text = productData['amount'] ?? '0';

//           products.add(product);
//           _setupProductListeners(product);
//           _calculateAmount(product);
//         }

//         // Add empty row at end
//         if (products.isEmpty ||
//             products.last.descriptionController.text.isNotEmpty) {
//           final emptyProduct = Product();
//           products.add(emptyProduct);
//           _setupProductListeners(emptyProduct);
//         }

//         // Apply discount from PDF
//         if (discountAllPercent != '0' && discountAllPercent.isNotEmpty) {
//           _discountAllController.text = discountAllPercent;
//           debugPrint(' Applied discount: $discountAllPercent%');
//         }

//         debugPrint(' Total products after import: ${products.length}');

//         //  FIX: Call setState BEFORE showing snackbar
//         setState(() => _isProcessingPdf = false);

//         if (mounted) {
//           Future.delayed(Duration(milliseconds: 1500), () {});
//         }
//       } else {
//         setState(() => _isProcessingPdf = false);
//       }
//     } catch (e, stackTrace) {
//       debugPrint(' Import error: $e');
//       debugPrint(' Stack trace: $stackTrace');

//       setState(() => _isProcessingPdf = false);

//       CustomSnackBar.show(context,
//           message: 'Import failed: ${e.toString()}', type: SnackBarType.error);
//     }
//   }

//   /// Import PDF from Firebase Cloud
//   Future<void> _importFromFirebase() async {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Loading Firebase PDFs...'),
//         content: SizedBox(
//           height: 100,
//           child: Center(
//             child: JumpingDots(
//               color: Color.fromARGB(145, 92, 92, 92),
//               numberOfDots: 4,
//             ),
//           ),
//         ),
//       ),
//     );

//     try {
//       // Fetch all scanned PDFs from Firestore
//       final snapshot = await FirebaseFirestore.instance
//           .collection('scanned_pdfs')
//           .where('userId', isEqualTo: 'JxUwZWP2H6RsA64wQvxQPEpvW423')
//           .orderBy('timestamp', descending: true)
//           .get();

//       if (!mounted) return;
//       Navigator.pop(context); // Close loading dialog

//       if (snapshot.docs.isEmpty) {
//         CustomSnackBar.show(
//           context,
//           message: 'No scanned PDFs available in Firebase',
//           type: SnackBarType.warning,
//         );
//         return;
//       }

//       // Show list of available PDFs
//       if (!mounted) return;
//       showDialog(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: const Text('Select Scanned PDF'),
//           content: SizedBox(
//             width: double.maxFinite,
//             child: ListView.builder(
//               shrinkWrap: true,
//               itemCount: snapshot.docs.length,
//               itemBuilder: (context, index) {
//                 final doc = snapshot.docs[index];
//                 final data = doc.data();
//                 final uploadDate = data['uploadDate'] ?? 'Unknown';
//                 final pageCount = data['pageCount'] ?? 0;

//                 return ListTile(
//                   leading: const Icon(Icons.description),
//                   title: Text('PDF - $uploadDate'),
//                   subtitle: Text('$pageCount page(s)'),
//                   onTap: () {
//                     Navigator.pop(context);
//                     _processPdfFromFirebase(
//                       data['storageFolder'],
//                       data['filePrefix'],
//                       data['pageCount'],
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Cancel'),
//             ),
//           ],
//         ),
//       );
//     } catch (e) {
//       if (mounted) Navigator.pop(context);
//       debugPrint(' Firebase error: $e');
//       CustomSnackBar.show(
//         context,
//         message: 'Error fetching PDFs: $e',
//         type: SnackBarType.error,
//       );
//     }
//   }

//   /// Process PDF from Firebase by downloading and converting to PDF
//   Future<void> _processPdfFromFirebase(
//     String storageFolder,
//     String filePrefix,
//     int pageCount,
//   ) async {
//     if (!mounted) return;
//     setState(() => _isProcessingPdf = true);

//     try {
//       // Download PDF directly from Firebase Storage
//       final tempDir = Directory.systemTemp;
//       final tempPdfDir = Directory('${tempDir.path}/temp_pdf_scan');
//       if (!tempPdfDir.existsSync()) {
//         tempPdfDir.createSync(recursive: true);
//       }

//       // Download the uploaded PDF file
//       final fileName = '$filePrefix.pdf';
//       final storageRef =
//           FirebaseStorage.instance.ref().child('$storageFolder/$fileName');

//       final bytes = await storageRef.getData();

//       // Save downloaded PDF locally
//       _selectedPdf = File(
//           '${tempPdfDir.path}/downloaded_${DateTime.now().millisecondsSinceEpoch}.pdf');
//       await _selectedPdf!.writeAsBytes(bytes ?? []);

//       debugPrint(' Downloaded PDF from Firebase: $fileName');

//       //  FIX: Properly dispose before clearing
//       for (final p in products) {
//         p.dispose();
//       }
//       products.clear();

//       debugPrint('🧹 Cleared existing products');

//       // Extract data from file (now handles both PDF and scanned PDFs with OCR)
//       final extraction = await _extractProductsFromPdf(_selectedPdf!);
//       final extractedProductsList =
//           extraction['products'] as List<dynamic>? ?? [];
//       final discountPercent = extraction['discountInt'] as String? ?? '0' ;
//       final discountAllPercent = extraction['discount'] as String? ?? '0' ;

//       //  Convert List<dynamic> to List<Map<String, String>>
//       final List<Map<String, String>> extractedProducts = extractedProductsList
//           .map(
//               (item) => Map<String, String>.from(item as Map<dynamic, dynamic>))
//           .toList();

//       debugPrint('📦 Extracted ${extractedProducts.length} products');
//       debugPrint('💰 Extracted discount: $discountPercent%');

//       if (extractedProducts.isEmpty) {
//         final emptyProduct = Product();
//         products.add(emptyProduct);
//         _setupProductListeners(emptyProduct);

//         setState(() => _isProcessingPdf = false);
//         CustomSnackBar.show(
//           context,
//           message: 'No products found in PDF',
//           type: SnackBarType.warning,
//         );
//         return;
//       }

//       // Populate form
//       for (final productData in extractedProducts) {
//         final product = Product();
//         product.descriptionController.text = productData['description'] ?? '';
//         product.hsnController.text = productData['hsn'] ?? '';
//         product.qtyController.text = productData['qty'] ?? '0';
//         product.boxController.text = productData['box'] ?? '';
//         product.rateController.text = productData['rate'] ?? '0';
//          product.discountIntController.text = productData['discountInt']?? '0';
//         product.amountController.text = productData['amount'] ?? '0';

//         products.add(product);
//         _setupProductListeners(product);
//         _calculateAmount(product);
//       }

//       // Add empty row at end
//       if (products.isEmpty ||
//           products.last.descriptionController.text.isNotEmpty) {
//         final emptyProduct = Product();
//         products.add(emptyProduct);
//         _setupProductListeners(emptyProduct);
//       }

//       // Apply discount from PDF


//       debugPrint(' Total products after import: ${products.length}');

//       setState(() => _isProcessingPdf = false);

//       if (mounted) {
//         Future.delayed(const Duration(milliseconds: 1500), () {});
//       }

//       // Cleanup temp files
//       await tempPdfDir.delete(recursive: true);
//     } catch (e, stackTrace) {
//       debugPrint(' Firebase PDF processing error: $e');
//       debugPrint(' Stack trace: $stackTrace');

//       setState(() => _isProcessingPdf = false);

//       CustomSnackBar.show(
//         context,
//         message: 'Error processing PDF: $e',
//         type: SnackBarType.error,
//       );
//     }
//   }

//   // Future<String> _ocrPdfPages(Uint8List pdfBytes, int pageCount) async {
//   //   debugPrint('🔥 Using pdf_ocr v1.1.0 for Windows/desktop...');

//   //   try {
//   //     // Save bytes to temp file (required for v1.1.0 API)
//   //     final tempDir = await Directory.systemTemp.createTemp('pdf_ocr');
//   //     final tempPdf = File('${tempDir.path}/temp_invoice.pdf');
//   //     await tempPdf.writeAsBytes(pdfBytes);

//   //     // OCR entire PDF (all pages automatically)
//   //     final ocrText = await PdfOcrClient().extractPdfText(tempPdf.path);

//   //     // Cleanup
//   //     await tempPdf.delete();
//   //     final ocrTextSafe = ocrText ?? '';
//   //     debugPrint(' pdf_ocr extracted: ${ocrTextSafe.length} chars');

//   //     return ocrTextSafe.isEmpty ? '' : '\n--- OCR ALL PAGES ---\n$ocrTextSafe';
//   //   } catch (e) {
//   //     debugPrint(' pdf_ocr error: $e');
//   //     return '';
//   //   }
//   // }

//     /// OCR PDF pages using on-device Google ML Kit text recognizer as a fallback
//     // Future<String> _ocrPdfWithMlKit(File pdfFile) async {
//     //   try {
//     //     final doc = await pdf_render.PdfDocument.openFile(pdfFile.path);
//     //     final buffer = StringBuffer();
//     //     final tempDir = Directory.systemTemp;

//     //     final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

//     //     for (int i = 1; i <= doc.pageCount; i++) {
//     //       final page = await doc.getPage(i);

//     //       // Render page as image bytes
//     //       final pageImage = await page.render(
//     //         width: (page.width is int) ? page.width as int : (page.width?.toInt() ?? 0),
//     //         height: (page.height is int) ? page.height as int : (page.height?.toInt() ?? 0),
//     //       );

//     //       if (pageImage == null) {
//     //         try {
//     //           await page.dispose();
//     //         } catch (_) {}
//     //         continue;
//     //       }

//     //       // Convert rendered page to PNG bytes via ui.Image
//     //       try {
//     //         final uiImage = await pageImage.createImage();
//     //         final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
//     //         final imgBytes = byteData?.buffer.asUint8List() ?? Uint8List(0);

//     //         if (imgBytes.isEmpty) {
//     //           try {
//     //             uiImage.dispose();
//     //           } catch (_) {}
//     //           try {
//     //             await page.dispose();
//     //           } catch (_) {}
//     //           continue;
//     //         }

//     //         final tmpFile = File(
//     //             '${tempDir.path}/ocr_page_${DateTime.now().millisecondsSinceEpoch}_$i.png');
//     //         await tmpFile.writeAsBytes(imgBytes, flush: true);

//     //         final inputImage = InputImage.fromFilePath(tmpFile.path);
//     //         final recognized = await textRecognizer.processImage(inputImage);
//     //         buffer.writeln('\n--- OCR PAGE $i ---\n');
//     //         buffer.writeln(recognized.text);

//     //         // cleanup
//     //         try {
//     //           await tmpFile.delete();
//     //         } catch (_) {}
//     //         try {
//     //           uiImage.dispose();
//     //         } catch (_) {}
//     //         try {
//     //           await page.dispose();
//     //         } catch (_) {}
//     //       } catch (e) {
//     //         try {
//     //           await page.dispose();
//     //         } catch (_) {}
//     //         debugPrint('Image conversion error on page $i: $e');
//     //         continue;
//     //       }
//     //     }

//     //     await textRecognizer.close();
//     //     try {
//     //       await doc.dispose();
//     //     } catch (_) {}

//     //     return buffer.toString();
//     //   } catch (e) {
//     //     debugPrint('ML Kit OCR error: $e');
//     //     return '';
//     //   }
//     // }

// // Future<String> _ocrPdfStrong(File pdfFile) async {
// //   try {
// //     final doc = await pdf_render.PdfDocument.openFile(pdfFile.path);
// //     final buffer = StringBuffer();
// //     final tempDir = Directory.systemTemp;

// //     for (int i = 1; i <= doc.pageCount; i++) {
// //       final page = await doc.getPage(i);
// //       try {
// //         final pageImage = await page.render(
// //           width: 2480,
// //           height: (page.height?.toInt() ?? 3508),
// //           format: pdf_render.PdfPageImageFormat.png,
// //         );

// //         if (pageImage == null) {
// //           try {
// //             await page.dispose();
// //           } catch (_) {}
// //           continue;
// //         }

// //         final bytes = pageImage.bytes;
// //         if (bytes == null || bytes.isEmpty) {
// //           try {
// //             await page.dispose();
// //           } catch (_) {}
// //           continue;
// //         }

// //         final tmpFile = File('${tempDir.path}/ocr_page_${DateTime.now().millisecondsSinceEpoch}_$i.png');
// //         await tmpFile.writeAsBytes(bytes, flush: true);

// //         // On desktop try local tesseract CLI first
// //         if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
// //           try {
// //             final proc = await Process.start('tesseract', [tmpFile.path, 'stdout', '-l', 'eng']);
// //             final out = await proc.stdout.transform(const Utf8Decoder()).join();
// //             final err = await proc.stderr.transform(const Utf8Decoder()).join();
// //             final exit = await proc.exitCode;
// //             if (exit == 0 && out.trim().isNotEmpty) {
// //               buffer.writeln('\n--- OCR PAGE $i (tesseract) ---\n');
// //               buffer.writeln(out);
// //               try {
// //                 await tmpFile.delete();
// //               } catch (_) {}
// //               try {
// //                 await page.dispose();
// //               } catch (_) {}
// //               continue;
// //             } else {
// //               debugPrint('Tesseract returned exit $exit; err=$err');
// //             }
// //           } catch (e) {
// //             debugPrint('Tesseract call failed: $e');
// //           }
// //         }

// //         try {
// //           await tmpFile.delete();
// //         } catch (_) {}
// //         try {
// //           await page.dispose();
// //         } catch (_) {}
// //       } catch (e) {
// //         try {
// //           await page.dispose();
// //         } catch (_) {}
// //         debugPrint('Page render / OCR error on page $i: $e');
// //         continue;
// //       }
// //     }

// //     try {
// //       await doc.dispose();
// //     } catch (_) {}

// //     return buffer.toString();
// //   } catch (e) {
// //     debugPrint('Strong OCR error: $e');
// //     return '';
// //   }
// // }

// /// === UNIFIED EXTRACTION FOR PDF & IMAGE FILES ===
// /// Handles any file format (PDF, JPG, PNG, etc.) with proper fallbacks
//   Future<Map<String, dynamic>> _extractFromAnyFile(File file, String fileExtension) async {
//     debugPrint('🔄 Extracting from: $fileExtension');
    
//     try {
//       final isImage = ['jpg', 'jpeg', 'png', 'bmp', 'gif'].contains(fileExtension);
      
//       if (isImage) {
//         // For images: extract text using OCR
//         final ocrText = await _performOcrOnImage(file);
//         if (ocrText.isNotEmpty) {
//           debugPrint('✅ OCR extracted ${ocrText.length} chars from image');
//           // Try AI parsing on OCR text
//           return _parseExtractedText(ocrText);
//         } else {
//           debugPrint('⚠️ OCR returned empty text');
//           return {'products': [], 'discount': '0'};
//         }
//       } else {
//         // For PDFs: try text extraction first, then OCR if needed
//         return await _extractProductsFromPdf(file);
//       }
//     } catch (e) {
//       debugPrint('❌ Extraction error: $e');
//       return {'products': [], 'discount': '0'};
//     }
//   }

// /// === ROBUST OCR FOR IMAGES ===
// // Uses Gemini first, with Tesseract as a desktop fallback.
//   Future<String> _performOcrOnImage(File imageFile) async {
//     debugPrint('🖼️ Starting OCR on image...');

//     try {
//       debugPrint('🤖 Attempting Gemini OCR on image...');
//       final imageBytes = await imageFile.readAsBytes();
//       final geminiText = await _callGeminiForText(
//         'Extract all readable text from this document image. Preserve line breaks and reading order. Return text only.',
//         inlineData: imageBytes,
//         mimeType: 'image/png',
//       );
//       if (geminiText.isNotEmpty) {
//         debugPrint('✅ Gemini OCR successful: ${geminiText.length} chars');
//         return geminiText;
//       }
//     } catch (e) {
//       debugPrint('⚠️ Gemini OCR failed: $e');
//     }

//     try {
//       if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
//         debugPrint('🖨️ Attempting Tesseract OCR...');
//         final tesseractText = await _ocrWithTesseract(imageFile);
//         if (tesseractText.isNotEmpty) {
//           debugPrint('✅ Tesseract successful: ${tesseractText.length} chars');
//           return tesseractText;
//         }
//       }
//     } catch (e) {
//       debugPrint('⚠️ Tesseract failed: $e');
//     }

//     debugPrint('❌ All OCR methods failed');
//     return '';
//   }

//   Future<String> _ocrWithGeminiPdf(File pdfFile) async {
//     try {
//       final pdfBytes = await pdfFile.readAsBytes();
//       return _callGeminiForText(
//         'Extract all readable text from this scanned invoice PDF. Preserve line breaks, tables, item rows, quantities, rates, totals, and discount lines. Return text only.',
//         inlineData: pdfBytes,
//         mimeType: 'application/pdf',
//         maxRetries: 3,
//       );
//     } catch (e) {
//       debugPrint('⚠️ Gemini PDF OCR failed: $e');
//       return '';
//     }
//   }

// /// Tesseract OCR for Windows/Linux/macOS
//   Future<String> _ocrWithTesseract(File imageFile) async {
//     try {
//       debugPrint('🖥️ Attempting Tesseract OCR...');
//       final result = await Process.run('tesseract', [imageFile.path, 'stdout', '-l', 'eng']).timeout(const Duration(seconds: 30));
//       if (result.exitCode == 0) {
//         final text = result.stdout.toString().trim();
//         if (text.isNotEmpty) {
//           debugPrint('✅ Tesseract extracted: ${text.length} chars');
//           return text;
//         }
//       }
//       debugPrint('⚠️ Tesseract returned exit code: ${result.exitCode}');
//       return '';
//     } catch (e) {
//       debugPrint('⚠️ Tesseract not available or error: $e');
//       return '';
//     }
//   }

// /// Parse extracted text using AI (Gemini)
//   Future<Map<String, dynamic>> _parseExtractedText(String text) async {
//     try {
//       debugPrint('🤖 Parsing extracted text with AI...');
      
//       // Try up to 3 times with different models
//       for (int attempt = 0; attempt < 3; attempt++) {
//         try {
//           final apiKey = ApiKeyManager().getNextKey();
//           final model = ModelManager().getNextModel();
          
//           final response = await http.post(
//             Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
//             headers: {'Content-Type': 'application/json'},
//             body: jsonEncode({
//               'contents': [
//                 {
//                   'parts': [
//                     {
//                       'text': '''Extract products from this bill text and return valid JSON:
// Format: {"products":[{"description":"Item","hsn":"123","qty":"5","box":"","rate":"50","discountInt":"20","amount":"250"}],"discount": "10"}

// Text:
// $text'''
//                     }
//                   ]
//                 }
//               ],
//             }),
//           ).timeout(const Duration(seconds: 30));

//           if (response.statusCode == 200) {
//             final data = jsonDecode(response.body);
//             String text = data['candidates'][0]['content']['parts'][0]['text']
//                 .replaceAll('```json', '')
//                 .replaceAll('```', '')
//                 .trim();

//             final result = jsonDecode(text);
//             return {
//               'products': result['products'] ?? [],
//               'discount': result['discount'] ?? '0',
//             };
//           } else if (response.statusCode == 429) {
//             ModelManager().markExhausted(model);
//             await Future.delayed(const Duration(seconds: 3));
//             continue;
//           }
//         } catch (e) {
//           debugPrint('Parse attempt ${attempt + 1} failed: $e');
//         }
//       }
      
//       return {'products': [], 'discount': '0'};
//     } catch (e) {
//       debugPrint('Text parsing error: $e');
//       return {'products': [], 'discount': '0'};
//     }
//   }

// Future<Map<String, dynamic>> _extractProductsFromPdf(File pdfFile) async {
//   try {
//     // Extract text from PDF - ALL PAGES
//     final bytes = await pdfFile.readAsBytes();
//     final PdfDocument document = PdfDocument(inputBytes: bytes);
//     final PdfTextExtractor extractor = PdfTextExtractor(document);

//     //  Extract from ALL pages, not just first page
//     String pdfText = '';
//     final pageCount = document.pages.count;
//     debugPrint('📄 Total PDF pages: $pageCount');

//     for (int pageIndex = 0; pageIndex < pageCount; pageIndex++) {
//       try {
//         final pageText = extractor.extractText(startPageIndex: pageIndex);
//         pdfText += '\n--- PAGE ${pageIndex + 1} ---\n$pageText';
//         debugPrint(' Extracted text from page ${pageIndex + 1}');
//       } catch (e) {
//         debugPrint('⚠️ Error extracting page ${pageIndex + 1}: $e');
//       }
//     }

//     document.dispose();

//     debugPrint('📝 Total extracted text length: ${pdfText.length} chars');
//     debugPrint(
//         '📝 First 500 chars: ${pdfText.substring(0, pdfText.length > 500 ? 500 : pdfText.length)}');

//     // If text extraction returned very little or empty text, run Gemini OCR fallback for scanned PDFs
//     final cleaned = pdfText.replaceAll(RegExp(r"\s+"), '');
//     if (cleaned.length < 120) {
//       debugPrint('⚠️ PDF appears scanned (text too short) — attempting OCR fallback');
//       try {
//         final ocrText = await _ocrWithGeminiPdf(pdfFile);
//         if (ocrText.isNotEmpty) {
//           pdfText = '$pdfText\n--- OCR PDF ---\n$ocrText';
//           debugPrint('✅ Gemini OCR added ${ocrText.length} chars from scanned PDF');
//         } else {
//           debugPrint('⚠️ Gemini OCR returned empty text for scanned PDF');
//         }
//       } catch (e) {
//         debugPrint('OCR fallback error: $e');
//       }
//     }

//     Map<String, dynamic>? aiResult;
//     int maxRetries = 5;
//     String? lastError;
//     //  TRY AI FIRST (if you have API key) - with automatic model fallback
//     for (int attempt = 0; attempt < maxRetries; attempt++) {
//       try {
//         String apiKey = ApiKeyManager().getNextKey();
//         String model = ModelManager().getNextModel();
//         debugPrint('🔑 Using key index ${ApiKeyManager()._currentIndex - 1}');
//         debugPrint('🤖 Attempt ${attempt + 1}/$maxRetries with model: $model');

//         final response = await http.post(
//           Uri.parse(
//               'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
//           headers: {'Content-Type': 'application/json'},
//           body: jsonEncode({
//             'contents': [
//               {
//                 'parts': [
//                   {
//                     'text':
//                         '''Extract products and discount percentage from invoice. Return ONLY JSON object with two keys: "products" (array) and "discount" (string percentage number). No markdown.
// Format: {"products":[{"description":"Item","hsn":"123","qty":"5","box":"","rate":"50","discountInt":"20","igst":"5","%":"0","amount":"250"}],"discount": "10"}

// Invoice:
// $pdfText'''
//                   }
//                 ]
//               }
//             ],
//           }),
//         );

//         debugPrint('📡 API Response status: ${response.statusCode}');

//         if (response.statusCode == 200) {
//           final data = jsonDecode(response.body);
          
//           // Check if response contains valid data
//           if (data.containsKey('error')) {
//             debugPrint('🔴 API returned error: ${data['error']}');
//             lastError = 'API error: ${data['error']['message']}';
//             continue;
//           }
          
//           // Parse the response
//           if (data['candidates'] == null || data['candidates'].isEmpty) {
//             debugPrint('🔴 No candidates in response');
//             lastError = 'No candidates in API response';
//             continue;
//           }
          
//           String text = data['candidates'][0]['content']['parts'][0]['text']
//               .replaceAll('```json', '')
//               .replaceAll('```', '')
//               .trim();

//           debugPrint('📝 Gemini response text: ${text.substring(0, math.min(200, text.length))}...');
          
//           aiResult = jsonDecode(text);
//           final Map<String, dynamic> json = jsonDecode(text);
//           ApiKeyManager().resetExhausted();
//           debugPrint('✅ Successfully parsed Gemini response');
//           break; // Success, exit retry loop
//         } else if (response.statusCode == 429) {
//           // Handle quota exceeded - try next model first
//           debugPrint('🔴 429 Quota exceeded on model: $model');
//           debugPrint('📡 Response body: ${response.body}');
//           ModelManager().markExhausted(model);
          
//           try {
//             final body = jsonDecode(response.body);
//             final details = body['error']?['details'] as List?;
//             String delayStr = '30'; // Default 30s
//             if (details != null && details.length > 2) {
//               final retryInfo = details[2];
//               if (retryInfo?['retryDelay'] != null) {
//                 delayStr = retryInfo['retryDelay']
//                     .toString()
//                     .replaceAll(RegExp(r'[^0-9]'), '');
//               }
//             }
//             int delaySeconds = int.tryParse(delayStr) ?? 30;
//             debugPrint(
//                 '⏳ 429 detected, waiting ${delaySeconds}s before next attempt...');
//             await Future.delayed(Duration(seconds: delaySeconds));
//           } catch (_) {
//             await Future.delayed(Duration(seconds: 30));
//           }

//           ApiKeyManager().markExhausted(apiKey);
//           lastError = '429 quota exceeded';
//           continue; // Try next key or model
//         } else if (response.statusCode == 400) {
//           // Model not available - try next model
//           debugPrint('🔴 400 Bad Request - model $model may be unavailable');
//           debugPrint('📡 Response body: ${response.body}');
//           ModelManager().markExhausted(model);
//           lastError = 'Model $model unavailable (400)';
//           continue;
//         } else if (response.statusCode == 401) {
//           // Invalid API key - try next key
//           debugPrint('🔴 401 Unauthorized - API key may be invalid');
//           debugPrint('📡 Response body: ${response.body}');
//           ApiKeyManager().markExhausted(apiKey);
//           lastError = 'Invalid API key (401)';
//           continue;
//         } else {
//           debugPrint('🔴 Unexpected status: ${response.statusCode}');
//           debugPrint('📡 Response body: ${response.body}');
//           throw Exception('API error: ${response.statusCode}');
//         }
//       } catch (e) {
//         debugPrint('🔴 Attempt ${attempt + 1} exception: $e');
//         lastError = e.toString();
//       }
//     }
    
//     if (aiResult == null) {
//       debugPrint('🔴 🔴 🔴 ALL GEMINI ATTEMPTS FAILED - Last error: $lastError');
//     }

//     if (aiResult != null) {
//       final List<dynamic> jsonProducts =
//           aiResult['products'] as List<dynamic>? ?? [];
//           String extractedDiscount =
//             (aiResult['discount'] ?? '0').toString().trim();

//       if (jsonProducts.isNotEmpty) {
//         debugPrint('✅ AI extracted ${jsonProducts.length} products');
//         debugPrint('✅ AI extracted discount: $extractedDiscount');

//         //  VALIDATE products before returning
//         final List<Map<String, String>> validProducts = [];
//         final pdfTextLower = pdfText.toLowerCase();
//         String? firstDiscountInt;

//         bool allDiscountsSame = true;

//         for (var p in jsonProducts) {
//           final discountInt = (p['discountInt'] ?? '0').toString().trim();

//           if (firstDiscountInt == null) {
//             firstDiscountInt = discountInt;
//           } else if (discountInt != firstDiscountInt) {
//             allDiscountsSame = false;
//             _selectedFormat = 2; // Switch to format 2 if discounts differ
//             break;
//           }
//         }

//         // If all products share the same per-item discount (and it's non-zero),
//         // treat that as the overall invoice discount and zero out per-item discounts.
//         if (allDiscountsSame && firstDiscountInt != null && firstDiscountInt != '0') {
//           extractedDiscount = firstDiscountInt;
//           _selectedFormat = 1;
//         }

//         for (var p in jsonProducts) {
//           final description = (p['description'] ?? '').toString().trim();
//           final qty = (p['qty'] ?? '0').toString().trim();
//           final rate = (p['rate'] ?? '0').toString().trim();
//           final discountInt = (p['discountInt'] ?? '0').toString().trim();

//           // Check if product is valid (non-empty description and non-zero values)
//           if (description.isEmpty ||
//               description.length < 2 ||
//               qty == '0' ||
//               qty.isEmpty ||
//               rate == '0' ||
//               rate.isEmpty) {
//             debugPrint(
//                 ' Skipping invalid product: $description, qty: $qty, rate: $rate');
//             continue;
//           }

//           //  RELAXED CHECK: Check if key parts of description exist in PDF text
//           // Normalize by removing special characters for comparison
//           final normalizedDesc = description
//               .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special chars
//               .toLowerCase();
//           final normalizedPdf = pdfTextLower.replaceAll(RegExp(r'[^\w\s]'), '');

//           if (!normalizedPdf.contains(normalizedDesc)) {
//             //  Try checking if any significant word from description exists
//             final words =
//                 normalizedDesc.split(' ').where((w) => w.length > 2).toList();
//             bool foundWord = false;
//             for (final word in words) {
//               if (normalizedPdf.contains(word)) {
//                 foundWord = true;
//                 break;
//               }
//             }

//             if (!foundWord && description.length > 5) {
//               debugPrint(
//                   '⚠️ Partial match for: $description (accepting anyway)');
//             }
//           }

//           // Additional check: ensure rate and qty are numeric and reasonable
//           try {
//             final qtyNum = double.parse(qty);
//             final rateNum = double.parse(rate);

//             if (qtyNum <= 0 || rateNum <= 0) {
//               debugPrint(
//                   ' Skipping product with zero/negative values: $description');
//               continue;
//             }
//           } catch (e) {
//             debugPrint(
//                 ' Skipping product with non-numeric values: $description');
//             continue;
//           }

//           // Product is valid, add it
//           validProducts.add({
//             'description': description,
//             'hsn': (p['hsn'] ?? '').toString(),
//             'qty': qty,
//             'box': (p['box'] ?? '').toString(),
//             'rate': rate,
//             'discountInt': (allDiscountsSame && firstDiscountInt != null && firstDiscountInt != '0') ? '0' : discountInt,
//             'amount': (p['amount'] ?? '0').toString(),
//           });
//         }

//         if (validProducts.isNotEmpty) {
//           debugPrint(' Valid products: ${validProducts.length}');
//           return {
//             'products': validProducts,
//             'discount': extractedDiscount,
//           };
//         } else {
//           debugPrint('⚠️ No valid products found in Gemini response - falling back to table detection');
//         }
//       } else {
//         debugPrint('⚠️ 🔴 CRITICAL: Gemini returned 0 products');
//         debugPrint('⚠️ aiResult object: $aiResult');
//         debugPrint('🔍 Proceeding to smart table detection...');
//       }
//     }

//     //  FALLBACK: SMART TABLE DETECTION
//     debugPrint('🔍 Using smart table detection...');
//     return _parseTableFormat(pdfText);
//   } catch (e) {
//     debugPrint(' Error: $e');
//     return {'products': [], 'discounAll': '0'};
//   }
// }
  


//   Map<String, dynamic> _parseTableFormat(String text) {
//     final products = <Map<String, String>>[];
//     String discount = '0';
//     final lines = text
//         .split('\n')
//         .map((l) => l.trim())
//         .where((l) => l.isNotEmpty)
//         .toList();

//     debugPrint('📊 Total lines: ${lines.length}');

//     // Extract discount percentage from text (look for patterns like "Discount: 10%", "Discount 10", etc.)
//     for (int i = 0; i < lines.length; i++) {
//       final lower = lines[i].toLowerCase();
//       if (lower.contains('discount')) {
//         // Try to extract discount value from this line
//         if (lower.contains('%')) {
//           // Pattern: "Discount: 10%" or "Discount 10%"
//           final match = RegExp(r'(\d+\.?\d*)%').firstMatch(lines[i]);
//           if (match != null) {
//             discount = match.group(1) ?? '0';
//             debugPrint('💰 Found discount % in line: $discount%');
//             break;
//           }
//         } else if (lower.contains(':')) {
//           // Pattern: "Discount: 10" (without %)
//           final parts = lines[i].split(':');
//           if (parts.length > 1) {
//             final value = parts[1].trim();
//             if (RegExp(r'^\d+\.?\d*').hasMatch(value)) {
//               discount =
//                   RegExp(r'\d+\.?\d*').firstMatch(value)!.group(0) ?? '0';
//               debugPrint('💰 Found discount value: $discount%');
//               break;
//             }
//           }
//         } else if (i + 1 < lines.length &&
//             RegExp(r'^\d+\.?\d*$').hasMatch(lines[i + 1])) {
//           // Discount on one line, value on next line
//           final value = lines[i + 1];
//           if (!value.contains('%')) {
//             discount = value;
//             debugPrint('💰 Found discount value on next line: $discount%');
//             break;
//           }
//         }
//       }
//     }

//     // Find "Products" section
//     int productsIndex = -1;
//     for (int i = 0; i < lines.length; i++) {
//       if (lines[i].toLowerCase() == 'products') {
//         productsIndex = i + 1;
//         debugPrint('🎯 Found products section at line $i');
//         break;
//       }
//     }

//     if (productsIndex == -1) {
//       debugPrint(' No products section found');
//       return {'products': [], 'discount': discount};
//     }

//     // Parse vertical format (each field on separate line)
//     debugPrint('📋 Parsing vertical format from line $productsIndex...');

//     int i = productsIndex;
//     while (i < lines.length) {
//       // Look for description (first non-label line)
//       String desc = '';
//       while (i < lines.length) {
//         String line = lines[i];
//         String lower = line.toLowerCase();

//         // Stop if we hit end sections
//         if (lower.contains('bank') ||
//             lower.contains('total') ||
//             lower.contains('rupees') ||
//             lower.contains('discount')) {
//           debugPrint('⏹️ Stopped at: $line');
//           return {'products': products, 'discount': discount};
//         }

//         // Skip labels and serial numbers
//         if (['hsn', 'hgu', 'qty', 'qty.', 'box', 'boxes', 'rate', 'amount']
//                 .contains(lower) ||
//             (RegExp(r'^\d+$').hasMatch(line) && line.length <= 2)) {
//           i++;
//           continue;
//         }

//         // Found description
//         if (line.length > 2 && !RegExp(r'^\d+\.?\d*$').hasMatch(line)) {
//           desc = line;
//           i++;
//           break;
//         }

//         i++;
//       }

//       if (desc.isEmpty) break;

//       debugPrint('📦 Processing: $desc');

//       // Now collect fields in order: HSN, Qty, Box, Rate, Discount, Amount
//       String hsn = '', qty = '1', box = '', rate = '0', discountInt = '0', amount = '0';

//       // Skip "HSN" label if present
//       if (i < lines.length &&
//           (lines[i].toLowerCase() == 'hsn' ||
//               lines[i].toLowerCase() == 'hgu')) {
//         i++;
//       }

//       // Get HSN value
//       if (i < lines.length && RegExp(r'^\d{2,8}$').hasMatch(lines[i])) {
//         hsn = lines[i];
//         i++;
//         debugPrint('  HSN: $hsn');
//       }

//       // Skip "Qty" label
//       if (i < lines.length &&
//           (lines[i].toLowerCase() == 'qty' ||
//               lines[i].toLowerCase() == 'qty.')) {
//         i++;
//       }

//       // Get Qty value
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         qty = lines[i];
//         i++;
//         debugPrint('  Qty: $qty');
//       }

//       // Get Box value
//       if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
//         box = lines[i];
//         i++;
//         debugPrint('  Box: $box');
//       }

//       // Skip "Rate" label
//       if (i < lines.length && lines[i].toLowerCase() == 'rate') {
//         i++;
//       }

//       // Get Rate value
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         rate = lines[i];
//         i++;
//         debugPrint('  Rate: $rate');
//       }

  

//       // Get Discount value
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         discountInt = lines[i];
//         i++;
//         debugPrint('  DiscountInt: $discountInt');
//       }

//       // Skip "Amount" label
//       if (i < lines.length && lines[i].toLowerCase() == 'amount') {
//         i++;
//       }

//       // Get Amount value
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         amount = lines[i];
//         i++;
//         debugPrint('  Amount: $amount');
//       }

//       // Add product
//       products.add({
//         'description': desc,
//         'hsn': hsn,
//         'qty': qty,
//         'box': box,
//         'rate': rate,
//         'discountInt': discountInt,
//         'amount': amount,
//       });

//       debugPrint('   Added product: $desc');

//       if (products.length >= 50) break; // Safety limit
//     }

//     debugPrint(' Final count: ${products.length} products');
//     debugPrint('💰 Final discount: $discount%');
//     return {'products': products, 'discount': discount};
//   }

// //   List<Map<String, String>> _parseBillText(String text) {
// //     debugPrint('🔍 Parsing text...');

// //     final products = <Map<String, String>>[];
// //     final lines = text
// //         .split('\n')
// //         .map((l) => l.trim())
// //         .where((l) => l.isNotEmpty)
// //         .toList();

// //     debugPrint('📄 Total lines: ${lines.length}');

// //     // Find where products start
// //     int startIdx = -1;
// //     for (int i = 0; i < lines.length; i++) {
// //       if (lines[i].toLowerCase() == 'products') {
// //         startIdx = i + 1;
// //         break;
// //       }
// //     }

// //     if (startIdx == -1) {
// //       debugPrint(' Products section not found');
// //       return [];
// //     }

// //     // Parse products - expecting pattern:
// //     // Line: serial number (skip)
// //     // Line: description
// //     // Line: "hsn" or "hgu" (skip labels)
// //     // Line: hsn value
// //     // Line: "qty." (skip)
// //     // Line: qty value
// //     // Line: box value
// //     // Line: "rate" (skip)
// //     // Line: rate value
// //     // Line: "amount" (skip)
// //     // Line: amount value

// //     int i = startIdx;
// //     int maxProducts = 50; // SAFETY LIMIT
// //     int productCount = 0;

// //     while (i < lines.length && productCount < maxProducts) {
// //       // Skip serial number
// //       if (RegExp(r'^\d+$').hasMatch(lines[i]) && lines[i].length < 3) {
// //         i++;
// //         continue;
// //       }

// //       // Get description (first non-label text line)
// //       String desc = '';
// //       if (i < lines.length &&
// //           !['hsn', 'hgu', 'qty', 'qty.', 'box', 'rate', 'amount']
// //               .contains(lines[i].toLowerCase())) {
// //         desc = lines[i];
// //         i++;
// //       }

// //       if (desc.isEmpty) break;

// //       // Skip "hsn" or "hgu" label
// //       if (i < lines.length &&
// //           (lines[i].toLowerCase() == 'hsn' ||
// //               lines[i].toLowerCase() == 'hgu')) {
// //         i++;
// //       }

// //       // Get HSN value
// //       String hsn = '';
// //       if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
// //         hsn = lines[i];
// //         i++;
// //       }

// //       // Skip "qty" label
// //       if (i < lines.length &&
// //           (lines[i].toLowerCase() == 'qty' ||
// //               lines[i].toLowerCase() == 'qty.')) {
// //         i++;
// //       }

// //       // Get qty value
// //       String qty = '1';
// //       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
// //         qty = lines[i];
// //         i++;
// //       }

// //       // Get box (or skip "box" label)
// //       String box = '';
// //       if (i < lines.length) {
// //         if (lines[i].toLowerCase() == 'box') {
// //           i++;
// //         }
// //         if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
// //           box = lines[i];
// //           i++;
// //         }
// //       }

// //       // Skip "rate" label
// //       if (i < lines.length && lines[i].toLowerCase() == 'rate') {
// //         i++;
// //       }

// //       // Get rate value
// //       String rate = '0';
// //       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
// //         rate = lines[i];
// //         i++;
// //       }

// //       // Skip "amount" label
// //       if (i < lines.length && lines[i].toLowerCase() == 'amount') {
// //         i++;
// //       }

// //       // Get amount value
// //       String amount = '0';
// //       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
// //         amount = lines[i];
// //         i++;
// //       }

// //       // Add product
// //       products.add({
// //         'description': desc,
// //         'hsn': hsn,
// //         'qty': qty,
// //         'box': box,
// //         'rate': rate,
// //         'amount': amount,
// //       });

// //       productCount++;
// //       debugPrint('   Product $productCount: $desc');

// //       // Stop at total/discount section
// //       if (i < lines.length &&
// //           (lines[i].toLowerCase().contains('total') ||
// //               lines[i].toLowerCase().contains('discount'))) {
// //         break;
// //       }
// //     }

// //     debugPrint(' Final: ${products.length} products');
// //     return products;
// //   }

// // // Parse products where each field is on a separate line
// //   List<Map<String, String>> _parseFieldBasedProducts(
// //       List<String> lines, int startIndex) {
// //     final products = <Map<String, String>>[];

// //     int i = startIndex;
// //     while (i < lines.length) {
// //       Map<String, String> product = {
// //         'description': '',
// //         'hsn': '',
// //         'qty': '1',
// //         'box': '',
// //         'rate': '0',
// //         'amount': '0',
// //       };

// //       bool foundProduct = false;
// //       int fieldsFound = 0;

// //       // Look ahead for the next ~15 lines for product data
// //       for (int j = i; j < i + 15 && j < lines.length; j++) {
// //         String line = lines[j];
// //         String lower = line.toLowerCase();

// //         // Description (first non-numeric, non-label line)
// //         if (product['description']!.isEmpty &&
// //             !RegExp(r'^\d+$').hasMatch(line) &&
// //             !['hsn', 'qty', 'qty.', 'box', 'boxes', 'rate', 'amount']
// //                 .contains(lower) &&
// //             line.length > 2) {
// //           product['description'] = line;
// //           fieldsFound++;
// //           foundProduct = true;
// //           continue;
// //         }

// //         // HSN (numeric, 4-8 digits)
// //         if (lower == 'hsn' && j + 1 < lines.length) {
// //           String nextLine = lines[j + 1];
// //           if (RegExp(r'^\d{2,8}$').hasMatch(nextLine)) {
// //             product['hsn'] = nextLine;
// //             fieldsFound++;
// //           }
// //         }

// //         // Qty
// //         if ((lower == 'qty' || lower == 'qty.') && j + 1 < lines.length) {
// //           String nextLine = lines[j + 1];
// //           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
// //             product['qty'] = nextLine;
// //             fieldsFound++;
// //           }
// //         }

// //         // Box
// //         if ((lower == 'box' || lower == 'boxes') && j + 1 < lines.length) {
// //           product['box'] = lines[j + 1];
// //           fieldsFound++;
// //         }

// //         // Rate
// //         if (lower == 'rate' && j + 1 < lines.length) {
// //           String nextLine = lines[j + 1];
// //           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
// //             product['rate'] = nextLine;
// //             fieldsFound++;
// //           }
// //         }

// //         // Amount (stop after this)
// //         if (lower == 'amount' && j + 1 < lines.length) {
// //           String nextLine = lines[j + 1];
// //           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
// //             product['amount'] = nextLine;
// //             fieldsFound++;
// //             i = j + 2; // Move to next potential product
// //             break;
// //           }
// //         }
// //       }

// //       // Add product if we found at least description and one other field
// //       if (foundProduct && fieldsFound >= 2) {
// //         debugPrint('   Parsed product: $product');
// //         products.add(product);

// //         // Stop if we hit totals section
// //         if (i < lines.length &&
// //             (lines[i].toLowerCase().contains('total') ||
// //                 lines[i].toLowerCase().contains('discount'))) {
// //           break;
// //         }
// //       } else {
// //         i++; // Try next line

// //         // Stop if no progress
// //         if (i > startIndex + 50) break;
// //       }
// //     }

// //     return products;
// //   }

// // // Fallback: try to match complete product lines
// //   List<Map<String, String>> _parsePatternBasedProducts(String text) {
// //     final products = <Map<String, String>>[];
// //     final lines = text.split('\n');

// //     for (String line in lines) {
// //       line = line.trim();
// //       if (line.isEmpty) continue;

// //       // Pattern: Description HSN Qty Box Rate Amount
// //       final match = RegExp(
// //               r'^(.+?)\s+(\d{4,8})\s+(\d+\.?\d*)\s+(\d+\.?\d*)\s+(\d+\.?\d*)\s+(\d+\.?\d*)$')
// //           .firstMatch(line);

// //       if (match != null) {
// //         products.add({
// //           'description': match.group(1)?.trim() ?? '',
// //           'hsn': match.group(2) ?? '',
// //           'qty': match.group(3) ?? '1',
// //           'box': match.group(4) ?? '',
// //           'rate': match.group(5) ?? '0',
// //           'amount': match.group(6) ?? '0',
// //         });
// //       }
// //     }

// //     return products;
// //   }

// //   bool _isHeaderOrFooter(String line) {
// //     final lower = line.toLowerCase();
// //     return lower.contains('total') ||
// //         lower.contains('amount') ||
// //         lower.contains('gstin') ||
// //         lower.contains('bill no') ||
// //         lower.contains('invoice') ||
// //         lower.contains('product') ||
// //         lower.contains('description') ||
// //         lower.contains('qty') ||
// //         lower.contains('rate') ||
// //         lower.length < 5;
// //   }

// //   Map<String, String>? _tryPattern1(String line) {
// //     // Pattern: Description HSN Qty Rate Amount
// //     final match = RegExp(
// //             r'^(.+?)\s+(\d{4,8})\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*$')
// //         .firstMatch(line);

// //     if (match != null) {
// //       final desc = match.group(1)?.trim() ?? '';
// //       final hsn = match.group(2) ?? '';
// //       final qty = match.group(3) ?? '1';
// //       final rate = match.group(4) ?? '0';
// //       final amount = match.group(5) ?? '0';

// //       return {
// //         'description': desc,
// //         'hsn': hsn,
// //         'qty': qty,
// //         'box': '',
// //         'rate': rate,
// //         'amount': amount,
// //       };
// //     }
// //     return null;
// //   }

// //   Map<String, String>? _tryPattern2(String line) {
// //     // Pattern: Description Qty Rate
// //     final match = RegExp(r'^(.+?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*$')
// //         .firstMatch(line);

// //     if (match != null) {
// //       final desc = match.group(1)?.trim() ?? '';
// //       final qty = match.group(2) ?? '1';
// //       final rate = match.group(3) ?? '0';

// //       final qtyVal = double.tryParse(qty) ?? 1;
// //       final rateVal = double.tryParse(rate) ?? 0;
// //       final amount = (qtyVal * rateVal).toStringAsFixed(2);

// //       return {
// //         'description': desc,
// //         'hsn': '',
// //         'qty': qty,
// //         'box': '',
// //         'rate': rate,
// //         'amount': amount,
// //       };
// //     }
// //     return null;
// //   }

// //   Map<String, String>? _tryPattern3(String line) {
// //     // Add your custom patterns here
// //     return null;
// //   }

// //   bool _isValidProduct(Map<String, String> product) {
// //     final desc = product['description'] ?? '';
// //     final qty = double.tryParse(product['qty'] ?? '0') ?? 0;
// //     final rate = double.tryParse(product['rate'] ?? '0') ?? 0;

// //     return desc.length >= 3 && // Minimum description length
// //         desc.length <= 100 && // Maximum description length
// //         qty > 0 &&
// //         rate >= 0;
// //   }

// Widget _headerCell(String text) {
//         final isMobile = MediaQuery.of(context).size.width <= 600;

//     return Container(
//       height: isMobile? 15: 30,
//       margin: isMobile? const EdgeInsets.all(4): const EdgeInsets.all(4),
//       alignment: Alignment.center,
//       padding:isMobile? const EdgeInsets.all(1): const EdgeInsets.all(4),
//       decoration: const BoxDecoration(
//           border: Border(
//         bottom: BorderSide(width: 1, color: Colors.black),
//       )),
//       child: Text(
//         text,
//         textAlign: TextAlign.center,
//         style:  TextStyle(fontSize:  isMobile? 9: 13, fontWeight: FontWeight.bold),
//       ),
//     );
//   }

//   /// Formats roundoff value with + or - sign
//   String _formatRoundoff(double value) {
//     final formatted = value.toStringAsFixed(2);
//     if (value > 0) {
//       return '+$formatted';
//     } else if (value < 0) {
//       return formatted; // Already has minus sign
//     } else {
//       return '0.00';
//     }
//   }

//   static TableRow _taxRow(
        

//       String label, String rightSmall, TextEditingController controller) {
//     final bool isDiscount = label == 'Discount';
//     return TableRow(
//       children: [
//         Padding(
//           padding:  const EdgeInsets.all(2),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(label, style: const TextStyle(fontSize: 8)),
//               if (isDiscount)
//                 TextField(
//                   controller: controller,
//                   style: const TextStyle(fontSize: 7),
//                   readOnly: false,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none,
//                     isDense: true,
//                     contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               Text(rightSmall, style: const TextStyle(fontSize:8)),
//             ],
//           ),
//         ),
//         Padding(
//           padding: const EdgeInsets.all(2),
//           child: TextField(
//             controller: controller,
//             style: TextStyle(
//                 fontSize: FontWidget.getFooterSize(controller.text, 8, 8)),
//             readOnly: false,
//             decoration: const InputDecoration(
//               border: InputBorder.none,
//               isDense: true,
//               contentPadding: EdgeInsets.zero,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   static TableRow _taxDiscRow(
//     String label,
//     TextEditingController percentController, // _discountIntController
//     TextEditingController amountController,
//     // _discountedAmountController
//   ) {
//     return TableRow(
//       children: [
//         Padding(
//           padding: const EdgeInsets.all(2),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 label,
//                 style: const TextStyle(fontSize: 8),
//               ),
//               SizedBox(
//                 width: 20, // Narrow percent field
//                 child: Row(
//                   children: [
//                     Expanded(
//                       child: TextField(
//                         controller: percentController,
//                         textAlign: TextAlign.right,
//                         style: const TextStyle(fontSize: 8),
//                         decoration: const InputDecoration(
//                           border: InputBorder.none,
//                           isDense: true,
//                           contentPadding: EdgeInsets.zero,
//                         ),
//                       ),
//                     ),
//                     Text('%', style: TextStyle(fontSize: 8)),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//         Padding(
//           padding: const EdgeInsets.all(2),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               // RIGHT: Amount field
//               Expanded(
//                 flex: 2,
//                 child: TextField(
//                   controller: amountController,
//                   style: TextStyle(
//                       fontSize: FontWidget.getFooterSize(
//                           amountController.text, 8, 8)),
//                   decoration: const InputDecoration(
//                     border: InputBorder.none,
//                     isDense: true,
//                     contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   //  CLEAR FORM AFTER SUCCESSFUL GENERATION
//   void _clearForm() {
//     _billNoController.clear();
//     _lrNoController.clear();
//     _partyController.clear();
//     _clientNameController.clear();
//     _clientGstinController.clear();
//     _clientAdressController.clear();
//     _clientCityController.clear();
//     _clientCPSController.clear();
//     _clientPinController.clear();
//     _clientStateController.clear();
//     _discountAllController.text = '0';
//     _taxableAmountController.text = '0';
//     _discountedAmountController.text = '0';
//     _totalController.text = '0';
//     _sgstAmountController.text = '0';
//     _cgstAmountController.text = '0';
//     _igstAmountController.text = '0';
//     _sgstController.text = '2.5';
//     _cgstController.text = '2.5';
//     _igstController.text = '0';
//     _roundoffController.text = '0.00';
//     _grandTotalController.text = '0';
//     _selectedParentFolder = 'Uncategorized';
//     _selectedVoucherType = 'Sales';
//     _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());

//     // Clear all product rows
//     for (final p in products) {
//       p.dispose();
//     }
//     products = [Product()];
//     _setupProductListeners(products[0]);

//     // Get next bill number for the next entry
//     _getNextBillNumber();

//     if (_autocompleteController != null) {
//       _autocompleteController!.clear();
//     }
//   }

// //  AUTO-INCREMENT BILL NUMBER
//   Future<void> _getNextBillNumber() async {
//     try {
//       // Get the highest bill number for this voucher type
//       final snapshot = await FirebaseFirestore.instance
//           .collection('bills')
//           .where('voucherType', isEqualTo: _selectedVoucherType)
//           .orderBy('billNo', descending: true)
//           .limit(1)
//           .get();

//       int nextNumber = 1; // Start from 1 if no bills exist

//       if (snapshot.docs.isNotEmpty) {
//         final lastBillNo =
//             snapshot.docs.first.data()['billNo']?.toString() ?? '0';
//         // Extract number from formats like "INV001", "001", or "1"
//         final match = RegExp(r'\d+').firstMatch(lastBillNo);
//         if (match != null) {
//           final lastNumber = int.tryParse(match.group(0)!) ?? 0;
//           nextNumber = lastNumber + 1;
//         }
//       }

//       setState(() {
//         // Format: INV001, INV002, etc. (or just numbers if you prefer)
//         _billNoController.text = nextNumber.toString().padLeft(3, '0');
//         // Alternative formats:
//         // billNoController.text = 'INV${nextNumber.toString().padLeft(3, '0')}';
//         // billNoController.text = nextNumber.toString(); // Plain number
//       });

//       debugPrint(' Next bill number: ${_billNoController.text}');
//     } catch (e) {
//       debugPrint(' Error getting next bill number: $e');
//       // Fallback to timestamp-based number
//       setState(() {
//         _billNoController.text =
//             DateTime.now().millisecondsSinceEpoch.toString().substring(7);
//       });
//     }
    
//   }

// Widget buildCompanyAndMeta() {
//   final isMobile = MediaQuery.of(context).size.width < 600;

//   Widget metaCell({required Widget child, required int flex, bool lastCol = false}) {
//     return Expanded(
//       flex: flex,
//       child: Container(
//         constraints: BoxConstraints(minHeight: isMobile ? 30 : 38),
//         padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
//         decoration: BoxDecoration(
//           border: Border(
//             right: lastCol ? BorderSide.none : const BorderSide(width: 1, color: Colors.black),
//             bottom: const BorderSide(width: 1, color: Colors.black),
//           ),
//         ),
//         alignment: Alignment.centerLeft,
//         child: child,
//       ),
//     );
//   }

//   Widget readOnlyText(String text, {bool bold = false, TextAlign textAlign = TextAlign.left}) {
//     return Text(
//       text,
//       maxLines: 2,
//       overflow: TextOverflow.ellipsis,
//       textAlign: textAlign,
//       style: TextStyle(
//         fontSize: isMobile ? 8 : 11,
//         fontWeight: bold ? FontWeight.bold : FontWeight.normal,
//       ),
//     );
//   }

//   Widget metaRow({
//     required String lbl1,
//     required Widget val1,
//     required String lbl2,
//     required Widget val2,
//   }) {
//     return Row(
//       children: [
//         metaCell(
//           child: Text(lbl1, style: TextStyle(fontSize: isMobile ? 7 : 9, color: Colors.black54)),
//           flex: 3,
//         ),
//         metaCell(child: val1, flex: 4),
//         metaCell(
//           child: Text(lbl2, style: TextStyle(fontSize: isMobile ? 7 : 9, color: Colors.black54)),
//           flex: 3,
//         ),
//         metaCell(child: val2, flex: 4, lastCol: true),
//       ],
//     );
//   }

//   final metaTable = Column(
//     crossAxisAlignment: CrossAxisAlignment.stretch,
//     children: [
//       metaRow(
//         lbl1: 'Invoice No.',
//         val1: TextField(
//           controller: _billNoController,
//           style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold),
//           decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
//         ),
//         lbl2: 'Dated',
//         val2: Row(
//           children: [
//             Expanded(
//               child: TextField(
//                 controller: _dateController,
//                 style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold),
//                 decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero, hintText: 'ddMMyyyy'),
//               ),
//             ),
//             InkWell(
//               onTap: _selectDate,
//               child: Padding(
//                 padding: const EdgeInsets.only(left: 4),
//                 child: Icon(Icons.calendar_today, size: isMobile ? 10 : 13, color: Colors.grey.shade600),
//               ),
//             ),
//           ],
//         ),
//       ),
//       metaRow(
//         lbl1: 'Mode/Terms of Payment',
//         val1: const SizedBox.shrink(),
//         lbl2: 'Other References',
//         val2: const SizedBox.shrink(),
//       ),
//       metaRow(
//         lbl1: 'Despatched through',
//         val1: TextField(
//           controller: _lrNoController,
//           style: TextStyle(fontSize: isMobile ? 8 : 10),
//           decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
//         ),
//         lbl2: 'Destination',
//         val2: readOnlyText('---'),
//       ),
//       metaRow(
//         lbl1: 'Terms of Delivery',
//         val1: const SizedBox.shrink(),
//         lbl2: '',
//         val2: const SizedBox.shrink(),
//       ),
//     ],
//   );

//   final companyBlock = Container(
//     padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8, vertical: isMobile ? 4 : 6),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         if (logoImage != null)
//           Image(
//             image: logoImage!,
//             width: isMobile ? 120 : 180,
//             height: isMobile ? 30 : 55,
//             fit: BoxFit.contain,
//           )
//         else
//           Text(
//             'YOUR COMPANY NAME',
//             style: TextStyle(fontSize: isMobile ? 11 : 15, fontWeight: FontWeight.w900),
//           ),
//         SizedBox(height: isMobile ? 2 : 3),
//         Text(
//           '19, Canal South Road, Paridhan Garment Park, SDF-II Module No. 203, Kolkata 700015',
//           style: TextStyle(fontSize: isMobile ? 7 : 9.5),
//         ),
//         SizedBox(height: isMobile ? 1 : 2),
//         coDetailRow('GSTIN/UIN: ', '19AAAXX1234Y1ZA', isMobile),
//         coDetailRow('State Name: ', 'West Bengal, Code : 19', isMobile),
//         coDetailRow('E-Mail: ', 'billing@yourcompany.com', isMobile),
//       ],
//     ),
//   );

//   if (isMobile) {
//     return Container(
//       decoration: const BoxDecoration(
//         border: Border(
//           left: BorderSide(width: 1, color: Colors.black),
//           right: BorderSide(width: 1, color: Colors.black),
//           bottom: BorderSide(width: 1, color: Colors.black),
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           companyBlock,
//           Container(
//             decoration: const BoxDecoration(
//               border: Border(top: BorderSide(width: 1, color: Colors.black)),
//             ),
//             child: metaTable,
//           ),
//         ],
//       ),
//     );
//   }

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left: BorderSide(width: 1, color: Colors.black),
//         right: BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     child: Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Expanded(
//           flex: 45,
//           child: Container(
//             decoration: const BoxDecoration(
//               border: Border(right: BorderSide(width: 1, color: Colors.black)),
//             ),
//             child: companyBlock,
//           ),
//         ),
//         Expanded(
//           flex: 55,
//           child: metaTable,
//         ),
//       ],
//     ),
//   );
// }

// Widget coDetailRow(String label, String value, bool isMobile) {
//   return Padding(
//     padding: const EdgeInsets.only(bottom: 1),
//     child: RichText(
//       text: TextSpan(
//         style: TextStyle(fontSize: isMobile ? 7 : 9.5, color: Colors.black),
//         children: [
//           TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w600)),
//           TextSpan(text: value),
//         ],
//       ),
//     ),
//   );
// }

// Widget buildTallyFooter() {
//   final isMobile = MediaQuery.of(context).size.width < 600;

//   Widget bankRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 1),
//       child: RichText(
//         text: TextSpan(
//           style: TextStyle(fontSize: isMobile ? 7 : 9.5, color: Colors.black),
//           children: [
//             TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w600)),
//             TextSpan(text: value),
//           ],
//         ),
//       ),
//     );
//   }

//   final leftBlock = Container(
//     padding: EdgeInsets.all(isMobile ? 4 : 8),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Text('Declaration', style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold)),
//         SizedBox(height: isMobile ? 1 : 2),
//         Text(
//           'We declare that this invoice shows the actual price of the goods described and that all particulars are true and correct.',
//           style: TextStyle(fontSize: isMobile ? 7 : 9.5),
//         ),
//         SizedBox(height: isMobile ? 4 : 8),
//         Text('Terms & Conditions', style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold)),
//         SizedBox(height: isMobile ? 1 : 2),
//         ...const [
//           'Goods Once Sold Will Not Be Accepted Back.',
//           'Payment by Aangadiya Will Not Be Accepted.',
//           'If payment after 45 days, 24% interest will be charged.',
//           'Sunday & All Holidays Are Closed.',
//           'Subject To Ahmedabad Jurisdiction.',
//         ].map(
//           (t) => Padding(
//             padding: const EdgeInsets.only(bottom: 1),
//             child: Text(t, style: TextStyle(fontSize: isMobile ? 6.5 : 9.5)),
//           ),
//         ),
//         SizedBox(height: isMobile ? 6 : 10),
//         Text('Customers Seal and Signature', style: TextStyle(fontSize: isMobile ? 7 : 9.5, fontStyle: FontStyle.italic)),
//       ],
//     ),
//   );

//   final rightBlock = Column(
//     crossAxisAlignment: CrossAxisAlignment.stretch,
//     mainAxisSize: MainAxisSize.min,
//     children: [
//       Container(
//         decoration: const BoxDecoration(
//           border: Border(bottom: BorderSide(width: 1, color: Colors.black)),
//         ),
//         padding: EdgeInsets.all(isMobile ? 4 : 8),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text("Company's Bank Details", style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold)),
//             SizedBox(height: isMobile ? 2 : 4),
//             bankRow('Bank Name: ', 'IndusInd Bank'),
//             bankRow('A/c No.: ', '201002144291'),
//             bankRow('Branch & IFSC: ', 'Burrabazar Branch / INDB0000082'),
//           ],
//         ),
//       ),
//       Container(
//         padding: EdgeInsets.all(isMobile ? 4 : 8),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.end,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text('for YOUR COMPANY NAME', style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold)),
//             SizedBox(height: isMobile ? 6 : 12),
//             if (logoImage != null)
//               Image(image: logoImage!, width: isMobile ? 70 : 100, height: isMobile ? 25 : 45, fit: BoxFit.contain)
//             else
//               SizedBox(width: isMobile ? 70 : 100, height: isMobile ? 25 : 45),
//             SizedBox(height: isMobile ? 2 : 4),
//             Text('Authorised Signatory', style: TextStyle(fontSize: isMobile ? 7 : 10)),
//           ],
//         ),
//       ),
//     ],
//   );

// return Container(
//   decoration: const BoxDecoration(
//     border: Border(
//       left: BorderSide(width: 1, color: Colors.black),
//       right: BorderSide(width: 1, color: Colors.black),
//       bottom: BorderSide(width: 1, color: Colors.black),
//     ),
//   ),
//   child: isMobile
//       ? Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             leftBlock,
//             Container(
//               decoration: const BoxDecoration(
//                 border: Border(top: BorderSide(width: 1, color: Colors.black)),
//               ),
//               child: rightBlock,
//             ),
//           ],
//         )
//       : Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               flex: 45,
//               child: Container(
//                 decoration: const BoxDecoration(
//                   border: Border(right: BorderSide(width: 1, color: Colors.black)),
//                 ),
//                 child: leftBlock,
//               ),
//             ),
//             Expanded(
//               flex: 55,
//               child: rightBlock,
//             ),
//           ],
//         ),
// );}

// @override
// Widget build(BuildContext context) {
//   final isMobile = MediaQuery.of(context).size.width < 600;

//   return Shortcuts(
//     shortcuts: {
//       LogicalKeySet(LogicalKeyboardKey.enter): const NextFocusIntent(),
//       LogicalKeySet(LogicalKeyboardKey.numpadEnter): const NextFocusIntent(),
//       LogicalKeySet(LogicalKeyboardKey.tab): const NextFocusIntent(),
//       LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.enter): const PreviousFocusIntent(),
//       LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.tab): const PreviousFocusIntent(),
//     },
//     child: Actions(
//       actions: <Type, Action<Intent>>{
//         NextFocusIntent: CallbackAction<NextFocusIntent>(
//           onInvoke: (intent) {
//             final currentFocus = FocusManager.instance.primaryFocus;
//             if (currentFocus?.context?.widget is TextField) {
//               final textField = currentFocus!.context!.widget as TextField;
//               final isAmountField = products.any((p) => p.amountController == textField.controller);
//               final isLastProduct = products.isNotEmpty && textField.controller == products.last.amountController;
//               if (isAmountField && isLastProduct) {
//                 _addNewProductRow();
//                 Future.delayed(const Duration(milliseconds: 100), () {
//                   FocusManager.instance.primaryFocus?.nextFocus();
//                 });
//                 return null;
//               }
//             }
//             FocusManager.instance.primaryFocus?.nextFocus();
//             return null;
//           },
//         ),
//         PreviousFocusIntent: CallbackAction<PreviousFocusIntent>(
//           onInvoke: (intent) {
//             FocusManager.instance.primaryFocus?.previousFocus();
//             return null;
//           },
//         ),
//       },
//       child: Focus(
//         autofocus: true,
//         child: Scaffold(
//           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//           body: SafeArea(
//             child: SingleChildScrollView(
//               padding: EdgeInsets.fromLTRB(isMobile ? 6 : 10, isMobile ? 12 : 10, isMobile ? 6 : 10, isMobile ? 80 : 10),
//               child: Center(
//                 child: ConstrainedBox(
//                   constraints: const BoxConstraints(maxWidth: 900),
//                   child: Container(
//                     width: double.infinity,
//                     padding: EdgeInsets.all(isMobile ? 5 : 20),
//                     decoration: BoxDecoration(
//                       color: const Color.fromARGB(215, 252, 252, 252),
//                       border: Border.all(width: 1, color: Colors.black),
//                       borderRadius: BorderRadius.circular(15),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.stretch,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         _buildTallyHeader(),
//                         buildCompanyAndMeta(),
//                         _buildPartyBlock(),
//                         SizedBox(height: isMobile ? 4 : 8),
//                         SingleChildScrollView(
//                           scrollDirection: Axis.horizontal,
//                           child: ConstrainedBox(
//                             constraints: BoxConstraints(minWidth: isMobile ? 720 : 860),
//                             child: _buildTallyProductsTable(),
//                           ),
//                         ),
//                         _buildTallyTotalsBlock(),
//                         _buildAmountWords(),
//                         _buildHsnSummary(),
//                         SizedBox(height: isMobile ? 4 : 10),
//                         buildTallyFooter(),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//          bottomNavigationBar: SafeArea(
//   child: Padding(
//     padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
//     child: Row(
//       children: [
//         Expanded(child: navBtn('Import', _importFromPdf, context)),
//         const SizedBox(width: 4),
//         Expanded(child: navBtn('Generate', _generateBill, context)),
//         const SizedBox(width: 4),
//         Expanded(child: navBtn('Reload', () => setState(() {}), context)),
//         const SizedBox(width: 4),
//         Expanded(child: navBtn('Reset', _clearForm, context)),
//       ],
//     ),
//   ),
// ),
//         ),
//       ),
//     ),
//   );
// }
// // ============================================================
// //  TALLY-STYLE GST INVOICE — Flutter Widget (Drop-in Replace)
// //  Exact same controllers, state variables & helpers as the
// //  original paste.txt.  Only the visual layout is redesigned.
// //
// //  REMOVED (as requested):
// //    • 3-party layout  (Consignee + Buyer shown as single party block)
// //    • Dispatch details block (Delivery Note, Supplier Ref,
// //      Buyer Order No., Despatch Doc No.)
// //    • Company PAN in footer
// //
// //  ALL original variables preserved:
// //    logoImage, _billNoController, _dateController, _lrNoController,
// //    _clientAdressController, _clientCPSController, _clientGstinController,
// //    _ledgerAutocomplete(), _partyAutocomplete(),
// //    products (descriptionController, hsnController, qtyController,
// //              rateController, discountIntController, amountController),
// //    _selectedFormat,
// //    _taxableAmountController, _discountAllController,
// //    _discountedAmountController, _sgstController, _sgstAmountController,
// //    _cgstController, _cgstAmountController, _igstController,
// //    _igstAmountController, _roundoffController, _totalController,
// //    _grandTotalController, convertToWords(), _addNewProductRow(),
// //    _generateBill(), _importFromPdf(), _clearForm(), _selectDate(),
// //    FontWidget (getCitySize, getLRSize, getProductDescriptSize,
// //                getHSNSize, getQtySize, getRateSize, getAmountSize,
// //                getFooterSize),
// //    _formKey, _headerCell(), _taxRow(), _taxDiscRow()
// // ============================================================

// // ── Replace only the build() and _buildHeader() and
// //    _buildTermsAndSign() methods below, plus add the new
// //    Tally-layout section helpers. ──────────────────────────

// // ══════════════════════════════════════════════════════════
// //  1.  TOP TITLE + e-INVOICE BAND
// //      Replaces old _buildHeader()
// // ══════════════════════════════════════════════════════════
// Widget _buildTallyHeader() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         top:    BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     child: Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // ── Centre: "Tax Invoice" title ──
//         Expanded(
//           child: Container(
//             decoration: const BoxDecoration(
//               border: Border(
//                 right: BorderSide(width: 1, color: Colors.black),
//               ),
//             ),
//             padding: EdgeInsets.symmetric(
//               vertical: isMobile ? 6 : 10,
//               horizontal: isMobile ? 4 : 8,
//             ),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Text(
//                   'Tax Invoice',
//                   style: TextStyle(
//                     fontSize: isMobile ? 13 : 18,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 Text(
//                   '(ORIGINAL FOR RECIPIENT)',
//                   style: TextStyle(
//                     fontSize: isMobile ? 7 : 10,
//                     fontStyle: FontStyle.italic,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),

//         // ── Right: e-Invoice + QR placeholder ──
//         SizedBox(
//           width: isMobile ? 120 : 180,
//           child: Padding(
//             padding: EdgeInsets.all(isMobile ? 4 : 6),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'e-Invoice',
//                   style: TextStyle(
//                     fontSize: isMobile ? 8 : 12,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 SizedBox(height: isMobile ? 2 : 4),
//                 // QR box – replace with actual QR widget when available
//                 Container(
//                   width: isMobile ? 50 : 70,
//                   height: isMobile ? 50 : 70,
//                   decoration: BoxDecoration(
//                     border: Border.all(color: Colors.grey.shade400),
//                     color: Colors.grey.shade100,
//                   ),
//                   alignment: Alignment.center,
//                   child: Text(
//                     'QR',
//                     style: TextStyle(
//                       fontSize: isMobile ? 8 : 11,
//                       color: Colors.grey,
//                     ),
//                   ),
//                 ),
//                 SizedBox(height: isMobile ? 2 : 4),
//                 // IRN / Ack fields
//                 Text(
//                   'IRN :',
//                   style: TextStyle(
//                     fontSize: isMobile ? 6 : 8,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 Text(
//                   '—',
//                   style: TextStyle(fontSize: isMobile ? 6 : 8),
//                 ),
//                 Text(
//                   'Ack No. : —',
//                   style: TextStyle(fontSize: isMobile ? 6 : 8),
//                 ),
//                 Text(
//                   'Ack Date : —',
//                   style: TextStyle(fontSize: isMobile ? 6 : 8),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  2.  COMPANY INFO  +  INVOICE META GRID
// // ══════════════════════════════════════════════════════════
// // Widget buildCompanyAndMeta() {
// //   final isMobile = MediaQuery.of(context).size.width < 600;

// //   Widget metaCell({required Widget child, required int flex, bool lastCol = false}) {
// //     return Expanded(
// //       flex: flex,
// //       child: Container(
// //         padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
// //         decoration: BoxDecoration(
// //           border: Border(
// //             right: lastCol ? BorderSide.none : const BorderSide(width: 1, color: Colors.black),
// //             bottom: const BorderSide(width: 1, color: Colors.black),
// //           ),
// //         ),
// //         child: child,
// //       ),
// //     );
// //   }

// //   Widget metaRow({
// //     required String lbl1,
// //     required Widget val1,
// //     required String lbl2,
// //     required Widget val2,
// //   }) {
// //     return SizedBox(
// //       height: isMobile ? 32 : 40,
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.stretch,
// //         children: [
// //           metaCell(
// //             child: Text(lbl1, style: TextStyle(fontSize: isMobile ? 7 : 9, color: Colors.black54)),
// //             flex: 3,
// //           ),
// //           metaCell(child: val1, flex: 4),
// //           metaCell(
// //             child: Text(lbl2, style: TextStyle(fontSize: isMobile ? 7 : 9, color: Colors.black54)),
// //             flex: 3,
// //           ),
// //           metaCell(child: val2, flex: 4, lastCol: true),
// //         ],
// //       ),
// //     );
// //   }

// //   return Container(
// //     decoration: const BoxDecoration(
// //       border: Border(
// //         left: BorderSide(width: 1, color: Colors.black),
// //         right: BorderSide(width: 1, color: Colors.black),
// //         bottom: BorderSide(width: 1, color: Colors.black),
// //       ),
// //     ),
// //     child: Row(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Expanded(
// //           flex: 45,
// //           child: Container(
// //             decoration: const BoxDecoration(
// //               border: Border(right: BorderSide(width: 1, color: Colors.black)),
// //             ),
// //             padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8, vertical: isMobile ? 4 : 6),
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 if (logoImage != null)
// //                   Image(image: logoImage!, width: isMobile ? 120 : 180, height: isMobile ? 30 : 55, fit: BoxFit.contain)
// //                 else
// //                   Text('YOUR COMPANY NAME', style: TextStyle(fontSize: isMobile ? 11 : 15, fontWeight: FontWeight.w900)),
// //                 SizedBox(height: isMobile ? 2 : 3),
// //                 Text('19, Canal South Road, Paridhan Garment Park, SDF-II Module No. 203, Kolkata 700015',
// //                     style: TextStyle(fontSize: isMobile ? 7 : 9.5)),
// //                 SizedBox(height: isMobile ? 1 : 2),
// //                 coDetailRow('GSTIN/UIN: ', '19AAAXX1234Y1ZA', isMobile),
// //                 coDetailRow('State Name: ', 'West Bengal, Code : 19', isMobile),
// //                 coDetailRow('E-Mail: ', 'billing@yourcompany.com', isMobile),
// //               ],
// //             ),
// //           ),
// //         ),
// //         Expanded(
// //           flex: 55,
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.stretch,
// //             children: [
// //               metaRow(
// //                 lbl1: 'Invoice No.',
// //                 val1: TextField(
// //                   controller:_billNoController,
// //                   style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold),
// //                   decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
// //                 ),
// //                 lbl2: 'Dated',
// //                 val2: Row(
// //                   children: [
// //                     Expanded(
// //                       child: TextField(
// //                         controller: _dateController,
// //                         style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold),
// //                         decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero, hintText: 'ddMMyyyy'),
// //                       ),
// //                     ),
// //                     InkWell(onTap: _selectDate, child: Icon(Icons.calendar_today, size: isMobile ? 10 : 13, color: Colors.grey.shade600)),
// //                   ],
// //                 ),
// //               ),
// //               metaRow(
// //                 lbl1: 'Mode/Terms of Payment',
// //                 val1: const SizedBox.shrink(),
// //                 lbl2: 'Other References',
// //                 val2: const SizedBox.shrink(),
// //               ),
// //               metaRow(
// //                 lbl1: 'Despatched through',
// //                 val1: TextField(
// //                   controller: _lrNoController,
// //                   style: TextStyle(fontSize: FontWidget.getLRSize(_lrNoController.text, isMobile ? 7 : 9, 9)),
// //                   decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
// //                 ),
// //                 lbl2: 'Destination',
// //                 val2: _partyAutocomplete(),
// //               ),
// //               metaRow(
// //                 lbl1: 'Terms of Delivery',
// //                 val1: const SizedBox.shrink(),
// //                 lbl2: '',
// //                 val2: const SizedBox.shrink(),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ],
// //     ),
// //   );
// // }

// // Widget coDetailRow(String label, String value, bool isMobile) {
// //   return Padding(
// //     padding: const EdgeInsets.only(bottom: 1),
// //     child: RichText(
// //       text: TextSpan(
// //         style: TextStyle(fontSize: isMobile ? 7 : 9.5, color: Colors.black),
// //         children: [
// //           TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w600)),
// //           TextSpan(text: value),
// //         ],
// //       ),
// //     ),
// //   );
// // }

// // ── Helper: single meta table cell ──
// Widget _metaCell({
//   required Widget child,
//   required int flex,
//   bool lastCol = false,
// }) {
//   return Expanded(
//     flex: flex,
//     child: Container(
//       decoration: BoxDecoration(
//         border: Border(
//           bottom: const BorderSide(width: 1, color: Colors.black),
//           right:  lastCol
//               ? BorderSide.none
//               : const BorderSide(width: 1, color: Colors.black),
//         ),
//       ),
//       padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
//       child: child,
//     ),
//   );
// }

// // ── Helper: company detail row ──
// Widget _coDetailRow(String label, String value, bool isMobile) {
//   return Padding(
//     padding: const EdgeInsets.only(bottom: 1),
//     child: RichText(
//       text: TextSpan(
//         style: TextStyle(fontSize: isMobile ? 7 : 9.5, color: Colors.black),
//         children: [
//           TextSpan(text: '$label ', style: const TextStyle(fontWeight: FontWeight.w600)),
//           TextSpan(text: value),
//         ],
//       ),
//     ),
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  3.  CONSIGNEE / BUYER  (single unified party block)
// //      No more 3-party split — just one buyer entry
// // ══════════════════════════════════════════════════════════
// Widget _buildPartyBlock() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     padding: EdgeInsets.symmetric(
//       horizontal: isMobile ? 4 : 8,
//       vertical:   isMobile ? 4 : 8,
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // "M/s." + ledger autocomplete (same as original)
//         Row(
//           children: [
//             Text(
//               'M/s.',
//               style: TextStyle(
//                 fontSize:   isMobile ? 9 : 13,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             SizedBox(width: isMobile ? 4 : 10),
//             Expanded(child: _ledgerAutocomplete()),
//           ],
//         ),
//         Container(height: 0.5, color: Colors.black),
//         SizedBox(height: isMobile ? 3 : 6),

//         // Address
//         Row(
//           children: [
//             SizedBox(width: isMobile ? 26 : 42),
//             Expanded(
//               child: TextField(
//                 controller:  _clientAdressController,
//                 maxLines:    2,
//                 minLines:    1,
//                 style: TextStyle(
//                   fontSize:  FontWidget.getCitySize(_clientAdressController.text, 7, 9),
//                   overflow:  TextOverflow.ellipsis,
//                 ),
//                 readOnly: false,
//                 decoration: const InputDecoration(
//                   border:         InputBorder.none,
//                   isDense:        true,
//                   contentPadding: EdgeInsets.zero,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         Container(height: 0.5, color: Colors.black),
//         SizedBox(height: isMobile ? 3 : 6),

//         // City / Pincode / State
//         Row(
//           children: [
//             SizedBox(width: isMobile ? 26 : 42),
//             Expanded(
//               child: TextField(
//                 controller:  _clientCPSController,
//                 maxLines:    1,
//                 style: TextStyle(
//                   fontSize: FontWidget.getCitySize(_clientCPSController.text, 7, 9),
//                 ),
//                 readOnly: false,
//                 decoration: const InputDecoration(
//                   border:         InputBorder.none,
//                   isDense:        true,
//                   contentPadding: EdgeInsets.zero,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         Container(height: 0.5, color: Colors.black),
//         SizedBox(height: isMobile ? 3 : 6),

//         // GSTIN
//         Row(
//           children: [
//             Text(
//               'GSTIN. ',
//               style: TextStyle(
//                 fontSize:   isMobile ? 9 : 13,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             SizedBox(width: isMobile ? 3 : 10),
//             Expanded(
//               child: TextField(
//                 controller: _clientGstinController,
//                 style:      TextStyle(fontSize: isMobile ? 8 : 13),
//                 readOnly:   true,
//                 decoration: const InputDecoration(
//                   border:         InputBorder.none,
//                   isDense:        true,
//                   contentPadding: EdgeInsets.zero,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         Container(height: 0.5, color: Colors.black),
//       ],
//     ),
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  4.  PRODUCTS TABLE  (unchanged columns, Tally borders)
// //      Drop-in replaces the original SingleChildScrollView
// //      products block.  Same controllers as before.
// // ══════════════════════════════════════════════════════════
// Widget _buildTallyProductsTable() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;
//   final double rowH = isMobile ? 20 : 38;

//   // Header cell style
//   TextStyle hStyle = TextStyle(
//     fontSize:   isMobile ? 8 : 10,
//     fontWeight: FontWeight.bold,
//   );

//   Widget colHeader(String t) => Container(
//     height:    isMobile ? 24 : 32,
//     alignment: Alignment.center,
//     padding:   const EdgeInsets.all(2),
//     decoration: const BoxDecoration(
//       border: Border(bottom: BorderSide(width: 1, color: Colors.black)),
//     ),
//     child: Text(t, style: hStyle, textAlign: TextAlign.center),
//   );

//   Widget dataCell({
//     required Widget child,
//     BorderSide right = const BorderSide(width: 1, color: Colors.black),
//   }) =>
//       Container(
//         height:    rowH,
//         alignment: Alignment.center,
//         decoration: BoxDecoration(border: Border(right: right)),
//         padding:   const EdgeInsets.symmetric(horizontal: 3),
//         child: child,
//       );

//   TextField tfCell(TextEditingController ctrl, {bool readOnly = false, double? fs}) =>
//       TextField(
//         controller: ctrl,
//         style:     TextStyle(fontSize: fs ?? (isMobile ? 8 : 11)),
//         readOnly:  readOnly,
//         textAlign: TextAlign.center,
//         decoration: const InputDecoration(
//           border:         InputBorder.none,
//           isDense:        true,
//           contentPadding: EdgeInsets.zero,
//         ),
//       );

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     child: Table(
//       columnWidths: {
//         0: FixedColumnWidth(isMobile ? 22  : 32),   // No.
//         1: const FlexColumnWidth(4),                  // Description
//         2: FixedColumnWidth(isMobile ? 38  : 60),   // HSN
//         3: FixedColumnWidth(isMobile ? 34  : 60),   // Qty
//         4: FixedColumnWidth(isMobile ? 32  : 55),   // Rate
//         5: FixedColumnWidth(isMobile ? 28  : 40),   // per
//         if (_selectedFormat == 2)
//           6: FixedColumnWidth(isMobile ? 36 : 55),  // Disc.%
//         7: FixedColumnWidth(isMobile ? 54  : 80),   // Amount
//       },
//       border: TableBorder(
//         top:            const BorderSide(width: 1, color: Colors.black),
//         bottom:         const BorderSide(width: 1, color: Colors.black),
//         left:           const BorderSide(width: 1, color: Colors.black),
//         right:          const BorderSide(width: 1, color: Colors.black),
//         verticalInside: const BorderSide(width: 1, color: Colors.black),
//         horizontalInside: const BorderSide(width: 1, color: Colors.black),
//       ),
//       children: [
//         // ── HEADER ROW ──
//         TableRow(
//           children: [
//             colHeader('Sl\nNo.'),
//             colHeader('Description of Goods'),
//             colHeader('HSN/\nSAC'),
//             colHeader('Quantity'),
//             colHeader('Rate'),
//             colHeader('per'),
//             if (_selectedFormat == 2) colHeader('Disc.\n%'),
//             colHeader('Amount'),
//           ],
//         ),

//         // ── PRODUCT ROWS ──
//         ...products.asMap().entries.map((entry) {
//           final idx  = entry.key;
//           final prod = entry.value;
//           return TableRow(
//             children: [
//               // No.
//               Container(
//                 height: rowH,
//                 alignment: Alignment.center,
//                 child: Text('${idx + 1}', style: TextStyle(fontSize: isMobile ? 8 : 11)),
//               ),
//               // Description
//               Container(
//                 height:  rowH,
//                 padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
//                 alignment: Alignment.centerLeft,
//                 child: TextField(
//                   controller: prod.descriptionController,
//                   style: TextStyle(
//                     fontSize: FontWidget.getProductDescriptSize(
//                       prod.descriptionController.text,
//                       isMobile ? 7 : 10, 10,
//                     ),
//                   ),
//                   readOnly: false,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//               // HSN
//               Container(
//                 height:    rowH,
//                 alignment: Alignment.center,
//                 padding:   const EdgeInsets.all(2),
//                 child: TextField(
//                   controller: prod.hsnController,
//                   style: TextStyle(
//                     fontSize: FontWidget.getHSNSize(prod.hsnController.text, isMobile ? 7 : 9, 9),
//                   ),
//                   textAlign: TextAlign.center,
//                   readOnly: false,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//               // Qty
//               Container(
//                 height:    rowH,
//                 alignment: Alignment.center,
//                 padding:   const EdgeInsets.all(2),
//                 child: TextField(
//                   controller: prod.qtyController,
//                   style: TextStyle(
//                     fontSize: FontWidget.getQtySize(prod.qtyController.text, isMobile ? 8 : 10, 10),
//                   ),
//                   textAlign: TextAlign.center,
//                   readOnly: false,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//               // Rate
//               Container(
//                 height:    rowH,
//                 alignment: Alignment.center,
//                 padding:   const EdgeInsets.all(2),
//                 child: TextField(
//                   controller: prod.rateController,
//                   style: TextStyle(
//                     fontSize: FontWidget.getRateSize(prod.rateController.text, isMobile ? 8 : 10, 10),
//                   ),
//                   textAlign: TextAlign.center,
//                   readOnly: false,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//               // per (PCS)
//               Container(
//                 height:    rowH,
//                 alignment: Alignment.center,
//                 child: Text('PCS', style: TextStyle(fontSize: isMobile ? 7 : 9)),
//               ),
//               // Disc.% (only format 2)
//               if (_selectedFormat == 2)
//                 Container(
//                   height:    rowH,
//                   alignment: Alignment.center,
//                   padding:   const EdgeInsets.all(2),
//                   child: TextField(
//                     controller: prod.discountIntController,
//                     style: TextStyle(
//                       fontSize: FontWidget.getRateSize(prod.discountIntController.text, isMobile ? 8 : 10, 10),
//                     ),
//                     textAlign: TextAlign.center,
//                     readOnly: false,
//                     decoration: const InputDecoration(
//                       border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                     ),
//                   ),
//                 ),
//               // Amount
//               Container(
//                 height:    rowH,
//                 alignment: Alignment.centerRight,
//                 padding:   const EdgeInsets.symmetric(horizontal: 4),
//                 child: TextField(
//                   controller: prod.amountController,
//                   style: TextStyle(
//                     fontSize: FontWidget.getAmountSize(prod.amountController.text, isMobile ? 8 : 11, 10),
//                   ),
//                   textAlign: TextAlign.right,
//                   readOnly:  true,
//                   decoration: const InputDecoration(
//                     border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                   ),
//                 ),
//               ),
//             ],
//           );
//         }),
//       ],
//     ),
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  5.  TALLY-STYLE INLINE TOTALS ROWS
// //      Discount / Tax / RoundOff / Grand Total inside table
// // ══════════════════════════════════════════════════════════
// Widget _buildTallyTotalsBlock() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;

//   // Shared row builder
//   Widget summaryRow({
//     required String leftLabel,
//     String? rateText,
//     TextEditingController? rateCtrl,
//     required TextEditingController amtCtrl,
//     bool bold = false,
//     bool italic = false,
//     Color? bg,
//   }) {
//     final fs     = isMobile ? 8.0 : 11.0;
//     final style  = TextStyle(
//       fontSize:   fs,
//       fontWeight: bold ? FontWeight.bold : FontWeight.normal,
//       fontStyle:  italic ? FontStyle.italic : FontStyle.normal,
//     );
//     return Container(
//       decoration: BoxDecoration(
//         color: bg,
//         border: const Border(
//           left:   BorderSide(width: 1, color: Colors.black),
//           right:  BorderSide(width: 1, color: Colors.black),
//           bottom: BorderSide(width: 1, color: Colors.black),
//         ),
//       ),
//       child: Row(
//         children: [
//           // Label
//           Expanded(
//             flex: 5,
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
//               child: Text(leftLabel, style: style),
//             ),
//           ),
//           // Optional rate field / text
//           Container(
//             width: isMobile ? 50 : 72,
//             decoration: const BoxDecoration(
//               border: Border(left: BorderSide(width: 1, color: Colors.black)),
//             ),
//             padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
//             alignment: Alignment.center,
//             child: rateCtrl != null
//                 ? TextField(
//                     controller: rateCtrl,
//                     style: style.copyWith(fontSize: fs - 1),
//                     textAlign: TextAlign.center,
//                     readOnly: false,
//                     decoration: const InputDecoration(
//                       border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//                     ),
//                   )
//                 : Text(rateText ?? '', style: style.copyWith(fontSize: fs - 1)),
//           ),
//           // Amount
//           Container(
//             width: isMobile ? 70 : 100,
//             decoration: const BoxDecoration(
//               border: Border(left: BorderSide(width: 1, color: Colors.black)),
//             ),
//             padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
//             alignment: Alignment.centerRight,
//             child: TextField(
//               controller: amtCtrl,
//               style: style.copyWith(
//                 fontSize: FontWidget.getFooterSize(amtCtrl.text, isMobile ? 8 : 11, 8),
//               ),
//               textAlign: TextAlign.right,
//               readOnly: false,
//               decoration: const InputDecoration(
//                 border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   return Column(
//     children: [
//       // Sub-total (right-aligned, spans full width)
//       Container(
//         decoration: const BoxDecoration(
//           border: Border(
//             left:   BorderSide(width: 1, color: Colors.black),
//             right:  BorderSide(width: 1, color: Colors.black),
//             bottom: BorderSide(width: 1, color: Colors.black),
//           ),
//         ),
//         padding: EdgeInsets.symmetric(horizontal: 6, vertical: isMobile ? 2 : 3),
//         alignment: Alignment.centerRight,
//         child: TextField(
//           controller: _totalController,
//           style: TextStyle(fontSize: isMobile ? 8 : 11),
//           textAlign: TextAlign.right,
//           readOnly: false,
//           decoration: const InputDecoration(
//             border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
//           ),
//         ),
//       ),

//       // Discount (format != 2 only)
//       if (_selectedFormat != 2)
//         summaryRow(
//           leftLabel: 'Less :   DISCOUNT ALLOWED',
//           rateCtrl:  _discountAllController,
//           amtCtrl:   _discountedAmountController,
//           italic:    true,
//           bold:      true,
//         ),

//       // Taxable Amt (format != 2 only)
//       if (_selectedFormat != 2)
//         summaryRow(
//           leftLabel: 'Taxable Amount',
//           amtCtrl:   _taxableAmountController,
//         ),

//       // SGST
//       if (_sgstController.text.isNotEmpty)
//         summaryRow(
//           leftLabel: 'SGST',
//           rateCtrl:  _sgstController,
//           amtCtrl:   _sgstAmountController,
//           italic:    true,
//           bold:      true,
//         ),

//       // CGST
//       if (_cgstController.text.isNotEmpty)
//         summaryRow(
//           leftLabel: 'CGST',
//           rateCtrl:  _cgstController,
//           amtCtrl:   _cgstAmountController,
//           italic:    true,
//           bold:      true,
//         ),

//       // IGST
//       summaryRow(
//         leftLabel: 'INTEGRATED GST@',
//         rateCtrl:  _igstController,
//         amtCtrl:   _igstAmountController,
//         italic:    true,
//         bold:      true,
//       ),

//       // Round off
//       summaryRow(
//         leftLabel: 'Less :  ROUNDED OFF',
//         amtCtrl:   _roundoffController,
//       ),

//       // Grand Total
//       Container(
//         decoration: const BoxDecoration(
//           border: Border(
//             left:   BorderSide(width: 1, color: Colors.black),
//             right:  BorderSide(width: 1, color: Colors.black),
//             bottom: BorderSide(width: 1, color: Colors.black),
//           ),
//         ),
//         child: Row(
//           children: [
//             Expanded(
//               flex: 3,
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
//                 child: Text(
//                   'Total',
//                   style: TextStyle(
//                     fontSize:   isMobile ? 9 : 13,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//      Expanded(
//   flex: 2,
//   child: Container(
//     decoration: const BoxDecoration(
//       border: Border(left: BorderSide(width: 1, color: Colors.black)),
//     ),
//     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
//     alignment: Alignment.centerRight,
//     child: Row(
//       children: [
//         Text(
//           '₹',
//           style: TextStyle(
//             fontSize: isMobile ? 9 : 13,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         const SizedBox(width: 4),
//         Expanded(
//           child: TextField(
//             controller: _grandTotalController,
//             style: TextStyle(
//               fontSize: FontWidget.getFooterSize(
//                 _grandTotalController.text,
//                 isMobile ? 9 : 13,
//                 9,
//               ),
//               fontWeight: FontWeight.bold,
//             ),
//             textAlign: TextAlign.right,
//             readOnly: false,
//             decoration: const InputDecoration(
//               border: InputBorder.none,
//               isDense: true,
//               contentPadding: EdgeInsets.zero,
//             ),
//           ),
//         ),
//       ],
//     ),
//   ),
// ),  ],
//         ),
//       ),
//     ],
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  6.  AMOUNT IN WORDS + E.&O.E. BAR
// // ══════════════════════════════════════════════════════════
// Widget _buildAmountWords() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;
//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8, vertical: isMobile ? 2 : 4),
//     child: Row(
//       crossAxisAlignment: CrossAxisAlignment.baseline,
//       textBaseline: TextBaseline.alphabetic,
//       children: [
//         Text(
//           'Amount Chargeable (in words)',
//           style: TextStyle(fontSize: isMobile ? 7 : 9, color: Colors.black54),
//         ),
//         const SizedBox(width: 8),
//         Expanded(
//           child: Text(
//             convertToWords(
//               _grandTotalController.text.isEmpty ? '0' : _grandTotalController.text,
//             ),
//             style: TextStyle(fontSize: isMobile ? 8 : 11, fontWeight: FontWeight.bold),
//           ),
//         ),
//         Text(
//           'E. & O.E',
//           style: TextStyle(fontSize: isMobile ? 7 : 9, fontStyle: FontStyle.italic),
//         ),
//       ],
//     ),
//   );
// }

// // ══════════════════════════════════════════════════════════
// //  7.  HSN/SAC TAX SUMMARY TABLE
// // ══════════════════════════════════════════════════════════
// Widget _buildHsnSummary() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         // Header label row
//         Container(
//           decoration: const BoxDecoration(
//             border: Border(bottom: BorderSide(width: 1, color: Colors.black)),
//           ),
//           padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8, vertical: isMobile ? 2 : 3),
//           child: Text(
//             'HSN/SAC',
//             style: TextStyle(
//               fontSize:  isMobile ? 8 : 10,
//               fontWeight: FontWeight.bold,
//               decoration: TextDecoration.underline,
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ),
//         // The actual summary table
//         Table(
//           border: TableBorder(
//             horizontalInside: const BorderSide(width: 1, color: Colors.black),
//             verticalInside:   const BorderSide(width: 1, color: Colors.black),
//             bottom:           const BorderSide(width: 1, color: Colors.black),
//           ),
//           columnWidths: const {
//             0: FlexColumnWidth(2),
//             1: FlexColumnWidth(3),
//             2: FlexColumnWidth(2),
//             3: FlexColumnWidth(3),
//             4: FlexColumnWidth(3),
//           },
//           children: [
//             TableRow(
//               children: [
//                 _hsnTh('HSN/SAC'),
//                 _hsnTh('Taxable Value'),
//                 _hsnTh('IGST\nRate'),
//                 _hsnTh('IGST\nAmount'),
//                 _hsnTh('Total Tax\nAmount'),
//               ],
//             ),
//             // Data row — using IGST values from existing controllers
//             TableRow(
//               children: [
//                 _hsnTd('620319'),
//                 _hsnTdCtrl(_taxableAmountController),
//                 _hsnTdCtrl(_igstController, suffix: '%'),
//                 _hsnTdCtrl(_igstAmountController),
//                 _hsnTdCtrl(_igstAmountController),
//               ],
//             ),
//             // Total row
//             TableRow(
//               children: [
//                 _hsnTd('Total', bold: true),
//                 _hsnTdCtrl(_taxableAmountController, bold: true),
//                 _hsnTd(''),
//                 _hsnTdCtrl(_igstAmountController, bold: true),
//                 _hsnTdCtrl(_igstAmountController, bold: true),
//               ],
//             ),
//           ],
//         ),
//         // Tax amount in words
//         Padding(
//           padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8, vertical: isMobile ? 2 : 4),
//           child: RichText(
//             text: TextSpan(
//               style: TextStyle(fontSize: isMobile ? 8 : 10, color: Colors.black),
//               children: [
//                 const TextSpan(text: 'Tax Amount (in words) : '),
//                 TextSpan(
//                   text: convertToWords(
//                     _igstAmountController.text.isEmpty ? '0' : _igstAmountController.text,
//                   ),
//                   style: const TextStyle(fontWeight: FontWeight.bold),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }

// Widget _hsnTh(String t) => Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
//       child: Text(t,
//           style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
//           textAlign: TextAlign.center),
//     );

// Widget _hsnTd(String t, {bool bold = false}) => Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
//       child: Text(t,
//           style: TextStyle(
//               fontSize: 9,
//               fontWeight: bold ? FontWeight.bold : FontWeight.normal),
//           textAlign: TextAlign.center),
//     );

// Widget _hsnTdCtrl(TextEditingController c, {bool bold = false, String suffix = ''}) =>
//     Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
//       child: TextField(
//         controller: c,
//         readOnly: true,
//         style: TextStyle(
//             fontSize: 9, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
//         textAlign: TextAlign.center,
//         decoration: InputDecoration(
//           border: InputBorder.none,
//           isDense: true,
//           contentPadding: EdgeInsets.zero,
//           suffixText: suffix,
//         ),
//       ),
//     );

// // ══════════════════════════════════════════════════════════
// //  8.  FOOTER: BANK + DECLARATION + TERMS + SIGNATURE
// //      (replaces original _buildTermsAndSign())
// // ══════════════════════════════════════════════════════════
// Widget _buildTallyFooter() {
//   final isMobile = MediaQuery.of(context).size.width <= 600;

//   return Container(
//     decoration: const BoxDecoration(
//       border: Border(
//         left:   BorderSide(width: 1, color: Colors.black),
//         right:  BorderSide(width: 1, color: Colors.black),
//         bottom: BorderSide(width: 1, color: Colors.black),
//       ),
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         // ── Top row: Declaration / Terms  |  Bank + Signature ──
//         Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // LEFT: Declaration + Terms
//               Expanded(
//                 flex: 45,
//                 child: Container(
//                   decoration: const BoxDecoration(
//                     border: Border(right: BorderSide(width: 1, color: Colors.black)),
//                   ),
//                   padding: EdgeInsets.all(isMobile ? 4 : 8),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         'Declaration',
//                         style: TextStyle(
//                           fontSize:   isMobile ? 8 : 11,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       SizedBox(height: isMobile ? 1 : 2),
//                       Text(
//                         'We declare that this invoice shows the actual price '
//                         'of the goods described and that all particulars are '
//                         'true and correct.',
//                         style: TextStyle(fontSize: isMobile ? 7 : 9.5),
//                       ),
//                       SizedBox(height: isMobile ? 4 : 8),
//                       Text(
//                         'Terms & Conditions :',
//                         style: TextStyle(
//                           fontSize:   isMobile ? 8 : 11,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       SizedBox(height: isMobile ? 1 : 2),
//                       ...const [
//                         '> Goods Once Sold Will Not Be Accepted Back.',
//                         '> Payment by Aangadiya Will Not Be Accepted.',
//                         '> If payment after 45 days, 24% interest will be charged.',
//                         '> Sunday & All Holidays Are Closed.',
//                         '> Subject To Ahmedabad Jurisdiction.',
//                       ].map((t) => Text(t, style: TextStyle(fontSize: isMobile ? 6.5 : 9.5))),
//                       SizedBox(height: isMobile ? 6 : 10),
//                       Text(
//                         "Customer's Seal and Signature",
//                         style: TextStyle(fontSize: isMobile ? 7 : 9.5, fontStyle: FontStyle.italic),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),

//               // RIGHT: Bank Details + Authorised Signatory
//               Expanded(
//                 flex: 55,
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     // Bank block
//                     Container(
//                       decoration: const BoxDecoration(
//                         border: Border(bottom: BorderSide(width: 1, color: Colors.black)),
//                       ),
//                       padding: EdgeInsets.all(isMobile ? 4 : 8),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             "Company's Bank Details",
//                             style: TextStyle(
//                               fontSize:   isMobile ? 8 : 11,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           SizedBox(height: isMobile ? 2 : 4),
//                           _bankRow('Bank Name', 'IndusInd Bank', isMobile),
//                           _bankRow('A/c No.',   '201002144291',  isMobile),
//                           _bankRow('Branch & IFS Code',
//                               'Burrabazar Branch & INDB0000082', isMobile),
//                         ],
//                       ),
//                     ),
//                     // Signatory block
//                     Expanded(
//                       child: Padding(
//                         padding: EdgeInsets.all(isMobile ? 4 : 8),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.end,
//                           children: [
//                             Text(
//                               'for YOUR COMPANY NAME',
//                               style: TextStyle(
//                                 fontSize:   isMobile ? 8 : 11,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             SizedBox(height: isMobile ? 4 : 8),
//                             // Logo or stamp
//                             if (logoImage != null)
//                               Image(
//                                 image:  logoImage!,
//                                 width:  isMobile ? 70 : 100,
//                                 height: isMobile ? 25 : 45,
//                                 fit:    BoxFit.contain,
//                               )
//                             else
//                               SizedBox(
//                                 width:  isMobile ? 70 : 100,
//                                 height: isMobile ? 25 : 45,
//                               ),
//                             SizedBox(height: isMobile ? 2 : 4),
//                             Text(
//                               'Authorised Signatory',
//                               style: TextStyle(fontSize: isMobile ? 7 : 10),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
        

//         Container(
//           decoration: const BoxDecoration(
//             border: Border(top: BorderSide(width: 1, color: Colors.black)),
//           ),
//           padding: EdgeInsets.symmetric(vertical: isMobile ? 4 : 6),
//           alignment: Alignment.center,
//           child: Column(
//             children: [
//               Text(
//                 'SUBJECT TO KOLKATA JURISDICTION',
//                 style: TextStyle(fontSize: isMobile ? 7 : 9.5),
//               ),
//               Text(
//                 'This is a Computer Generated Invoice',
//                 style: TextStyle(
//                   fontSize:   isMobile ? 7 : 9.5,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

// Widget _bankRow(String label, String value, bool isMobile) => Padding(
//       padding: const EdgeInsets.only(bottom: 1),
//       child: RichText(
//         text: TextSpan(
//           style: TextStyle(fontSize: isMobile ? 7 : 9.5, color: Colors.black),
//           children: [
//             TextSpan(text: '$label : ', style: const TextStyle(fontWeight: FontWeight.w600)),
//             TextSpan(text: value),
//           ],
//         ),
//       ),
//     );


// // @override
// // Widget build(BuildContext context) {
// //   final isMobile = MediaQuery.of(context).size.width <= 600;

// //   return Shortcuts(
// //     shortcuts: <LogicalKeySet, Intent>{
// //       LogicalKeySet(LogicalKeyboardKey.enter):       const NextFocusIntent(),
// //       LogicalKeySet(LogicalKeyboardKey.numpadEnter): const NextFocusIntent(),
// //       LogicalKeySet(LogicalKeyboardKey.tab):         const NextFocusIntent(),
// //       LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.enter):
// //           const PreviousFocusIntent(),
// //       LogicalKeySet(LogicalKeyboardKey.shift, LogicalKeyboardKey.tab):
// //           const PreviousFocusIntent(),
// //     },
// //     child: Actions(
// //       actions: <Type, Action<Intent>>{
// //         NextFocusIntent: CallbackAction<NextFocusIntent>(onInvoke: (intent) {
// //           final currentFocus = FocusManager.instance.primaryFocus;
// //           if (currentFocus?.context?.widget is TextField) {
// //             final textField = currentFocus?.context?.widget as TextField;
// //             final isAmountField =
// //                 products.any((p) => p.amountController == textField.controller);
// //             final isLastProduct = products.isNotEmpty &&
// //                 textField.controller == products.last.amountController;
// //             if (isAmountField && isLastProduct) {
// //               _addNewProductRow();
// //               Future.delayed(const Duration(milliseconds: 100), () {
// //                 FocusManager.instance.primaryFocus?.nextFocus();
// //               });
// //               return null;
// //             }
// //           }
// //           FocusManager.instance.primaryFocus?.nextFocus();
// //           return null;
// //         }),
// //         PreviousFocusIntent:
// //             CallbackAction<PreviousFocusIntent>(onInvoke: (_) {
// //           FocusManager.instance.primaryFocus?.previousFocus();
// //           return null;
// //         }),
// //       },
// //       child: Focus(
// //         autofocus: true,
// //         child: Scaffold(
// //           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
// //           body: Stack(
// //             children: [
// //               Form(
// //                 key: _formKey,
// //                 child: SingleChildScrollView(
// //                   padding: isMobile
// //                       ? const EdgeInsets.only(top: 20)
// //                       : const EdgeInsets.all(10),
// //                   child: Column(
// //                     children: [
// //                       Center(
// //                         child: Container(
// //                           width: 800,
// //                           padding: isMobile
// //                               ? const EdgeInsets.all(5)
// //                               : const EdgeInsets.all(20),
// //                           decoration: BoxDecoration(
// //                             color: const Color.fromARGB(215, 252, 252, 252),
// //                             border:
// //                                 Border.all(width: 1, color: Colors.black),
// //                             borderRadius: BorderRadius.circular(15),
// //                           ),
// //                           child: Column(
// //                             crossAxisAlignment: CrossAxisAlignment.stretch,
// //                             children: [
// //                               _buildTallyHeader(),

// //                               buildCompanyAndMeta(),

// //                               _buildPartyBlock(),

// //                               SizedBox(height: isMobile ? 4 : 0),

// //                               _buildTallyProductsTable(),

// //                               _buildTallyTotalsBlock(),
// //                               _buildAmountWords(),

// //                               _buildHsnSummary(),

// //                               SizedBox(height: isMobile ? 4 : 10),

// //                               _buildTallyFooter(),
// //                             ],
// //                           ),
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               ),
// //             ],
// //           ),

// //            bottomNavigationBar: SafeArea(
// //             child: Padding(
// //               padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
// //               child: ClipRRect(
// //                 borderRadius: BorderRadius.circular(10),
// //                 child: BackdropFilter(
// //                   filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
// //                   child: Row(
// //                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                     children: [
// //                       _navBtn('Import',   _importFromPdf, context),
// //                       const SizedBox(width: 4),
// //                       _navBtn('Generate', _generateBill,  context),
// //                       const SizedBox(width: 4),
// //                       _navBtn('Reload',   () => setState(() {}), context),
// //                       const SizedBox(width: 4),
// //                       _navBtn('Reset',    _clearForm,     context),
// //                     ],
// //                   ),
// //                 ),
// //               ),
// //             ),
// //           ),
// //         ),
// //       ),
// //     ),
// //   );
// // }

// Widget navBtn(String label, VoidCallback onTap, BuildContext context) {
//   return GestureDetector(
//     onTap: onTap,
//     child: Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
//       decoration: BoxDecoration(
//         border: Border.all(
//           width: 1,
//           color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
//         ),
//         borderRadius: BorderRadius.circular(10),
//       ),
     
//       child: Text(
//         label,
//         textAlign: TextAlign.center,
//         style: TextStyle(
//           fontSize: 15,
//           color: Theme.of(context).colorScheme.onSurface,
//         ),
//       ),
//     ),
//   );
// }}

// class ProductData {
//   final String description;
//   final String hsn;
//   final String qty;
//   final String box;
//   final String rate;
//   final String amount;

//   ProductData({
//     required this.description,
//     required this.hsn,
//     required this.qty,
//     required this.box,
//     required this.rate,
//     required this.amount,
//   });
// }
