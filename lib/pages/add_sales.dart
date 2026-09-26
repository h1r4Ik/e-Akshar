import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/utils/pdf_generator.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math' as math;
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

String _extractTextFromPdfBytes(Uint8List bytes) {
  final PdfDocument document = PdfDocument(inputBytes: bytes);
  final PdfTextExtractor extractor = PdfTextExtractor(document);
  String pdfText = '';
  final pageCount = document.pages.count;
  for (int pageIndex = 0; pageIndex < pageCount; pageIndex++) {
    try {
      final pageText = extractor.extractText(startPageIndex: pageIndex);
      pdfText += '\n--- PAGE ${pageIndex + 1} ---\n$pageText';
    } catch (_) {}
  }
  document.dispose();
  return pdfText;
}

class ApiKeyManager {
  static final ApiKeyManager _instance = ApiKeyManager._internal();
  factory ApiKeyManager() => _instance;
  ApiKeyManager._internal();

  final List<String> _apiKeys = [
    dotenv.env['GEMINI_API_KEY_4'] ?? '',
    dotenv.env['GEMINI_API_KEY_5'] ?? '',
    dotenv.env['GEMINI_API_KEY_6'] ?? '',
    dotenv.env['GEMINI_API_KEY_1'] ?? '',
    dotenv.env['GEMINI_API_KEY_2'] ?? '',
    dotenv.env['GEMINI_API_KEY_3'] ?? '',
    dotenv.env['VISION_API_KEY_1'] ?? '',
  ];
  int _currentIndex = 0;
  final Set<int> _exhaustedIndices = <int>{};

  String getNextKey() {
    // Skip exhausted keys, cycle through available ones
    int start = _currentIndex;
    do {
      if (!_exhaustedIndices.contains(_currentIndex)) {
        String key = _apiKeys[_currentIndex];
        _currentIndex = (_currentIndex + 1) % _apiKeys.length;
        return key;
      }
      _currentIndex = (_currentIndex + 1) % _apiKeys.length;
    } while (_currentIndex != start);

    // All exhausted - throw or handle
    throw Exception('All API keys exhausted');
  }

  void markExhausted(String failedKey) {
    int index = _apiKeys.indexOf(failedKey);
    if (index != -1) _exhaustedIndices.add(index);
  }

  // Reset daily (call via Timer at midnight PT or on app start if quota resets)
  void resetExhausted() => _exhaustedIndices.clear();
}

class ModelManager {
  static final ModelManager _instance = ModelManager._internal();
  factory ModelManager() => _instance;
  ModelManager._internal();

  final List<String> _models = [
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-1.5-flash',
    'gemini-3.1-pro-preview',
  ];

  int _currentIndex = 0;
  final Set<int> _exhaustedIndices = <int>{};

  String getCurrentModel() => _models[_currentIndex];

  String getNextModel() {
    // Skip exhausted models, cycle through available ones
    int start = _currentIndex;
    do {
      if (!_exhaustedIndices.contains(_currentIndex)) {
        String model = _models[_currentIndex];
        _currentIndex = (_currentIndex + 1) % _models.length;
        return model;
      }
      _currentIndex = (_currentIndex + 1) % _models.length;
    } while (_currentIndex != start);

    // All exhausted - reset and try again
    _exhaustedIndices.clear();
    String model = _models[_currentIndex];
    _currentIndex = (_currentIndex + 1) % _models.length;
    return model;
  }

  void markExhausted(String failedModel) {
    int index = _models.indexOf(failedModel);
    if (index != -1) {
      _exhaustedIndices.add(index);
      debugPrint('Model $failedModel marked as exhausted');
    }
  }

  void resetExhausted() => _exhaustedIndices.clear();
}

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
    final desc = descriptionController.text.trim();
    final hsn = hsnController.text.trim();
    final qty = qtyController.text.trim();
    final box = boxController.text.trim();
    final discount = discountIntController.text.trim();
    final rate = rateController.text.trim();
    final amount = amountController.text.trim();

    return {
      'description': desc,
      'hsn': hsn,
      'qty': qty.isNotEmpty ? qty : '',
      'box': box,
      'discountInt': discount.isNotEmpty ? discount : '0',
      'rate': rate.isNotEmpty ? rate : '0',
      'amount': amount.isNotEmpty ? amount : '0',
    };
  }
}

class AddBills extends StatefulWidget {
  final String? billId;
  final Map<String, dynamic>? billData;
  final bool showAppBar;
  final File? scannedPdfFile;

  const AddBills({
    super.key,
    this.billId,
    this.billData,
    this.showAppBar = false,
    this.scannedPdfFile,
  });

  @override
  State<AddBills> createState() => _AddBillsState();
}

class _AddBillsState extends State<AddBills> {
  final _formKey = GlobalKey<FormState>();
  int _selectedFormat = 1;
  final _billNoController = TextEditingController();
  final _lrNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _partyController = TextEditingController();

  final _clientNameController = TextEditingController();
  final _clientGstinController = TextEditingController();
  final _clientAdressController = TextEditingController();
  final _clientCityController = TextEditingController();
  final _clientPinController = TextEditingController();
  final _clientStateController = TextEditingController();
  final ScrollController _productScrollController = ScrollController();
  final _clientCPSController = TextEditingController();

  final _discountAllController = TextEditingController(text: '0');
  final _discountedAmountController = TextEditingController();
  final _totalController = TextEditingController(text: '0');
  final _sgstController = TextEditingController(text: '2.5');
  final _sgstAmountController = TextEditingController();
  final _cgstAmountController = TextEditingController();
  final _igstAmountController = TextEditingController();
  final _cgstController = TextEditingController(text: '2.5');
  final _igstController = TextEditingController(text: '0');
  final _roundoffController = TextEditingController(text: '0.00');
  final _grandTotalController = TextEditingController(text: '0');
  final _taxableAmountController = TextEditingController(text: '0');

  String _accountId = '';
  String accountName = '';
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

  late final VoidCallback _syncLedgerAutocompleteListener;
  late final VoidCallback _syncPartyAutocompleteListener;

  void _handleAccountSwitch(String accountId) {
    if (_accountId == accountId) return;
    setState(() {
      _accountId = accountId;
      _ledgers = [];
      _isLoadingClients = true;
      _autocompleteController?.removeListener(_syncLedgerAutocompleteListener);
      _autocompleteController?.dispose();
      _autocompleteController = null;
      _partyAutocompleteController
          ?.removeListener(_syncPartyAutocompleteListener);
      _partyAutocompleteController?.dispose();
      _partyAutocompleteController = null;
      _selectedParentFolder = 'Uncategorized';
      logoData = null;
      voucherLogoImage = null;

      _accountGstin = '';
      Future.delayed(const Duration(milliseconds: 500));
    });
    _loadBranding(accountId);
    _loadLedgers();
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

  Future<String> _callGeminiForText(
    String prompt, {
    Uint8List? inlineData,
    String mimeType = 'image/png',
    int maxRetries = 3,
  }) async {
    String? lastError;

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final apiKey = ApiKeyManager().getNextKey();
        final model = ModelManager().getNextModel();

        final parts = <Map<String, dynamic>>[
          {'text': prompt},
          if (inlineData != null)
            {
              'inlineData': {
                'mimeType': mimeType,
                'data': base64Encode(inlineData),
              }
            },
        ];

        final response = await http
            .post(
              Uri.parse(
                  'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': parts,
                  }
                ],
                'generationConfig': {
                  'temperature': 0,
                  'topP': 1,
                  'topK': 1,
                  'maxOutputTokens': 8192,
                },
              }),
            )
            .timeout(const Duration(seconds: 180));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final candidates = data['candidates'] as List<dynamic>?;
          if (candidates == null || candidates.isEmpty) {
            return '';
          }

          final candidate = candidates.first as Map<String, dynamic>;
          final content = candidate['content'] as Map<String, dynamic>?;
          final responseParts = content?['parts'] as List<dynamic>?;
          final text = responseParts
                  ?.map((part) =>
                      (part as Map<String, dynamic>)['text'] as String? ?? '')
                  .join('\n')
                  .trim() ??
              '';

          if (text.isNotEmpty) {
            ApiKeyManager().resetExhausted();
            return text;
          }
          return '';
        }

        if (response.statusCode == 429) {
          ApiKeyManager().markExhausted(apiKey);
          ModelManager().markExhausted(model);
          await Future.delayed(const Duration(seconds: 10));
          lastError = '429 quota exceeded';
          continue;
        }

        if (response.statusCode == 400) {
          ModelManager().markExhausted(model);
          lastError = '400 bad request';
          continue;
        }

        if (response.statusCode == 401 || response.statusCode == 403) {
          ApiKeyManager().markExhausted(apiKey);
          lastError = '${response.statusCode} auth failure';
          continue;
        }

        lastError = 'Unexpected status ${response.statusCode}';
      } catch (e) {
        lastError = e.toString();
      }
    }

    debugPrint('Gemini text extraction failed: $lastError');
    return '';
  }

  String _selectedParentFolder = 'Uncategorized';
  String _selectedVoucherType = 'Sales';
  // Add these variables to state class
  File? _selectedPdf;
  bool _isProcessingPdf = false;
  bool _isGeneratingPdf = false;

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
  TextEditingController? _partyAutocompleteController;
  bool _partyAutocompletePrefilled = false;
  bool _ledgerAutocompletePrefilled = false;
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

  Future<void> _loadBranding(String accountId) async {
    try {
      final accountDoc = await FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .get();
      final accountData = accountDoc.data() ?? {};
      final gstin =
          (accountData['gstin'] ?? accountData['salesTaxNo'] ?? '').toString();
      final bank = (accountData['bank'] ?? '').toString();
      final bankAc = (accountData['bankAc'] ?? '').toString();
      final ifsc = (accountData['ifsc'] ?? '').toString();
      final name =
          (accountData['name'] ?? accountData['companyName'] ?? '').toString();
      final address =
          (accountData['address'] ?? accountData['location'] ?? '').toString();
      final contactNo = (accountData['contactNo'] ??
              accountData['phone'] ??
              accountData['mobile'] ??
              '')
          .toString();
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
      _autoCalculateGstRate();
    } catch (e) {
      debugPrint(' Error loading branding: $e');
    }
  }

  List<Map<String, dynamic>> _ledgers = [];
  List<Product> products = [];
  TextEditingController? _demoController;

  @override
  void initState() {
    super.initState();
    _syncLedgerAutocompleteListener = () {
      final controller = _autocompleteController;
      if (controller != null && _clientNameController.text != controller.text) {
        _clientNameController.text = controller.text;
      }
    };
    _syncPartyAutocompleteListener = () {
      final controller = _partyAutocompleteController;
      if (controller != null && _partyController.text != controller.text) {
        _partyController.text = controller.text;
      }
    };
    _loadBranding(_accountId);

    // Default date
    _dateController.text = DateFormat('dd/MM/yyyy').format(DateTime.now());
    _demoController = TextEditingController();
    // Start with few rows like tally
    products = [Product()];
    _setupProductListeners(products[0]);

    _discountAllController.addListener(_calculateTotal);
    _sgstController.addListener(_calculateGrandTotal);
    _cgstController.addListener(_calculateGrandTotal);
    _igstController.addListener(_calculateGrandTotal);
    _clientGstinController.addListener(_autoCalculateGstRate);

    _loadLedgers();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isEditMode && widget.billData != null) {
        _loadBillData(widget.billData!);
      } else {
        _getNextBillNumber();
      }

      if (widget.scannedPdfFile != null) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            _processFile(widget.scannedPdfFile!, 'pdf');
          }
        });
      }
    });
  }

  static String _numberToWords(int number) {
    if (number == 0) return 'Zero';

    const units = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine'
    ];
    const teens = [
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen'
    ];
    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety'
    ];

    String words = '';

    if (number >= 10000000) {
      words += '${_numberToWords(number ~/ 10000000)} Crore ';
      number %= 10000000;
    }
    if (number >= 100000) {
      words += '${_numberToWords(number ~/ 100000)} Lakh ';
      number %= 100000;
    }
    if (number >= 1000) {
      words += '${_numberToWords(number ~/ 1000)} Thousand ';
      number %= 1000;
    }
    if (number >= 100) {
      words += '${_numberToWords(number ~/ 100)} Hundred ';
      number %= 100;
    }
    if (number >= 20) {
      words += '${tens[number ~/ 10]} ';
      number %= 10;
    }
    if (number >= 10) {
      words += '${teens[number - 10]} ';
      number = 0;
    }
    if (number > 0) {
      words += '${units[number]} ';
    }

    return words.trim();
  }

  static String convertToWords(String amount) {
    double num = double.tryParse(amount) ?? 0;
    int rupees = num.floor();
    int paise = ((num - rupees) * 100).round();

    String words = '${_numberToWords(rupees)} Rupees';
    if (paise > 0) {
      words += ' and ${_numberToWords(paise)} Paise';
    }
    words += ' Only';
    return words;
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
    await Future.delayed(const Duration(milliseconds: 500));
    try {
      final snapshot = await _accountCollection('ledgers').get();

      setState(() {
        _ledgers = snapshot.docs.map((doc) {
          final data = doc.data();

          return {
            'name': data['name']?.toString() ?? 'Unknown',
            'gstin': data['salesTaxNo']?.toString() ?? '',
            'address': data['address']?.toString() ?? '',
            'city': data['city']?.toString() ?? '',
            'pin': data['pin']?.toString() ?? '',
            'state': data['state']?.toString() ?? '',
            'billFormat': data['billFormat'],
            'parentFolder': data['parentFolder']?.toString() ?? 'Uncategorized',
          };
        }).toList()
          ..sort((a, b) => (a['name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo((b['name'] ?? '').toString().toLowerCase()));
        _isLoadingClients = false;
        debugPrint('ledgers loaded successfully!');
      });
    } catch (e) {
      setState(() => _isLoadingClients = false);
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Ledgers could not be loaded!',
        type: SnackBarType.error,
      );
    }
  }

  Future<Map<String, dynamic>> callGeminiApi(
    String prompt, {
    int maxRetries = 5,
  }) async {
    String? lastError;
    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        String apiKey = ApiKeyManager().getNextKey();
        final url = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey');

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ],
          }),
        );

        if (response.statusCode == 429) {
          // Parse retry delay from response if available [page:0]
          final body = jsonDecode(response.body);
          if (body['error']?['details']?[2]?['retryDelay'] != null) {
            String delayStr =
                body['error']['details'][2]['retryDelay']; // e.g., "33s"
            int delaySeconds =
                int.parse(delayStr.replaceAll(RegExp(r'[^0-9]'), ''));
            await Future.delayed(Duration(seconds: delaySeconds));
          }
          ApiKeyManager().markExhausted(apiKey);
          lastError = '429 quota exceeded for key';
          continue;
        }

        if (response.statusCode == 200) {
          ApiKeyManager().resetExhausted(); // Success, reset if needed
          return jsonDecode(response.body);
        }
        throw Exception('API error: ${response.statusCode}');
      } catch (e) {
        lastError = e.toString();
      }
    }
    throw Exception('Max retries exceeded: $lastError');
  }

  void _setupProductListeners(Product product) {
    product.rateController.addListener(() => _calculateAmount(product));
    product.discountIntController.addListener(() => _calculateAmount(product));
    product.qtyController.addListener(() => _calculateAmount(product));

    //  Add listener to Amount field to detect Enter key
    product.amountController.addListener(() {
      // Check if this is the last product row
      final isLastRow = products.indexOf(product) == products.length - 1;

      // If user is on the last row and has entered data, add new row
      if (isLastRow && product.descriptionController.text.isNotEmpty) {
        _addNewProductRow();
      }
    });
  }

//  Add new product row dynamically
  void _addNewProductRow() {
    setState(() {
      final newProduct = Product();
      products.add(newProduct);
      _setupProductListeners(newProduct);
    });
  }

// (removed unused _removeEmptyRows helper)

  void _calculateAmount(Product product) {
    final rate = double.tryParse(product.rateController.text) ?? 0;

    final discountedPercent =
        double.tryParse(product.discountIntController.text) ?? 0;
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

    final total = totalAmount;
    _totalController.text = total.toStringAsFixed(2);
    _calculateGrandTotal();
  }

  void _autoCalculateGstRate() {
    // Only auto-calculate if not editing an existing voucher, or maybe we want to allow it anyway?
    // Let's only auto-calculate if it's a new bill or if user is actively changing GSTIN.
    final accountGstin = _accountGstin.trim();
    final clientGstin = _clientGstinController.text.trim();

    if (accountGstin.length >= 2 && clientGstin.length >= 2) {
      final accountStateCode = accountGstin.substring(0, 2);
      final clientStateCode = clientGstin.substring(0, 2);

      final currentSgst = double.tryParse(_sgstController.text) ?? 0;
      final currentCgst = double.tryParse(_cgstController.text) ?? 0;
      final currentIgst = double.tryParse(_igstController.text) ?? 0;
      
      final totalGst = currentSgst + currentCgst + currentIgst;

      if (totalGst > 0) {
        if (accountStateCode == clientStateCode) {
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
    final grandTotal = discountedTotal +
        (sgst / 100) * discountedTotal +
        (cgst / 100) * discountedTotal +
        (igst / 100) * discountedTotal;

    final rounded = grandTotal.roundToDouble();
    final roundOff = rounded - grandTotal;
    _sgstAmountController.text = sgstAmount.toStringAsFixed(2);
    _cgstAmountController.text = cgstAmount.toStringAsFixed(2);
    _igstAmountController.text = igstAmount.toStringAsFixed(2);
    _grandTotalController.text = rounded.toStringAsFixed(2);
    _roundoffController.text = _formatRoundoff(roundOff);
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
    debugPrint(
        'SAVED DATA city="${data['clientCity']}" (${data['clientCity'].runtimeType})');
    debugPrint('PIN="${data['clientPin']}" (${data['clientPin'].runtimeType})');

    _billNoController.text = (data['billNo'] ?? '').toString();
    _lrNoController.text = (data['lrNo'] ?? '').toString();
    _dateController.text = (data['date'] ?? '').toString();
    _partyController.text = (data['party'] ?? '').toString();
    _selectedFormat = data['billFormat'] ?? 1;

    _clientNameController.text = (data['clientName'] ??
            data['partyName'] ??
            data['ledgerName'] ??
            data['name'] ??
            '')
        .toString();

    _clientGstinController.text = (data['clientGstin'] ?? '').toString();
    _clientAdressController.text = (data['clientAddress'] ?? '').toString();
    _clientCityController.text = (data['clientCity'] ?? '').toString();
    _clientPinController.text = (data['clientPin'] ?? '').toString();
    _clientStateController.text = (data['clientState'] ?? '').toString();

    _clientCPSController.text = formatCityPinState(
      city: (data['clientCity'] ?? '').toString(),
      pin: (data['clientPin'] ?? '').toString(),
      state: (data['clientState'] ?? '').toString(),
    );

    _selectedVoucherType = (data['voucherType'] ?? 'Sales').toString();
    _selectedParentFolder =
        (data['parentFolder'] ?? 'Uncategorized').toString();

    _discountAllController.text = (data['discount'] ?? '0').toString();
    _discountedAmountController.text =
        (data['discountAmount'] ?? '0').toString();
    _taxableAmountController.text = (data['taxableAmount'] ?? '0').toString();
    _sgstAmountController.text = (data['sgstAmount'] ?? '2.5').toString();
    _cgstAmountController.text = (data['cgstAmount'] ?? '2.5').toString();
    _igstAmountController.text = (data['igstAmount'] ?? '2.5').toString();
    _sgstController.text = (data['sgst'] ?? '2.5').toString();
    _cgstController.text = (data['cgst'] ?? '2.5').toString();
    _igstController.text = (data['igst'] ?? '0').toString();

    _totalController.text = (data['total'] ?? '0').toString();
    final roundoffValue =
        double.tryParse((data['roundOff'] ?? '0').toString()) ?? 0;
    _roundoffController.text = _formatRoundoff(roundoffValue);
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
        p.qtyController.text = (productData['qty'] ?? '').toString();
        p.boxController.text = (productData['box'] ?? '').toString();
        p.rateController.text = (productData['rate'] ?? '0').toString();
        p.discountIntController.text =
            (productData['discountInt'] ?? '0').toString();
        p.amountController.text = (productData['amount'] ?? '0').toString();
        products.add(p);
        _setupProductListeners(p);
      }
    }

//  Ensure at least 1 empty row at the end
    if (products.isEmpty ||
        products.last.descriptionController.text.isNotEmpty) {
      final p = Product();
      products.add(p);
      _setupProductListeners(p);
    }

    //  Just trigger UI update and total recalculation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateTotal(); // Recalculate totals based on loaded amounts
      if (mounted) setState(() {});
    });
  }

  //  CHECK FOR DUPLICATE BILL NUMBER
  Future<bool> _isDuplicateBillNumber(String billNo) async {
    try {
      final snapshot = await _accountCollection('bills')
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
      debugPrint(' Error checking duplicate bill: $e');
      return false;
    }
  }

  Future<void> _generateBill() async {
    final formState = _formKey.currentState;
    debugPrint(' generateBill() STARTED');

    debugPrint('Form state: $formState');

    if (formState == null || !formState.validate()) {
      debugPrint(' Validation failed');
      CustomSnackBar.show(
        context,
        message: 'Please fill required fields',
        type: SnackBarType.error,
      );

      return;
    }
    debugPrint(' Validation passed');

    //  CHECK FOR DUPLICATE BILL NUMBER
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
              p.discountIntController.text.trim().isNotEmpty ||
              p.rateController.text.trim().isNotEmpty,
        )
        .toList();

    final productList = nonEmptyProducts.map((p) => p.toMap()).toList();
    setState(() => _isGeneratingPdf = true);

    final isMobile = MediaQuery.of(context).size.width <= 700;

    try {
      await PdfGenerator.generateAndOpenPdf(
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
        },
        billNo: _billNoController.text,
        lrNo: _lrNoController.text,
        date: _dateController.text,
        party: _partyController.text,
        context: context,
        clientName: _clientNameController.text,
        clientGstin: _clientGstinController.text,
        clientAddress: _clientAdressController.text,
        clientCity: _clientCityController.text,
        clientCPS: _clientCPSController.text,
        clientPin: _clientPinController.text,
        clientState: _clientStateController.text,
        billFormat: _selectedFormat,
        voucherType: _selectedVoucherType,
        parentFolder: _selectedParentFolder.isEmpty
            ? 'Uncategorized'
            : _selectedParentFolder,
        products: productList,
        discount: _discountAllController.text,
        discountAmount: _discountedAmountController.text,
        taxableAmount: _taxableAmountController.text,
        total: _totalController.text,
        sgstAmount: _sgstAmountController.text,
        cgstAmount: _cgstAmountController.text,
        igstAmount: _igstAmountController.text,
        sgst: _sgstController.text,
        cgst: _cgstController.text,
        igst: _igstController.text,
        roundOff: _roundoffController.text,
        grandTotal: _grandTotalController.text,
        existingBillId: widget.billId,
        receiptStatus: 'Unpaid',
      );

      if (!mounted) return;

      if (mounted) {
        setState(() => _isGeneratingPdf = false);

        CustomSnackBar.show(
          context,
          message: isEditMode
              ? 'Voucher updated successfully!'
              : 'Voucher created successfully!',
          type: SnackBarType.success,
        );
      }
      if (isEditMode && mounted && isMobile) {
        Navigator.of(context).pop(); // Close the edit screen
      }

      //  CLEAR FORM AFTER SUCCESSFUL GENERATION
      if (!isEditMode) {
        _clearForm();
      }
    } catch (e) {
      if (mounted) {
        debugPrint('Bill error: $e'); // For logs
        if (mounted) setState(() => _isGeneratingPdf = false);
        CustomSnackBar.show(
          context,
          message: 'Error $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Widget _ledgerAutocomplete() {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    if (_isLoadingClients) {
      return Center(
        child: Padding(
          padding: isMobile ? const EdgeInsets.all(3) : const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMobile)
                SizedBox(
                  width: 160,
                )
            ],
          ),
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
        if (_autocompleteController != textEditingController) {
          _autocompleteController
              ?.removeListener(_syncLedgerAutocompleteListener);
          _autocompleteController = textEditingController;
          _autocompleteController?.addListener(_syncLedgerAutocompleteListener);
        }

        //  In edit mode, pre-fill the autocomplete field ONCE only
        if (isEditMode &&
            !_ledgerAutocompletePrefilled &&
            _clientNameController.text.isNotEmpty) {
          _ledgerAutocompletePrefilled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted)
              textEditingController.text = _clientNameController.text;
          });
        }

        return TextFormField(
          controller:
              textEditingController, //  Always use the autocomplete controller
          focusNode: focusNode,
          cursorColor: Colors.black,
          readOnly: false, //  MUST be false to allow typing
          style: TextStyle(
              fontSize: FontWidget.getNameSize(
                  _clientNameController.text, isMobile ? 9 : 12, 9),
              fontWeight: FontWeight.bold),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            // hintText: 'Type to search...', //  Added hint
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
          _clientCityController.text = (selection['city'] ?? '').toString();
          _clientPinController.text = (selection['pin'] ?? '').toString();
          _clientStateController.text = (selection['state'] ?? '').toString();

          _clientCPSController.text = formatCityPinState(
            city: selection['city'] ?? '',
            pin: selection['pin'] ?? '',
            state: selection['state'] ?? '',
          );
          _clientPinController.text = (selection['pin'] ?? '').toString();
          _clientStateController.text = (selection['state'] ?? '').toString();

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

  Widget _partyAutocomplete() {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    if (_isLoadingClients && !isMobile) {
      return Center(
        child: Padding(padding: EdgeInsets.all(8), child: JumpingDotsLoader()),
      );
    }

    return Autocomplete<Map<String, dynamic>>(
      optionsBuilder: (TextEditingValue v) {
        if (v.text.isEmpty) return const Iterable.empty();
        final q = v.text.toLowerCase();
        return _ledgers.where(
          (l) => ((l['name'] ?? '').toString().toLowerCase().contains(q) &&
              (l['parentFolder'] ?? '').toString() == 'Sundry Creditors'),
        );
      },
      displayStringForOption: (o) => (o['name'] ?? '').toString(),
      fieldViewBuilder:
          (context, textEditingController, focusNode, onFieldSubmitted) {
        if (_partyAutocompleteController != textEditingController) {
          _partyAutocompleteController
              ?.removeListener(_syncPartyAutocompleteListener);
          _partyAutocompleteController = textEditingController;
          _partyAutocompleteController
              ?.addListener(_syncPartyAutocompleteListener);
        }

        //  In edit mode, pre-fill the autocomplete field ONCE only
        if (isEditMode &&
            !_partyAutocompletePrefilled &&
            _partyController.text.isNotEmpty) {
          _partyAutocompletePrefilled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) textEditingController.text = _partyController.text;
          });
        }

        return TextFormField(
          controller: textEditingController,
          focusNode: focusNode,
          readOnly: false,
          cursorColor: Colors.black,
          style: TextStyle(
              fontSize: FontWidget.getNameSize(
                  _clientNameController.text, isMobile ? 8 : 12, 9)),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            // hintText: 'Type to search...', //  Added hint
          ),
        );
      },
      onSelected: (selection) {
        debugPrint('FULL selection: ${selection.toString()}');
        debugPrint('Available keys: ${selection.keys.toList()}');
        setState(() {
          _partyController.text = (selection['name'] ?? '').toString();
          final dynamic rawFormat = selection['billFormat'];
          debugPrint('rawFormat: $rawFormat | type: ${rawFormat.runtimeType}');
          int format = 1;
          if (rawFormat is int || rawFormat is Int64) {
            //  int64 support
            format = rawFormat.toInt();
          } else if (rawFormat is String) {
            format = int.tryParse(rawFormat) ?? 1;
          }
          _selectedFormat = format;

          debugPrint(
              'rawFormat: $rawFormat | type: ${rawFormat.runtimeType} | final format: $format');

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
    _productScrollController.dispose();
    _demoController?.dispose();
    _billNoController.dispose();
    _partyController.dispose();
    _lrNoController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _clientGstinController.dispose();
    _clientAdressController.dispose();
    _clientCityController.dispose();
    _clientCPSController.dispose();
    _clientPinController.dispose();
    _clientStateController.dispose();
    _discountAllController.dispose();
    _taxableAmountController.dispose();
    _discountedAmountController.dispose();
    _totalController.dispose();
    _sgstAmountController.dispose();
    _cgstAmountController.dispose();
    _igstAmountController.dispose();
    _sgstController.dispose();
    _cgstController.dispose();
    _igstController.dispose();
    _roundoffController.dispose();
    _grandTotalController.dispose();
    // OCR TextRecognizer removed in favor of syncfusion parser

    for (final p in products) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _processFile(File resolvedFile, String fileExtension) async {
    setState(() => _isProcessingPdf = true);

    try {
      _selectedPdf = resolvedFile;

      //  FIX: Properly dispose before clearing
      for (final p in products) {
        p.dispose();
      }
      products.clear();

      debugPrint('🧹 Cleared existing products');
      debugPrint('📄 File type: $fileExtension');

      // Extract data from file (PDF or Image)
      final extraction =
          await _extractFromAnyFile(_selectedPdf!, fileExtension);
      final extractedProductsList =
          extraction['products'] as List<dynamic>? ?? [];
      final discountPercent = extraction['discountInt'] as String? ?? '0';
      final discountAllPercent = extraction['discount'] as String? ?? '0';

      //  Convert List<dynamic> to List<Map<String, String>>
      final List<Map<String, String>> extractedProducts =
          extractedProductsList
              .map((item) =>
                  Map<String, String>.from(item as Map<dynamic, dynamic>))
              .toList();

      debugPrint('📦 Extracted ${extractedProducts.length} products');
      debugPrint('💰 Extracted discount: $discountPercent%');
      debugPrint('💰 Extracted discount: $discountAllPercent%');

      if (extractedProducts.isEmpty) {
        //  FIX: Add empty product if nothing extracted
        final emptyProduct = Product();
        products.add(emptyProduct);
        _setupProductListeners(emptyProduct);

        setState(() => _isProcessingPdf = false);

        CustomSnackBar.show(
          context,
          message: 'No Products Found in PDF',
          type: SnackBarType.warning,
        );
        return;
      }

      // Populate form
      for (final productData in extractedProducts) {
        final product = Product();
        product.descriptionController.text = productData['description'] ?? '';
        product.hsnController.text = productData['hsn'] ?? '';
        product.qtyController.text = productData['qty'] ?? '';
        product.boxController.text = productData['box'] ?? '';
        product.rateController.text = productData['rate'] ?? '0';
        product.discountIntController.text =
            productData['discountInt'] ?? '0';
        product.amountController.text = productData['amount'] ?? '0';

        products.add(product);
        _setupProductListeners(product);
        _calculateAmount(product);
      }

      // Add empty row at end
      if (products.isEmpty ||
          products.last.descriptionController.text.isNotEmpty) {
        final emptyProduct = Product();
        products.add(emptyProduct);
        _setupProductListeners(emptyProduct);
      }

      // Apply discount from PDF
      if (discountAllPercent != '0' && discountAllPercent.isNotEmpty) {
        _discountAllController.text = discountAllPercent;
        debugPrint(' Applied discount: $discountAllPercent%');
      }

      debugPrint(' Total products after import: ${products.length}');

      //  FIX: Call setState BEFORE showing snackbar
      setState(() => _isProcessingPdf = false);
    } catch (e, stackTrace) {
      debugPrint(' Import error: $e');
      debugPrint(' Stack trace: $stackTrace');

      setState(() => _isProcessingPdf = false);

      CustomSnackBar.show(context,
          message: 'Import failed: ${e.toString()}', type: SnackBarType.error);
    }
  }

  /// Import PDF/Image from local device (supports PDF, JPG, PNG, etc.)
  Future<void> _importFromLocalFile() async {
    if (_isProcessingPdf) return;

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'bmp', 'gif'],
        withData:
            true, // Required on desktop: path may be null, bytes are always available
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.single;
        final fileName = pickedFile.name;
        final fileExtension = (pickedFile.extension?.isNotEmpty == true
                ? pickedFile.extension!
                : fileName.contains('.')
                    ? fileName.split('.').last
                    : '')
            .toLowerCase();

        // On desktop the path can be null (sandboxed) — fall back to bytes written to a temp file
        File resolvedFile;
        if (pickedFile.path?.trim().isNotEmpty == true) {
          resolvedFile = File(pickedFile.path!);
        } else if (pickedFile.bytes != null) {
          debugPrint('⚠️ path is null on desktop — writing bytes to temp file');
          final tempDir = await getTemporaryDirectory();
          final tempFile = File('${tempDir.path}/$fileName');
          await tempFile.writeAsBytes(pickedFile.bytes!);
          resolvedFile = tempFile;
        } else {
          debugPrint('❌ FilePicker returned no path and no bytes');
          return;
        }

        await _processFile(resolvedFile, fileExtension);
      }
    } catch (e, stackTrace) {
      debugPrint(' Import error: $e');
      debugPrint(' Stack trace: $stackTrace');

      CustomSnackBar.show(context,
          message: 'Import failed: ${e.toString()}', type: SnackBarType.error);
    }
  }

  // Future<String> _ocrPdfPages(Uint8List pdfBytes, int pageCount) async {
  //   debugPrint('🔥 Using pdf_ocr v1.1.0 for Windows/desktop...');

  //   try {
  //     // Save bytes to temp file (required for v1.1.0 API)
  //     final tempDir = await Directory.systemTemp.createTemp('pdf_ocr');
  //     final tempPdf = File('${tempDir.path}/temp_invoice.pdf');
  //     await tempPdf.writeAsBytes(pdfBytes);

  //     // OCR entire PDF (all pages automatically)
  //     final ocrText = await PdfOcrClient().extractPdfText(tempPdf.path);

  //     // Cleanup
  //     await tempPdf.delete();
  //     final ocrTextSafe = ocrText ?? '';
  //     debugPrint(' pdf_ocr extracted: ${ocrTextSafe.length} chars');

  //     return ocrTextSafe.isEmpty ? '' : '\n--- OCR ALL PAGES ---\n$ocrTextSafe';
  //   } catch (e) {
  //     debugPrint(' pdf_ocr error: $e');
  //     return '';
  //   }
  // }

  /// OCR PDF pages using on-device Google ML Kit text recognizer as a fallback
  // Future<String> _ocrPdfWithMlKit(File pdfFile) async {
  //   try {
  //     final doc = await pdf_render.PdfDocument.openFile(pdfFile.path);
  //     final buffer = StringBuffer();
  //     final tempDir = Directory.systemTemp;

  //     final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  //     for (int i = 1; i <= doc.pageCount; i++) {
  //       final page = await doc.getPage(i);

  //       // Render page as image bytes
  //       final pageImage = await page.render(
  //         width: (page.width is int) ? page.width as int : (page.width?.toInt() ?? 0),
  //         height: (page.height is int) ? page.height as int : (page.height?.toInt() ?? 0),
  //       );

  //       if (pageImage == null) {
  //         try {
  //           await page.dispose();
  //         } catch (_) {}
  //         continue;
  //       }

  //       // Convert rendered page to PNG bytes via ui.Image
  //       try {
  //         final uiImage = await pageImage.createImage();
  //         final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
  //         final imgBytes = byteData?.buffer.asUint8List() ?? Uint8List(0);

  //         if (imgBytes.isEmpty) {
  //           try {
  //             uiImage.dispose();
  //           } catch (_) {}
  //           try {
  //             await page.dispose();
  //           } catch (_) {}
  //           continue;
  //         }

  //         final tmpFile = File(
  //             '${tempDir.path}/ocr_page_${DateTime.now().millisecondsSinceEpoch}_$i.png');
  //         await tmpFile.writeAsBytes(imgBytes, flush: true);

  //         final inputImage = InputImage.fromFilePath(tmpFile.path);
  //         final recognized = await textRecognizer.processImage(inputImage);
  //         buffer.writeln('\n--- OCR PAGE $i ---\n');
  //         buffer.writeln(recognized.text);

  //         // cleanup
  //         try {
  //           await tmpFile.delete();
  //         } catch (_) {}
  //         try {
  //           uiImage.dispose();
  //         } catch (_) {}
  //         try {
  //           await page.dispose();
  //         } catch (_) {}
  //       } catch (e) {
  //         try {
  //           await page.dispose();
  //         } catch (_) {}
  //         debugPrint('Image conversion error on page $i: $e');
  //         continue;
  //       }
  //     }

  //     await textRecognizer.close();
  //     try {
  //       await doc.dispose();
  //     } catch (_) {}

  //     return buffer.toString();
  //   } catch (e) {
  //     debugPrint('ML Kit OCR error: $e');
  //     return '';
  //   }
  // }

// Future<String> _ocrPdfStrong(File pdfFile) async {
//   try {
//     final doc = await pdf_render.PdfDocument.openFile(pdfFile.path);
//     final buffer = StringBuffer();
//     final tempDir = Directory.systemTemp;

//     for (int i = 1; i <= doc.pageCount; i++) {
//       final page = await doc.getPage(i);
//       try {
//         final pageImage = await page.render(
//           width: 2480,
//           height: (page.height?.toInt() ?? 3508),
//           format: pdf_render.PdfPageImageFormat.png,
//         );

//         if (pageImage == null) {
//           try {
//             await page.dispose();
//           } catch (_) {}
//           continue;
//         }

//         final bytes = pageImage.bytes;
//         if (bytes == null || bytes.isEmpty) {
//           try {
//             await page.dispose();
//           } catch (_) {}
//           continue;
//         }

//         final tmpFile = File('${tempDir.path}/ocr_page_${DateTime.now().millisecondsSinceEpoch}_$i.png');
//         await tmpFile.writeAsBytes(bytes, flush: true);

//         // On desktop try local tesseract CLI first
//         if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
//           try {
//             final proc = await Process.start('tesseract', [tmpFile.path, 'stdout', '-l', 'eng']);
//             final out = await proc.stdout.transform(const Utf8Decoder()).join();
//             final err = await proc.stderr.transform(const Utf8Decoder()).join();
//             final exit = await proc.exitCode;
//             if (exit == 0 && out.trim().isNotEmpty) {
//               buffer.writeln('\n--- OCR PAGE $i (tesseract) ---\n');
//               buffer.writeln(out);
//               try {
//                 await tmpFile.delete();
//               } catch (_) {}
//               try {
//                 await page.dispose();
//               } catch (_) {}
//               continue;
//             } else {
//               debugPrint('Tesseract returned exit $exit; err=$err');
//             }
//           } catch (e) {
//             debugPrint('Tesseract call failed: $e');
//           }
//         }

//         try {
//           await tmpFile.delete();
//         } catch (_) {}
//         try {
//           await page.dispose();
//         } catch (_) {}
//       } catch (e) {
//         try {
//           await page.dispose();
//         } catch (_) {}
//         debugPrint('Page render / OCR error on page $i: $e');
//         continue;
//       }
//     }

//     try {
//       await doc.dispose();
//     } catch (_) {}

//     return buffer.toString();
//   } catch (e) {
//     debugPrint('Strong OCR error: $e');
//     return '';
//   }
// }

  /// === UNIFIED EXTRACTION FOR PDF & IMAGE FILES ===
  /// Handles any file format (PDF, JPG, PNG, etc.) with proper fallbacks
  Future<Map<String, dynamic>> _extractFromAnyFile(
      File file, String fileExtension) async {
    debugPrint('🔄 Extracting from: $fileExtension');

    try {
      final isImage =
          ['jpg', 'jpeg', 'png', 'bmp', 'gif'].contains(fileExtension);

      if (isImage) {
        // For images: extract text using OCR
        final ocrText = await _performOcrOnImage(file);
        if (ocrText.isNotEmpty) {
          debugPrint('✅ OCR extracted ${ocrText.length} chars from image');
          // Try AI parsing on OCR text
          return _parseExtractedText(ocrText);
        } else {
          debugPrint('⚠️ OCR returned empty text');
          return {'products': [], 'discount': '0'};
        }
      } else {
        // For PDFs: try text extraction first, then OCR if needed
        return await _extractProductsFromPdf(file);
      }
    } catch (e) {
      debugPrint('❌ Extraction error: $e');
      return {'products': [], 'discount': '0'};
    }
  }

  /// === ROBUST OCR FOR IMAGES ===
// Uses Gemini first, with Tesseract as a desktop fallback.
  Future<String> _performOcrOnImage(File imageFile) async {
    debugPrint('🖼️ Starting OCR on image...');

    try {
      debugPrint('🤖 Attempting Gemini OCR on image...');
      final imageBytes = await imageFile.readAsBytes();
      final geminiText = await _callGeminiForText(
        'Extract all readable text from this document image. Preserve line breaks and reading order. Return text only.',
        inlineData: imageBytes,
        mimeType: _mimeTypeForExtension(imageFile.path),
      );
      if (geminiText.isNotEmpty) {
        debugPrint('✅ Gemini OCR successful: ${geminiText.length} chars');
        return geminiText;
      }
    } catch (e) {
      debugPrint('⚠️ Gemini OCR failed: $e');
    }

    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        debugPrint('🖨️ Attempting Tesseract OCR...');
        final tesseractText = await _ocrWithTesseract(imageFile);
        if (tesseractText.isNotEmpty) {
          debugPrint('✅ Tesseract successful: ${tesseractText.length} chars');
          return tesseractText;
        }
      }
    } catch (e) {
      debugPrint('⚠️ Tesseract failed: $e');
    }

    debugPrint('❌ All OCR methods failed');
    return '';
  }

  String _mimeTypeForExtension(String path) {
    final extension =
        path.contains('.') ? path.split('.').last.toLowerCase() : '';
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'bmp':
        return 'image/bmp';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/png';
    }
  }

  Future<String> _ocrWithGeminiPdf(File pdfFile) async {
    try {
      final pdfBytes = await pdfFile.readAsBytes();
      return _callGeminiForText(
        'Extract all readable text from this scanned invoice PDF. Preserve line breaks, tables, item rows, quantities, rates, totals, and discount lines. Return text only.',
        inlineData: pdfBytes,
        mimeType: 'application/pdf',
        maxRetries: 3,
      );
    } catch (e) {
      debugPrint('⚠️ Gemini PDF OCR failed: $e');
      return '';
    }
  }

  /// Tesseract OCR for Windows/Linux/macOS
  Future<String> _ocrWithTesseract(File imageFile) async {
    try {
      debugPrint('🖥️ Attempting Tesseract OCR...');
      final result = await Process.run(
              'tesseract', [imageFile.path, 'stdout', '-l', 'eng'])
          .timeout(const Duration(seconds: 90));
      if (result.exitCode == 0) {
        final text = result.stdout.toString().trim();
        if (text.isNotEmpty) {
          debugPrint('✅ Tesseract extracted: ${text.length} chars');
          return text;
        }
      }
      debugPrint('⚠️ Tesseract returned exit code: ${result.exitCode}');
      return '';
    } catch (e) {
      debugPrint('⚠️ Tesseract not available or error: $e');
      return '';
    }
  }

  /// Parse extracted text using AI (Gemini)
  Future<Map<String, dynamic>> _parseExtractedText(String text) async {
    try {
      debugPrint('🤖 Parsing extracted text with AI...');

      // Try up to 3 times with different models
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final apiKey = ApiKeyManager().getNextKey();
          final model = ModelManager().getNextModel();

          final response = await http
              .post(
                Uri.parse(
                    'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'contents': [
                    {
                      'parts': [
                        {
                          'text':
                              '''Extract products from this bill text and return valid JSON:
Format: {"products":[{"description":"Item","hsn":"123","qty":"5","box":"","rate":"50","discountInt":"20","amount":"250"}],"discount": "10"}

Text:
$text'''
                        }
                      ]
                    }
                  ],
                }),
              )
              .timeout(const Duration(seconds: 90));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            String rawText =
                data['candidates'][0]['content']['parts'][0]['text'];
            final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(rawText);
            if (jsonMatch == null) {
              throw FormatException('No JSON object found in response');
            }
            String text = jsonMatch.group(0)!;

            final result = jsonDecode(text);
            return {
              'products': result['products'] ?? [],
              'discount': result['discount'] ?? '0',
            };
          } else if (response.statusCode == 429) {
            ModelManager().markExhausted(model);
            await Future.delayed(const Duration(seconds: 3));
            continue;
          }
        } catch (e) {
          debugPrint('Parse attempt ${attempt + 1} failed: $e');
        }
      }

      return {'products': [], 'discount': '0'};
    } catch (e) {
      debugPrint('Text parsing error: $e');
      return {'products': [], 'discount': '0'};
    }
  }

  Future<Map<String, dynamic>> _extractProductsFromPdf(File pdfFile) async {
    try {
      // Extract text from PDF - ALL PAGES using background isolate to prevent UI thread lock
      final bytes = await pdfFile.readAsBytes();
      String pdfText = await compute(_extractTextFromPdfBytes, bytes);

      // FIX: Normalize line endings (Windows PDFs use \r\n which can confuse Gemini)
      pdfText = pdfText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

      debugPrint('📝 Total extracted text length: ${pdfText.length} chars');
      debugPrint(
          '📝 First 500 chars: ${pdfText.substring(0, pdfText.length > 500 ? 500 : pdfText.length)}');

      // If text extraction returned very little or empty text, run Gemini OCR fallback for scanned PDFs
      final cleaned = pdfText.replaceAll(RegExp(r"\s+"), '');
      if (cleaned.length < 120) {
        debugPrint(
            '⚠️ PDF appears scanned (text too short) — attempting OCR fallback');
        try {
          final ocrText = await _ocrWithGeminiPdf(pdfFile);
          if (ocrText.isNotEmpty) {
            pdfText = '$pdfText\n--- OCR PDF ---\n$ocrText';
            debugPrint(
                '✅ Gemini OCR added ${ocrText.length} chars from scanned PDF');
          } else {
            debugPrint('⚠️ Gemini OCR returned empty text for scanned PDF');
          }
        } catch (e) {
          debugPrint('OCR fallback error: $e');
        }
      }

      // FIX: Truncate oversized text to avoid Gemini 400 / token-limit errors on large desktop PDFs
      const int maxPdfChars = 30000;
      if (pdfText.length > maxPdfChars) {
        debugPrint(
            '⚠️ PDF text too long (${pdfText.length} chars) — truncating to $maxPdfChars');
        pdfText = pdfText.substring(0, maxPdfChars);
      }

      Map<String, dynamic>? aiResult;
      int maxRetries = 5;
      String? lastError;
      //  TRY AI FIRST (if you have API key) - with automatic model fallback
      for (int attempt = 0; attempt < maxRetries; attempt++) {
        try {
          String apiKey = ApiKeyManager().getNextKey();
          String model = ModelManager().getNextModel();
          debugPrint('🔑 Using key index ${ApiKeyManager()._currentIndex - 1}');
          debugPrint(
              '🤖 Attempt ${attempt + 1}/$maxRetries with model: $model');

          final response = await http
              .post(
                Uri.parse(
                    'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'contents': [
                    {
                      'parts': [
                        {
                          'text':
                              '''Extract products and discount percentage from invoice. Return ONLY JSON object with two keys: "products" (array) and "discount" (string percentage number). No markdown.
Format: {"products":[{"description":"Item","hsn":"123","qty":"5","box":"","rate":"50","discountInt":"20","igst":"5","%":"0","amount":"250"}],"discount": "10"}

Invoice:
$pdfText'''
                        }
                      ]
                    }
                  ],
                }),
              )
              .timeout(const Duration(
                  seconds:
                      90)); // FIX: Desktop HTTP has no default timeout — must set explicitly

          debugPrint('📡 API Response status: ${response.statusCode}');

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);

            // Check if response contains valid data
            if (data.containsKey('error')) {
              debugPrint('🔴 API returned error: ${data['error']}');
              lastError = 'API error: ${data['error']['message']}';
              continue;
            }

            // Parse the response
            if (data['candidates'] == null || data['candidates'].isEmpty) {
              debugPrint('🔴 No candidates in response');
              lastError = 'No candidates in API response';
              continue;
            }

            String rawText =
                data['candidates'][0]['content']['parts'][0]['text'];
            final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(rawText);
            if (jsonMatch == null) {
              throw FormatException('No JSON object found in response');
            }
            String text = jsonMatch.group(0)!;

            debugPrint(
                '📝 Gemini response text: ${text.substring(0, math.min(200, text.length))}...');

            aiResult = jsonDecode(text);
            ApiKeyManager().resetExhausted();
            debugPrint('✅ Successfully parsed Gemini response');
            break; // Success, exit retry loop
          } else if (response.statusCode == 429) {
            // Handle quota exceeded - try next model first
            debugPrint('🔴 429 Quota exceeded on model: $model');
            debugPrint('📡 Response body: ${response.body}');
            ModelManager().markExhausted(model);

            try {
              final body = jsonDecode(response.body);
              final details = body['error']?['details'] as List?;
              String delayStr = '30'; // Default 30s
              if (details != null && details.length > 2) {
                final retryInfo = details[2];
                if (retryInfo?['retryDelay'] != null) {
                  delayStr = retryInfo['retryDelay']
                      .toString()
                      .replaceAll(RegExp(r'[^0-9]'), '');
                }
              }
              int delaySeconds = int.tryParse(delayStr) ?? 30;
              debugPrint(
                  '⏳ 429 detected, waiting ${delaySeconds}s before next attempt...');
              await Future.delayed(Duration(seconds: delaySeconds));
            } catch (_) {
              await Future.delayed(Duration(seconds: 30));
            }

            ApiKeyManager().markExhausted(apiKey);
            lastError = '429 quota exceeded';
            continue; // Try next key or model
          } else if (response.statusCode == 400) {
            // Model not available - try next model
            debugPrint('🔴 400 Bad Request - model $model may be unavailable');
            debugPrint('📡 Response body: ${response.body}');
            ModelManager().markExhausted(model);
            lastError = 'Model $model unavailable (400)';
            continue;
          } else if (response.statusCode == 401) {
            // Invalid API key - try next key
            debugPrint('🔴 401 Unauthorized - API key may be invalid');
            debugPrint('📡 Response body: ${response.body}');
            ApiKeyManager().markExhausted(apiKey);
            lastError = 'Invalid API key (401)';
            continue;
          } else {
            debugPrint('🔴 Unexpected status: ${response.statusCode}');
            debugPrint('📡 Response body: ${response.body}');
            throw Exception('API error: ${response.statusCode}');
          }
        } catch (e) {
          debugPrint('🔴 Attempt ${attempt + 1} exception: $e');
          lastError = e.toString();
        }
      }

      if (aiResult == null) {
        debugPrint(
            '🔴 🔴 🔴 ALL GEMINI ATTEMPTS FAILED - Last error: $lastError');
      }

      if (aiResult != null) {
        final List<dynamic> jsonProducts =
            aiResult['products'] as List<dynamic>? ?? [];
        String extractedDiscount =
            (aiResult['discount'] ?? '0').toString().trim();

        if (jsonProducts.isNotEmpty) {
          debugPrint('✅ AI extracted ${jsonProducts.length} products');
          debugPrint('✅ AI extracted discount: $extractedDiscount');

          //  VALIDATE products before returning
          final List<Map<String, String>> validProducts = [];
          String? firstDiscountInt;

          bool allDiscountsSame = true;

          for (var p in jsonProducts) {
            final discountInt = (p['discountInt'] ?? '0').toString().trim();

            if (firstDiscountInt == null) {
              firstDiscountInt = discountInt;
            } else if (discountInt != firstDiscountInt) {
              allDiscountsSame = false;
              _selectedFormat = 2; // Switch to format 2 if discounts differ
              break;
            }
          }

          // If all products share the same per-item discount (and it's non-zero),
          // treat that as the overall invoice discount and zero out per-item discounts.
          if (allDiscountsSame &&
              firstDiscountInt != null &&
              firstDiscountInt != '0') {
            extractedDiscount = firstDiscountInt;
            _selectedFormat = 1;
          }

          for (var p in jsonProducts) {
            final description = (p['description'] ?? '').toString().trim();

            // FIX: Only HARD filter is empty/too-short description.
            // Rate/qty issues are recoverable — don't silently drop valid products.
            if (description.isEmpty || description.length < 2) {
              debugPrint('⏭️ Skipping product with empty description');
              continue;
            }

            // Safely parse qty — keep raw string if numeric, fall back to '1'
            final qtyRaw = (p['qty'] ?? '').toString().trim();
            final qtyNum = double.tryParse(qtyRaw);
            // FIX: If not parseable (e.g. "5 Nos", ""), default to '1' not ''
            final String qty =
                qtyNum != null ? qtyRaw : (qtyRaw.isNotEmpty ? qtyRaw : '1');

            // Safely parse rate — strip common currency symbols before parsing
            final rateRaw = (p['rate'] ?? '0')
                .toString()
                .trim()
                .replaceAll(RegExp(r'[₹\$€£,]'), '') // strip currency symbols
                .trim();
            final rateNum2 = double.tryParse(rateRaw);
            // FIX: If not parseable, keep raw string (user can correct), don't drop the product
            final String rate = rateNum2 != null
                ? rateRaw
                : (rateRaw.isNotEmpty ? rateRaw : '0');

            final discountInt = (p['discountInt'] ?? '0').toString().trim();

            debugPrint('🔍 Product: $description | qty: $qty | rate: $rate');

            // Product is valid — add it (even if rate/qty defaulted, user can fix in UI)
            validProducts.add({
              'description': description,
              'hsn': (p['hsn'] ?? '').toString(),
              'qty': qty,
              'box': (p['box'] ?? '').toString(),
              'rate': rate,
              'discountInt': (allDiscountsSame &&
                      firstDiscountInt != null &&
                      firstDiscountInt != '0')
                  ? '0'
                  : discountInt,
              'amount': (p['amount'] ?? '0').toString(),
            });
          }

          if (validProducts.isNotEmpty) {
            debugPrint(' Valid products: ${validProducts.length}');
            return {
              'products': validProducts,
              'discount': extractedDiscount,
            };
          } else {
            debugPrint(
                '⚠️ No valid products found in Gemini response - falling back to table detection');
          }
        } else {
          debugPrint('⚠️ 🔴 CRITICAL: Gemini returned 0 products');
          debugPrint('⚠️ aiResult object: $aiResult');
          debugPrint('🔍 Proceeding to smart table detection...');
        }
      }

      //  FALLBACK: SMART TABLE DETECTION
      debugPrint('🔍 Using smart table detection...');
      return _parseTableFormat(pdfText);
    } catch (e) {
      debugPrint(' Error: $e');
      return {'products': [], 'discounAll': '0'};
    }
  }

  Map<String, dynamic> _parseTableFormat(String text) {
    final products = <Map<String, String>>[];
    String discount = '0';
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    debugPrint('📊 Total lines: ${lines.length}');

    // Extract discount percentage from text (look for patterns like "Discount: 10%", "Discount 10", etc.)
    for (int i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      if (lower.contains('discount')) {
        // Try to extract discount value from this line
        if (lower.contains('%')) {
          // Pattern: "Discount: 10%" or "Discount 10%"
          final match = RegExp(r'(\d+\.?\d*)%').firstMatch(lines[i]);
          if (match != null) {
            discount = match.group(1) ?? '0';
            debugPrint('💰 Found discount % in line: $discount%');
            break;
          }
        } else if (lower.contains(':')) {
          // Pattern: "Discount: 10" (without %)
          final parts = lines[i].split(':');
          if (parts.length > 1) {
            final value = parts[1].trim();
            if (RegExp(r'^\d+\.?\d*').hasMatch(value)) {
              discount =
                  RegExp(r'\d+\.?\d*').firstMatch(value)!.group(0) ?? '0';
              debugPrint('💰 Found discount value: $discount%');
              break;
            }
          }
        } else if (i + 1 < lines.length &&
            RegExp(r'^\d+\.?\d*$').hasMatch(lines[i + 1])) {
          // Discount on one line, value on next line
          final value = lines[i + 1];
          if (!value.contains('%')) {
            discount = value;
            debugPrint('💰 Found discount value on next line: $discount%');
            break;
          }
        }
      }
    }

    // Find "Products" section
    int productsIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].toLowerCase() == 'products') {
        productsIndex = i + 1;
        debugPrint('🎯 Found products section at line $i');
        break;
      }
    }

    if (productsIndex == -1) {
      debugPrint(' No products section found');
      return {'products': [], 'discount': discount};
    }

    // Parse vertical format (each field on separate line)
    debugPrint('📋 Parsing vertical format from line $productsIndex...');

    int i = productsIndex;
    while (i < lines.length) {
      // Look for description (first non-label line)
      String desc = '';
      while (i < lines.length) {
        String line = lines[i];
        String lower = line.toLowerCase();

        // Stop if we hit end sections
        if (lower.contains('bank') ||
            lower.contains('total') ||
            lower.contains('rupees') ||
            lower.contains('discount')) {
          debugPrint('⏹️ Stopped at: $line');
          return {'products': products, 'discount': discount};
        }

        // Skip labels and serial numbers
        if (['hsn', 'hgu', 'qty', 'qty.', 'box', 'boxes', 'rate', 'amount']
                .contains(lower) ||
            (RegExp(r'^\d+$').hasMatch(line) && line.length <= 2)) {
          i++;
          continue;
        }

        // Found description
        if (line.length > 2 && !RegExp(r'^\d+\.?\d*$').hasMatch(line)) {
          desc = line;
          i++;
          break;
        }

        i++;
      }

      if (desc.isEmpty) break;

      debugPrint('📦 Processing: $desc');

      // Now collect fields in order: HSN, Qty, Box, Rate, Discount, Amount
      String hsn = '',
          qty = '1',
          box = '',
          rate = '0',
          discountInt = '0',
          amount = '0';

      // Skip "HSN" label if present
      if (i < lines.length &&
          (lines[i].toLowerCase() == 'hsn' ||
              lines[i].toLowerCase() == 'hgu')) {
        i++;
      }

      // Get HSN value
      if (i < lines.length && RegExp(r'^\d{2,8}$').hasMatch(lines[i])) {
        hsn = lines[i];
        i++;
        debugPrint('  HSN: $hsn');
      }

      // Skip "Qty" label
      if (i < lines.length &&
          (lines[i].toLowerCase() == 'qty' ||
              lines[i].toLowerCase() == 'qty.')) {
        i++;
      }

      // Get Qty value
      if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
        qty = lines[i];
        i++;
        debugPrint('  Qty: $qty');
      }

      // Get Box value
      if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
        box = lines[i];
        i++;
        debugPrint('  Box: $box');
      }

      // Skip "Rate" label
      if (i < lines.length && lines[i].toLowerCase() == 'rate') {
        i++;
      }

      // Get Rate value
      if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
        rate = lines[i];
        i++;
        debugPrint('  Rate: $rate');
      }

      // Get Discount value
      if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
        discountInt = lines[i];
        i++;
        debugPrint('  DiscountInt: $discountInt');
      }

      // Skip "Amount" label
      if (i < lines.length && lines[i].toLowerCase() == 'amount') {
        i++;
      }

      // Get Amount value
      if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
        amount = lines[i];
        i++;
        debugPrint('  Amount: $amount');
      }

      // Add product
      products.add({
        'description': desc,
        'hsn': hsn,
        'qty': qty,
        'box': box,
        'rate': rate,
        'discountInt': discountInt,
        'amount': amount,
      });

      debugPrint('   Added product: $desc');

      if (products.length >= 50) break; // Safety limit
    }

    debugPrint(' Final count: ${products.length} products');
    debugPrint('💰 Final discount: $discount%');
    return {'products': products, 'discount': discount};
  }

//   List<Map<String, String>> _parseBillText(String text) {
//     debugPrint('🔍 Parsing text...');

//     final products = <Map<String, String>>[];
//     final lines = text
//         .split('\n')
//         .map((l) => l.trim())
//         .where((l) => l.isNotEmpty)
//         .toList();

//     debugPrint('📄 Total lines: ${lines.length}');

//     // Find where products start
//     int startIdx = -1;
//     for (int i = 0; i < lines.length; i++) {
//       if (lines[i].toLowerCase() == 'products') {
//         startIdx = i + 1;
//         break;
//       }
//     }

//     if (startIdx == -1) {
//       debugPrint(' Products section not found');
//       return [];
//     }

//     // Parse products - expecting pattern:
//     // Line: serial number (skip)
//     // Line: description
//     // Line: "hsn" or "hgu" (skip labels)
//     // Line: hsn value
//     // Line: "qty." (skip)
//     // Line: qty value
//     // Line: box value
//     // Line: "rate" (skip)
//     // Line: rate value
//     // Line: "amount" (skip)
//     // Line: amount value

//     int i = startIdx;
//     int maxProducts = 50; // SAFETY LIMIT
//     int productCount = 0;

//     while (i < lines.length && productCount < maxProducts) {
//       // Skip serial number
//       if (RegExp(r'^\d+$').hasMatch(lines[i]) && lines[i].length < 3) {
//         i++;
//         continue;
//       }

//       // Get description (first non-label text line)
//       String desc = '';
//       if (i < lines.length &&
//           !['hsn', 'hgu', 'qty', 'qty.', 'box', 'rate', 'amount']
//               .contains(lines[i].toLowerCase())) {
//         desc = lines[i];
//         i++;
//       }

//       if (desc.isEmpty) break;

//       // Skip "hsn" or "hgu" label
//       if (i < lines.length &&
//           (lines[i].toLowerCase() == 'hsn' ||
//               lines[i].toLowerCase() == 'hgu')) {
//         i++;
//       }

//       // Get HSN value
//       String hsn = '';
//       if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
//         hsn = lines[i];
//         i++;
//       }

//       // Skip "qty" label
//       if (i < lines.length &&
//           (lines[i].toLowerCase() == 'qty' ||
//               lines[i].toLowerCase() == 'qty.')) {
//         i++;
//       }

//       // Get qty value
//       String qty = '1';
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         qty = lines[i];
//         i++;
//       }

//       // Get box (or skip "box" label)
//       String box = '';
//       if (i < lines.length) {
//         if (lines[i].toLowerCase() == 'box') {
//           i++;
//         }
//         if (i < lines.length && RegExp(r'^\d+$').hasMatch(lines[i])) {
//           box = lines[i];
//           i++;
//         }
//       }

//       // Skip "rate" label
//       if (i < lines.length && lines[i].toLowerCase() == 'rate') {
//         i++;
//       }

//       // Get rate value
//       String rate = '0';
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         rate = lines[i];
//         i++;
//       }

//       // Skip "amount" label
//       if (i < lines.length && lines[i].toLowerCase() == 'amount') {
//         i++;
//       }

//       // Get amount value
//       String amount = '0';
//       if (i < lines.length && RegExp(r'^\d+\.?\d*$').hasMatch(lines[i])) {
//         amount = lines[i];
//         i++;
//       }

//       // Add product
//       products.add({
//         'description': desc,
//         'hsn': hsn,
//         'qty': qty,
//         'box': box,
//         'rate': rate,
//         'amount': amount,
//       });

//       productCount++;
//       debugPrint('   Product $productCount: $desc');

//       // Stop at total/discount section
//       if (i < lines.length &&
//           (lines[i].toLowerCase().contains('total') ||
//               lines[i].toLowerCase().contains('discount'))) {
//         break;
//       }
//     }

//     debugPrint(' Final: ${products.length} products');
//     return products;
//   }

// // Parse products where each field is on a separate line
//   List<Map<String, String>> _parseFieldBasedProducts(
//       List<String> lines, int startIndex) {
//     final products = <Map<String, String>>[];

//     int i = startIndex;
//     while (i < lines.length) {
//       Map<String, String> product = {
//         'description': '',
//         'hsn': '',
//         'qty': '1',
//         'box': '',
//         'rate': '0',
//         'amount': '0',
//       };

//       bool foundProduct = false;
//       int fieldsFound = 0;

//       // Look ahead for the next ~15 lines for product data
//       for (int j = i; j < i + 15 && j < lines.length; j++) {
//         String line = lines[j];
//         String lower = line.toLowerCase();

//         // Description (first non-numeric, non-label line)
//         if (product['description']!.isEmpty &&
//             !RegExp(r'^\d+$').hasMatch(line) &&
//             !['hsn', 'qty', 'qty.', 'box', 'boxes', 'rate', 'amount']
//                 .contains(lower) &&
//             line.length > 2) {
//           product['description'] = line;
//           fieldsFound++;
//           foundProduct = true;
//           continue;
//         }

//         // HSN (numeric, 4-8 digits)
//         if (lower == 'hsn' && j + 1 < lines.length) {
//           String nextLine = lines[j + 1];
//           if (RegExp(r'^\d{2,8}$').hasMatch(nextLine)) {
//             product['hsn'] = nextLine;
//             fieldsFound++;
//           }
//         }

//         // Qty
//         if ((lower == 'qty' || lower == 'qty.') && j + 1 < lines.length) {
//           String nextLine = lines[j + 1];
//           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
//             product['qty'] = nextLine;
//             fieldsFound++;
//           }
//         }

//         // Box
//         if ((lower == 'box' || lower == 'boxes') && j + 1 < lines.length) {
//           product['box'] = lines[j + 1];
//           fieldsFound++;
//         }

//         // Rate
//         if (lower == 'rate' && j + 1 < lines.length) {
//           String nextLine = lines[j + 1];
//           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
//             product['rate'] = nextLine;
//             fieldsFound++;
//           }
//         }

//         // Amount (stop after this)
//         if (lower == 'amount' && j + 1 < lines.length) {
//           String nextLine = lines[j + 1];
//           if (RegExp(r'^\d+\.?\d*$').hasMatch(nextLine)) {
//             product['amount'] = nextLine;
//             fieldsFound++;
//             i = j + 2; // Move to next potential product
//             break;
//           }
//         }
//       }

//       // Add product if we found at least description and one other field
//       if (foundProduct && fieldsFound >= 2) {
//         debugPrint('   Parsed product: $product');
//         products.add(product);

//         // Stop if we hit totals section
//         if (i < lines.length &&
//             (lines[i].toLowerCase().contains('total') ||
//                 lines[i].toLowerCase().contains('discount'))) {
//           break;
//         }
//       } else {
//         i++; // Try next line

//         // Stop if no progress
//         if (i > startIndex + 50) break;
//       }
//     }

//     return products;
//   }

// // Fallback: try to match complete product lines
//   List<Map<String, String>> _parsePatternBasedProducts(String text) {
//     final products = <Map<String, String>>[];
//     final lines = text.split('\n');

//     for (String line in lines) {
//       line = line.trim();
//       if (line.isEmpty) continue;

//       // Pattern: Description HSN Qty Box Rate Amount
//       final match = RegExp(
//               r'^(.+?)\s+(\d{4,8})\s+(\d+\.?\d*)\s+(\d+\.?\d*)\s+(\d+\.?\d*)\s+(\d+\.?\d*)$')
//           .firstMatch(line);

//       if (match != null) {
//         products.add({
//           'description': match.group(1)?.trim() ?? '',
//           'hsn': match.group(2) ?? '',
//           'qty': match.group(3) ?? '1',
//           'box': match.group(4) ?? '',
//           'rate': match.group(5) ?? '0',
//           'amount': match.group(6) ?? '0',
//         });
//       }
//     }

//     return products;
//   }

//   bool _isHeaderOrFooter(String line) {
//     final lower = line.toLowerCase();
//     return lower.contains('total') ||
//         lower.contains('amount') ||
//         lower.contains('gstin') ||
//         lower.contains('bill no') ||
//         lower.contains('invoice') ||
//         lower.contains('product') ||
//         lower.contains('description') ||
//         lower.contains('qty') ||
//         lower.contains('rate') ||
//         lower.length < 5;
//   }

//   Map<String, String>? _tryPattern1(String line) {
//     // Pattern: Description HSN Qty Rate Amount
//     final match = RegExp(
//             r'^(.+?)\s+(\d{4,8})\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*$')
//         .firstMatch(line);

//     if (match != null) {
//       final desc = match.group(1)?.trim() ?? '';
//       final hsn = match.group(2) ?? '';
//       final qty = match.group(3) ?? '1';
//       final rate = match.group(4) ?? '0';
//       final amount = match.group(5) ?? '0';

//       return {
//         'description': desc,
//         'hsn': hsn,
//         'qty': qty,
//         'box': '',
//         'rate': rate,
//         'amount': amount,
//       };
//     }
//     return null;
//   }

//   Map<String, String>? _tryPattern2(String line) {
//     // Pattern: Description Qty Rate
//     final match = RegExp(r'^(.+?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*$')
//         .firstMatch(line);

//     if (match != null) {
//       final desc = match.group(1)?.trim() ?? '';
//       final qty = match.group(2) ?? '1';
//       final rate = match.group(3) ?? '0';

//       final qtyVal = double.tryParse(qty) ?? 1;
//       final rateVal = double.tryParse(rate) ?? 0;
//       final amount = (qtyVal * rateVal).toStringAsFixed(2);

//       return {
//         'description': desc,
//         'hsn': '',
//         'qty': qty,
//         'box': '',
//         'rate': rate,
//         'amount': amount,
//       };
//     }
//     return null;
//   }

//   Map<String, String>? _tryPattern3(String line) {
//     // Add your custom patterns here
//     return null;
//   }

//   bool _isValidProduct(Map<String, String> product) {
//     final desc = product['description'] ?? '';
//     final qty = double.tryParse(product['qty'] ?? '0') ?? 0;
//     final rate = double.tryParse(product['rate'] ?? '0') ?? 0;

//     return desc.length >= 3 && // Minimum description length
//         desc.length <= 100 && // Maximum description length
//         qty > 0 &&
//         rate >= 0;
//   }

  Widget _headerCell(String text) {
    final isMobile = MediaQuery.of(context).size.width <= 600;

    return Container(
      height: isMobile ? 15 : 30,
      margin: isMobile ? const EdgeInsets.all(4) : const EdgeInsets.all(4),
      alignment: Alignment.center,
      padding: isMobile ? const EdgeInsets.all(1) : const EdgeInsets.all(4),
      decoration: const BoxDecoration(
          border: Border(
        bottom: BorderSide(width: 1, color: Colors.black),
      )),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style:
            TextStyle(fontSize: isMobile ? 9 : 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// Formats roundoff value with + or - sign
  String _formatRoundoff(double value) {
    final formatted = value.toStringAsFixed(2);
    if (value > 0) {
      return '+$formatted';
    } else if (value < 0) {
      return formatted; // Already has minus sign
    } else {
      return '0.00';
    }
  }

  TableRow _taxRow(
      String label, String rightSmall, TextEditingController controller) {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    final bool isDiscount = label == 'Discount';
    return TableRow(
      children: [
        Padding(
          padding: EdgeInsets.all(isMobile ? 2 : 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: isMobile ? 8 : 12)),
              if (isDiscount)
                TextField(
                  controller: controller,
                  cursorColor: Colors.black,
                  style: TextStyle(fontSize: isMobile ? 7 : 12),
                  readOnly: false,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              Text(rightSmall, style: TextStyle(fontSize: isMobile ? 8 : 12)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(2),
          child: TextField(
            controller: controller,
            cursorColor: Colors.black,
            style: TextStyle(
                fontSize: FontWidget.getFooterSize(
                    controller.text, isMobile ? 8 : 12, isMobile ? 8 : 12)),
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

  TableRow _taxDiscRow(
    String label,
    TextEditingController percentController, // _discountIntController
    TextEditingController amountController,
    // _discountedAmountController
  ) {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    return TableRow(
      children: [
        Padding(
          padding: EdgeInsets.all(isMobile ? 2 : 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: isMobile ? 8 : 12),
              ),
              SizedBox(
                width: 35, // Narrow percent field
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: percentController,
                        cursorColor: Colors.black,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: isMobile ? 8 : 12),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    Text('%', style: TextStyle(fontSize: isMobile ? 8 : 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.all(isMobile ? 2 : 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // RIGHT: Amount field
              Expanded(
                flex: 2,
                child: TextField(
                  controller: amountController,
                  cursorColor: Colors.black,
                  style: TextStyle(
                      fontSize: FontWidget.getFooterSize(amountController.text,
                          isMobile ? 8 : 12, isMobile ? 8 : 12)),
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
    );
  }

  //  CLEAR FORM AFTER SUCCESSFUL GENERATION
  void _clearForm() {
    _billNoController.clear();
    _lrNoController.clear();
    _partyController.clear();
    _clientNameController.clear();
    _clientGstinController.clear();
    _clientAdressController.clear();
    _clientCityController.clear();
    _clientCPSController.clear();
    _clientPinController.clear();
    _clientStateController.clear();
    _discountAllController.text = '0';
    _taxableAmountController.text = '0';
    _discountedAmountController.text = '0';
    _totalController.text = '0';
    _sgstAmountController.text = '0';
    _cgstAmountController.text = '0';
    _igstAmountController.text = '0';
    _sgstController.text = '2.5';
    _cgstController.text = '2.5';
    _igstController.text = '0';
    _roundoffController.text = '0.00';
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
    if (_partyAutocompleteController != null) {
      _partyAutocompleteController!.clear();
    }
  }

//  AUTO-INCREMENT BILL NUMBER
  Future<void> _getNextBillNumber() async {
    try {
      // Get the highest bill number for this voucher type
      final snapshot = await _accountCollection('bills')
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

      debugPrint(' Next bill number: ${_billNoController.text}');
    } catch (e) {
      debugPrint(' Error getting next bill number: $e');
      // Fallback to timestamp-based number
      setState(() {
        _billNoController.text =
            DateTime.now().millisecondsSinceEpoch.toString().substring(7);
      });
    }
  }

  Widget _buildHeader() {
    final isMobile = MediaQuery.of(context).size.width <= 600;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 1, color: Colors.black),
      ),
      padding: isMobile
          ? const EdgeInsets.symmetric(vertical: 2, horizontal: 2)
          : const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'GSTIN: ${_accountGstin.isEmpty ? 'N/A' : _accountGstin}',
                style: TextStyle(
                  fontSize: isMobile ? 6 : 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(
                  '|| Swami - Shreeji ||',
                  style: TextStyle(
                    fontSize: isMobile ? 8 : 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ]),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Pranav - 9879929270',
                    style: TextStyle(
                      fontSize: isMobile ? 7 : 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Aakash - 9408890989',
                    style: TextStyle(
                      fontSize: isMobile ? 7 : 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (voucherLogoImage != null)
                Image(
                  image: voucherLogoImage!,
                  width: isMobile ? 300 : 500,
                  height: isMobile ? 20 : 40,
                  fit: BoxFit.fitHeight,
                )
              else
                SizedBox(
                    width: isMobile ? 300 : 500,
                    height: isMobile ? 20 : 40,
                    child: const SizedBox.shrink()),
            ],
          ),
          SizedBox(height: isMobile ? 6 : 8),
          Container(
            padding: EdgeInsets.only(
              top: 4,
            ),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(width: 1, color: Colors.black)),
            ),
            child: Center(
              child: Text(
                'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style: TextStyle(
                    fontSize: isMobile ? 8 : 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsAndSign() {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    return Container(
      padding: isMobile
          ? const EdgeInsets.symmetric(horizontal: 2, vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(width: 1, color: Colors.black),
      ),
      child: Column(
        //  Changed from Row to Column
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Terms section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: Terms & Conditions
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Terms & Condition :',
                      style: TextStyle(
                        fontSize: isMobile ? 8 : 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '> Goods Once Sold Will Not Be Accepted Back.',
                      style: TextStyle(fontSize: isMobile ? 6 : 10),
                    ),
                    Text(
                      '> To Pay Aangadiya Will Not Be Accepted.',
                      style: TextStyle(fontSize: isMobile ? 6 : 10),
                    ),
                    Text(
                      '> If Payment Will Be Made After 45 Days, Then 24% Interest Will Be Charged.',
                      style: TextStyle(fontSize: isMobile ? 6 : 10),
                    ),
                    Text(
                      '> Sunday & All Holiday\'s Are Closed.',
                      style: TextStyle(fontSize: isMobile ? 6 : 10),
                    ),
                    Text(
                      '> Subject To Ahmedabad Jurisdiction.',
                      style: TextStyle(fontSize: isMobile ? 6 : 10),
                    ),
                  ],
                ),
              ),
              SizedBox(width: isMobile ? 10 : 20),
              // Right: Logo signature
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'For,',
                      style: TextStyle(
                        fontSize: isMobile ? 8 : 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    if (voucherLogoImage != null)
                      Image(
                          image: voucherLogoImage!,
                          width: isMobile ? 100 : 150,
                          height: isMobile ? 10 : 40,
                          fit: BoxFit.contain)
                    else
                      SizedBox(
                          width: isMobile ? 100 : 150,
                          height: isMobile ? 30 : 40,
                          child:  const SizedBox.shrink()),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          // Bottom: Computer generated message
          Center(
            child: Text(
              'This is a Computer Generated Bill and Does Not Require Signature.',
              style: TextStyle(
                fontSize: isMobile ? 8 : 10,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 600;
    double rowHeight = isMobile ? 18 : 50;

    final int totalRows =
        isMobile ? (235 / rowHeight).floor() : (700 / rowHeight).floor();

    final int emptyRows =
        totalRows > products.length ? totalRows - products.length : 0;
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

            //  Check if we're on the last product's amount field
            if (currentFocus?.context?.widget is TextField) {
              final textField = currentFocus?.context?.widget as TextField;
              final isAmountField = products
                  .any((p) => p.amountController == textField.controller);
              final isLastProduct = products.isNotEmpty &&
                  textField.controller == products.last.amountController;

              if (isAmountField && isLastProduct) {
                //  Add new row when pressing Enter on last product's amount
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
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: Stack(
              children: [
                 Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                         padding: EdgeInsets.only(top:10),
                          child: Column(
                            children: [
                              Center(
                                child: Container(
                                  width: 800,
                                  padding: isMobile
                                      ? const EdgeInsets.all(5)
                                      : const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: const Color.fromARGB(
                                        255, 255, 255, 255),
                                    border: Border.all(
                                        width: 1, color: Colors.black),
                                  ),
                                  child: Column(
                                    children: [
                                      // Top section with client info and bill details
                                      _buildHeader(),
                                      // Top section with client info and bill details
                                      Container(
                                        padding: isMobile
                                            ? const EdgeInsets.only(
                                                top: 4, bottom: 4)
                                            : const EdgeInsets.only(
                                                top: 6, bottom: 6),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            //  LEFT: Client details (Ms, Address, GSTIN)
                                            Expanded(
                                              flex: 2,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                margin: isMobile
                                                    ? const EdgeInsets.only(
                                                        right: 4)
                                                    : const EdgeInsets.only(
                                                        right: 6),
                                                padding: isMobile
                                                    ? const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 4,
                                                        vertical: 6)
                                                    : const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 12),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    // Ms. with Autocomplete
                                                    Row(
                                                      children: [
                                                        Text(
                                                          "M/s.",
                                                          style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 9
                                                                : 13,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                        SizedBox(
                                                            width: isMobile
                                                                ? 4
                                                                : 10),
                                                        Expanded(
                                                          child:
                                                              _ledgerAutocomplete(), //  Auto-complete
                                                        ),
                                                      ],
                                                    ),
                                                    Container(
                                                        height: 0.5,
                                                        color: Colors.black),
                                                    SizedBox(
                                                        height:
                                                            isMobile ? 4 : 12),

                                                    // Address (auto-filled)
                                                    Row(
                                                      children: [
                                                        SizedBox(
                                                            width: isMobile
                                                                ? 25
                                                                : 40),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _clientAdressController,
                                                            cursorColor:
                                                                Colors.black,

                                                            maxLines:
                                                                1, //  Allows unlimited lines
                                                            minLines:
                                                                1, //  Starts as single line
                                                            expands: false,
                                                            style: TextStyle(
                                                                fontSize: FontWidget
                                                                    .getCitySize(
                                                                        _clientAdressController
                                                                            .text,
                                                                        isMobile
                                                                            ? 7
                                                                            : 10,
                                                                        9),
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis),
                                                            readOnly: false,

                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Container(
                                                        height: 0.5,
                                                        color: Colors.black),
                                                    SizedBox(
                                                        height:
                                                            isMobile ? 4 : 11),
                                                    Row(
                                                      children: [
                                                        SizedBox(
                                                            width: isMobile
                                                                ? 25
                                                                : 40),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _clientCPSController,
                                                            cursorColor:
                                                                Colors.black,
                                                            maxLines: 1,
                                                            minLines: 1,
                                                            expands: false,
                                                            readOnly: false,
                                                            style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getCitySize(
                                                                      _clientCPSController
                                                                          .text,
                                                                      isMobile
                                                                          ? 7
                                                                          : 10,
                                                                      9),
                                                            ),
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Container(
                                                        height: 0.5,
                                                        color: Colors.black),
                                                    SizedBox(
                                                        height:
                                                            isMobile ? 4 : 11),

                                                    // Buyer's GSTIN (auto-filled)
                                                    Row(
                                                      children: [
                                                        Text(
                                                          "GSTIN. ",
                                                          style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 8
                                                                : 13,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                        SizedBox(
                                                            width: isMobile
                                                                ? 3
                                                                : 10),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _clientGstinController,
                                                            cursorColor:
                                                                Colors.black,
                                                            style: TextStyle(
                                                                fontSize:
                                                                    isMobile
                                                                        ? 8
                                                                        : 13),
                                                            readOnly: true,
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Container(
                                                        height: 0.5,
                                                        color: Colors.black),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            //  RIGHT: Bill No, Date, LR No
                                            Expanded(
                                              flex: 1,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Container(
                                                    padding: isMobile
                                                        ? const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 4,
                                                            vertical: 2)
                                                        : const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 8,
                                                            vertical: 6),
                                                    decoration: BoxDecoration(
                                                      border: Border(
                                                        top: BorderSide(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        left: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                        right: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Bill No. ',
                                                          style: TextStyle(
                                                              fontSize: isMobile
                                                                  ? 9
                                                                  : 13),
                                                        ),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _billNoController,
                                                            cursorColor:
                                                                Colors.black,
                                                            style: TextStyle(
                                                                fontSize:
                                                                    isMobile
                                                                        ? 9
                                                                        : 13),
                                                            readOnly: false,
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: isMobile
                                                        ? const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 4,
                                                            vertical: 2)
                                                        : const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 8,
                                                            vertical: 6),
                                                    decoration: BoxDecoration(
                                                      border: Border(
                                                        top: BorderSide(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        left: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                        right: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text('Date : ',
                                                            style: TextStyle(
                                                                fontSize:
                                                                    isMobile
                                                                        ? 9
                                                                        : 13)),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _dateController,
                                                            cursorColor:
                                                                Colors.black,

                                                            style: TextStyle(
                                                                fontSize:
                                                                    isMobile
                                                                        ? 9
                                                                        : 13),
                                                            readOnly:
                                                                false, //  Allow manual typing
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                              hintText:
                                                                  'dd/MM/yyyy',
                                                            ),
                                                          ),
                                                        ),
                                                        //  Calendar icon button
                                                        InkWell(
                                                          onTap: _selectDate,
                                                          child: Padding(
                                                            padding: isMobile
                                                                ? EdgeInsets
                                                                    .only(
                                                                        left: 1)
                                                                : EdgeInsets
                                                                    .only(
                                                                        left:
                                                                            4),
                                                            child: Icon(
                                                              Iconsax
                                                                  .calendar_2,
                                                              size: 14,
                                                              color: Color
                                                                  .fromARGB(
                                                                      255,
                                                                      63,
                                                                      63,
                                                                      63),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: isMobile
                                                        ? const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 4,
                                                            vertical: 2)
                                                        : const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 8,
                                                            vertical: 6),
                                                    decoration: BoxDecoration(
                                                      border: Border(
                                                        top: BorderSide(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        left: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                        right: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'L.R. No. ',
                                                          style: TextStyle(
                                                              fontSize: isMobile
                                                                  ? 9
                                                                  : 13),
                                                        ),
                                                        Expanded(
                                                          child: TextField(
                                                            controller:
                                                                _lrNoController,
                                                            cursorColor:
                                                                Colors.black,
                                                            style: TextStyle(
                                                                fontSize: FontWidget
                                                                    .getLRSize(
                                                                        _lrNoController
                                                                            .text,
                                                                        isMobile
                                                                            ? 9
                                                                            : 13,
                                                                        11)),
                                                            readOnly: false,
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: isMobile
                                                        ? const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 4,
                                                            vertical: 2)
                                                        : const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 8,
                                                            vertical: 6),
                                                    decoration: BoxDecoration(
                                                      border: Border(
                                                        top: BorderSide(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        left: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                        right: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                        bottom: BorderSide(
                                                            color: Colors.black,
                                                            width: 1),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Party : ',
                                                          style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getPartyNameSize(
                                                                      _partyController
                                                                          .text,
                                                                      isMobile
                                                                          ? 9
                                                                          : 13,
                                                                      11)),
                                                        ),
                                                        Expanded(
                                                          child:
                                                              _partyAutocomplete(),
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
                                      SizedBox(height: isMobile ? 4 : 6),

                                      // Products table (horizontal scroll to avoid overflow)
                                      Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: isMobile ? 25 : 40,
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  top: BorderSide(
                                                      width: 1,
                                                      color: Colors.black),
                                                  left: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                  right: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                ),
                                              ),
                                              child: _headerCell('No.'),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  border: Border(
                                                    top: BorderSide(
                                                        width: 1,
                                                        color: Colors.black),
                                                    left: BorderSide(
                                                        color: Colors.black,
                                                        width: 1),
                                                    right: BorderSide(
                                                        color: Colors.black,
                                                        width: 1),
                                                  ),
                                                ),
                                                child: _headerCell('Products'),
                                              ),
                                            ),
                                            Container(
                                              width: isMobile ? 40 : 75,
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  top: BorderSide(
                                                      width: 1,
                                                      color: Colors.black),
                                                  left: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                  right: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                ),
                                              ),
                                              child: _headerCell('HSN'),
                                            ),
                                            Container(
                                              width: isMobile ? 30 : 75,
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  top: BorderSide(
                                                      width: 1,
                                                      color: Colors.black),
                                                  left: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                  right: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                ),
                                              ),
                                              child: _headerCell('Qty.'),
                                            ),
                                            Container(
                                              width: isMobile ? 40 : 80,
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  top: BorderSide(
                                                      width: 1,
                                                      color: Colors.black),
                                                  left: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                  right: BorderSide(
                                                      color: Colors.black,
                                                      width: 1),
                                                ),
                                              ),
                                              child: _headerCell('Rate'),
                                            ),
                                            if (_selectedFormat == 2)
                                              Container(
                                                width: isMobile ? 40 : 80,
                                                decoration: BoxDecoration(
                                                  border: Border(
                                                    top: BorderSide(
                                                        width: 1,
                                                        color: Colors.black),
                                                    left: BorderSide(
                                                        color: Colors.black,
                                                        width: 1),
                                                    right: BorderSide(
                                                        color: Colors.black,
                                                        width: 1),
                                                  ),
                                                ),
                                                child: _headerCell('Disc. (%)'),
                                              ),
                                            Container(
                                              width: isMobile ? 50 : 90,
                                              decoration: BoxDecoration(
                                                  border: Border(
                                                top: BorderSide(
                                                    width: 1,
                                                    color: Colors.black),
                                                left: BorderSide(
                                                    color: Colors.black,
                                                    width: 1),
                                                right: BorderSide(
                                                    color: Colors.black,
                                                    width: 1),
                                              )),
                                              child: _headerCell('Amount'),
                                            ),
                                          ]),
                                      SizedBox(
                                        height: isMobile
                                            ? _selectedFormat == 2
                                                ? 260
                                                : 230
                                            : 700,
                                        child: Scrollbar(
                                          controller: _productScrollController,
                                          thumbVisibility: !isMobile,
                                          child: SingleChildScrollView(
                                            controller: _productScrollController,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Left narrow column: No.
                                              Container(
                                                width: isMobile ? 25 : 40,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                child: Column(
                                                  children: [
                                                    ...products
                                                        .asMap()
                                                        .entries
                                                        .map((entry) {
                                                      return Container(
                                                        height: rowHeight,
                                                        alignment:
                                                            Alignment.center,
                                                        child: Text(
                                                          '${entry.key + 1}',
                                                          style: TextStyle(
                                                              fontSize: isMobile
                                                                  ? 8
                                                                  : 13),
                                                        ),
                                                      );
                                                    }),
                                                    ...List.generate(
                                                      emptyRows,
                                                      (_) => Container(
                                                        height: rowHeight,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ), // Products column
                                              Expanded(
                                                flex: 3,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                        width: 1,
                                                        color: Colors.black),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    children: [
                                                      ...products
                                                          .map((product) {
                                                        return Container(
                                                          height: rowHeight,
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(4),
                                                          alignment: Alignment
                                                              .centerLeft,
                                                          child: TextField(
                                                            controller: product
                                                                .descriptionController,
                                                            cursorColor:
                                                                Colors.black,
                                                            style: TextStyle(
                                                                fontSize: FontWidget
                                                                    .getProductDescriptSize(
                                                                        product
                                                                            .descriptionController
                                                                            .text,
                                                                        isMobile
                                                                            ? 7
                                                                            : 11,
                                                                        10)),
                                                            readOnly: false,
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                            ),
                                                          ),
                                                        );
                                                      }),
                                                      ...List.generate(
                                                        emptyRows,
                                                        (_) => Container(
                                                          height: rowHeight,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // HSN
                                              Container(
                                                width: isMobile ? 40 : 75,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                child: Column(
                                                  children: [
                                                    ...products.map((product) {
                                                      return Container(
                                                        height:
                                                            isMobile ? 18 : 50,
                                                        alignment:
                                                            Alignment.center,
                                                        child: TextField(
                                                          controller: product
                                                              .hsnController,
                                                          cursorColor:
                                                              Colors.black,
                                                          style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getHSNSize(
                                                                      product
                                                                          .hsnController
                                                                          .text,
                                                                      isMobile
                                                                          ? 6
                                                                          : 14,
                                                                      9)),
                                                          readOnly: false,
                                                          decoration:
                                                              const InputDecoration(
                                                            border: InputBorder
                                                                .none,
                                                            isDense: true,
                                                            contentPadding:
                                                                EdgeInsets.all(
                                                                    4),
                                                          ),
                                                        ),
                                                      );
                                                    }),
                                                    ...List.generate(
                                                      emptyRows,
                                                      (_) => Container(
                                                        height: rowHeight,
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ),
                                              // Qty
                                              Container(
                                                width: isMobile ? 30 : 75,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                child: Column(
                                                  children: [
                                                    ...products.map((product) {
                                                      return Container(
                                                        height: rowHeight,
                                                        alignment:
                                                            Alignment.center,
                                                        child: TextField(
                                                          controller: product
                                                              .qtyController,
                                                          cursorColor:
                                                              Colors.black,
                                                          style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getQtySize(
                                                                      product
                                                                          .qtyController
                                                                          .text,
                                                                      isMobile
                                                                          ? 8
                                                                          : 14,
                                                                      10)),
                                                          readOnly: false,
                                                          decoration:
                                                              const InputDecoration(
                                                            border: InputBorder
                                                                .none,
                                                            isDense: true,
                                                            contentPadding:
                                                                EdgeInsets.all(
                                                                    4),
                                                          ),
                                                        ),
                                                      );
                                                    }),
                                                    ...List.generate(
                                                      emptyRows,
                                                      (_) => Container(
                                                        height: rowHeight,
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ),
                                              // Rate
                                              Container(
                                                width: isMobile ? 40 : 75,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                child: Column(
                                                  children: [
                                                    ...products.map((product) {
                                                      return Container(
                                                        height: rowHeight,
                                                        alignment:
                                                            Alignment.center,
                                                        child: TextField(
                                                          controller: product
                                                              .rateController,
                                                          cursorColor:
                                                              Colors.black,
                                                          style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getRateSize(
                                                                      product
                                                                          .rateController
                                                                          .text,
                                                                      isMobile
                                                                          ? 8
                                                                          : 14,
                                                                      10)),
                                                          readOnly: false,
                                                          decoration:
                                                              const InputDecoration(
                                                            border: InputBorder
                                                                .none,
                                                            isDense: true,
                                                            contentPadding:
                                                                EdgeInsets.all(
                                                                    4),
                                                          ),
                                                        ),
                                                      );
                                                    }),
                                                    ...List.generate(
                                                      emptyRows,
                                                      (_) => Container(
                                                        height: rowHeight,
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ),
                                              if (_selectedFormat == 2)
                                                Container(
                                                  width: isMobile ? 40 : 80,
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                        width: 1,
                                                        color: Colors.black),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      ...products
                                                          .map((product) {
                                                        return Container(
                                                          height: rowHeight,
                                                          alignment:
                                                              Alignment.center,
                                                          child: TextField(
                                                            controller: product
                                                                .discountIntController,
                                                            cursorColor:
                                                                Colors.black,
                                                            style: TextStyle(
                                                                fontSize: FontWidget
                                                                    .getRateSize(
                                                                        product
                                                                            .discountIntController
                                                                            .text,
                                                                        isMobile
                                                                            ? 8
                                                                            : 14,
                                                                        10)),
                                                            readOnly: false,
                                                            decoration:
                                                                const InputDecoration(
                                                              border:
                                                                  InputBorder
                                                                      .none,
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .all(4),
                                                            ),
                                                          ),
                                                        );
                                                      }),
                                                      ...List.generate(
                                                        emptyRows,
                                                        (_) => Container(
                                                          height: rowHeight,
                                                        ),
                                                      )
                                                    ],
                                                  ),
                                                ),

                                              // Amount Rs Ps
                                              Container(
                                                width: isMobile ? 50 : 90,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                      width: 1,
                                                      color: Colors.black),
                                                ),
                                                child: Column(
                                                  children: [
                                                    ...products.map((product) {
                                                      return Container(
                                                        height: rowHeight,
                                                        alignment:
                                                            Alignment.center,
                                                        child: TextField(
                                                          controller: product
                                                              .amountController,
                                                          cursorColor:
                                                              Colors.black,
                                                          style: TextStyle(
                                                              fontSize: FontWidget
                                                                  .getAmountSize(
                                                                      product
                                                                          .amountController
                                                                          .text,
                                                                      isMobile
                                                                          ? 8
                                                                          : 14,
                                                                      10)),
                                                          readOnly: true,
                                                          decoration:
                                                              const InputDecoration(
                                                            border: InputBorder
                                                                .none,
                                                            isDense: true,
                                                            contentPadding:
                                                                EdgeInsets.all(
                                                                    4),
                                                          ),
                                                        ),
                                                      );
                                                    }),
                                                    ...List.generate(
                                                      emptyRows,
                                                      (_) => Container(
                                                        height: rowHeight,
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      ),
                                      SizedBox(height: isMobile ? 4 : 20),  
                                      if (_selectedFormat == 2)
                                        SizedBox(
                                          height: isMobile ? 100 : 160,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              // Left: Bank details and amount in words
                                              Expanded(
                                                flex: isMobile ? 1 : 2,
                                                child: Container(
                                                  width: isMobile ? 300 : 350,
                                                  margin: const EdgeInsets.only(
                                                      top: 0,
                                                      right: 6,
                                                      bottom: 0),
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                        width: 1,
                                                        color: Colors.black),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.all(8),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _accountBank,
                                                        style: TextStyle(
                                                          fontSize:
                                                              isMobile ? 8 : 15,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      SizedBox(height: 2),
                                                      Text(
                                                        'A/C No. : ${_accountBankAc}',
                                                        style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 7
                                                                : 13),
                                                      ),
                                                      SizedBox(height: 2),
                                                      Text(
                                                        'IFSC Code : ${_accountIfsc}',
                                                        style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 7
                                                                : 13),
                                                      ),
                                                      const Spacer(),
                                                      Container(
                                                        height:
                                                            isMobile ? 35 : 80,
                                                        decoration:
                                                            BoxDecoration(
                                                          border: Border.all(
                                                              width: isMobile
                                                                  ? 0.5
                                                                  : 1,
                                                              color:
                                                                  Colors.black),
                                                        ),
                                                        padding: isMobile
                                                            ? const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 4,
                                                                vertical: 2)
                                                            : const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 3),
                                                        child: Row(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              'Rupees: ',
                                                              style: TextStyle(
                                                                  fontSize:
                                                                      isMobile
                                                                          ? 8
                                                                          : 15,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold),
                                                            ),
                                                            SizedBox(width: 5),
                                                            Expanded(
                                                              child: Text(
                                                                convertToWords(_grandTotalController
                                                                        .text
                                                                        .isEmpty
                                                                    ? '0'
                                                                    : _grandTotalController
                                                                        .text),
                                                                style:
                                                                    TextStyle(
                                                                  fontSize:
                                                                      isMobile
                                                                          ? 7
                                                                          : 15,
                                                                ),
                                                                overflow:
                                                                    TextOverflow
                                                                        .visible,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),

                                              // Bottom section with bank details and tax calculations
                                              Expanded(
                                                flex: 1,
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    // Right: Discount / Taxes table
                                                    Expanded(
                                                      flex: 1,
                                                      child: Table(
                                                        border: TableBorder.all(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        columnWidths: const {
                                                          0: FlexColumnWidth(2),
                                                          1: FlexColumnWidth(1),
                                                        },
                                                        children: [
                                                          _taxRow('TOTAL', '',
                                                              _taxableAmountController),
                                                          // _taxDiscRow('Discount',_discountIntController,
                                                          //     _discountedAmountController),

                                                          _taxDiscRow(
                                                              'SGST',
                                                              _sgstController,
                                                              _sgstAmountController),
                                                          _taxDiscRow(
                                                              'CGST',
                                                              _cgstController,
                                                              _cgstAmountController),
                                                          _taxDiscRow(
                                                              'IGST',
                                                              _igstController,
                                                              _igstAmountController),
                                                          _taxRow(
                                                              'ROUND OFF',
                                                              '',
                                                              _roundoffController),
                                                          TableRow(
                                                            decoration:
                                                                const BoxDecoration(
                                                                    color: Colors
                                                                        .grey),
                                                            children: [
                                                              Padding(
                                                                padding:
                                                                    EdgeInsets
                                                                        .all(2),
                                                                child: Text(
                                                                  'G.TOTAL',
                                                                  style:
                                                                      TextStyle(
                                                                    fontSize:
                                                                        isMobile
                                                                            ? 9
                                                                            : 15,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                                ),
                                                              ),
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(2),
                                                                child:
                                                                    TextField(
                                                                  controller:
                                                                      _grandTotalController,
                                                                  cursorColor:
                                                                      Colors
                                                                          .black,
                                                                  style: TextStyle(
                                                                      fontSize: FontWidget.getFooterSize(
                                                                          _grandTotalController
                                                                              .text,
                                                                          10,
                                                                          7),
                                                                      color: Colors
                                                                          .black),
                                                                  readOnly:
                                                                      false,
                                                                  decoration:
                                                                      const InputDecoration(
                                                                    border:
                                                                        InputBorder
                                                                            .none,
                                                                    isDense:
                                                                        true,
                                                                    contentPadding:
                                                                        EdgeInsets
                                                                            .zero,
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
                                            ],
                                          ),
                                        ),
                                      if (_selectedFormat != 2)
                                        SizedBox(
                                          height: isMobile ? 130 : 210,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              // Left: Bank details and amount in words
                                              Expanded(
                                                flex: isMobile ? 1 : 2,
                                                child: Container(
                                                  margin: isMobile
                                                      ? const EdgeInsets.only(
                                                          top: 0,
                                                          right: 4,
                                                          bottom: 0)
                                                      : const EdgeInsets.only(
                                                          top: 0,
                                                          right: 6,
                                                          bottom: 0),
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                        width: 1,
                                                        color: Colors.black),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.all(8),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _accountBank,
                                                        style: TextStyle(
                                                          fontSize:
                                                              isMobile ? 8 : 15,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      SizedBox(height: 4),
                                                      Text(
                                                        'A/C No. : ${_accountBankAc}',
                                                        style: TextStyle(
                                                          fontSize:
                                                              isMobile ? 7 : 13,
                                                        ),
                                                      ),
                                                      SizedBox(height: 2),
                                                      Text(
                                                        'IFSC Code : ${_accountIfsc}',
                                                        style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 7
                                                                : 13),
                                                      ),
                                                      Spacer(),
                                                      Container(
                                                        height:
                                                            isMobile ? 35 : 50,
                                                        decoration:
                                                            BoxDecoration(
                                                          border: Border.all(
                                                              width: isMobile
                                                                  ? 0.5
                                                                  : 1,
                                                              color:
                                                                  Colors.black),
                                                        ),
                                                        padding: isMobile
                                                            ? const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 6,
                                                                vertical: 2)
                                                            : const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 3),
                                                        child: Row(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              'Rupees: ',
                                                              style: TextStyle(
                                                                  fontSize:
                                                                      isMobile
                                                                          ? 7
                                                                          : 15,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold),
                                                            ),
                                                            SizedBox(
                                                                width: isMobile
                                                                    ? 5
                                                                    : 10),
                                                            Expanded(
                                                              child: Text(
                                                                convertToWords(_grandTotalController
                                                                        .text
                                                                        .isEmpty
                                                                    ? '0'
                                                                    : _grandTotalController
                                                                        .text),
                                                                style: TextStyle(
                                                                    fontSize:
                                                                        isMobile
                                                                            ? 6
                                                                            : 15),
                                                                overflow:
                                                                    TextOverflow
                                                                        .visible,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),

                                              // Bottom section with bank details and tax calculations
                                              Expanded(
                                                flex: 1,
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    // Right: Discount / Taxes table
                                                    Expanded(
                                                      flex: 1,
                                                      child: Table(
                                                        border: TableBorder.all(
                                                            width: 1,
                                                            color:
                                                                Colors.black),
                                                        columnWidths: const {
                                                          0: FlexColumnWidth(2),
                                                          1: FlexColumnWidth(1),
                                                        },
                                                        children: [
                                                          _taxRow('TOTAL', '',
                                                              _totalController),
                                                          _taxDiscRow(
                                                              'Discount',
                                                              _discountAllController,
                                                              _discountedAmountController),
                                                          _taxRow(
                                                              'Taxable Amt.',
                                                              '',
                                                              _taxableAmountController),
                                                          _taxDiscRow(
                                                              'SGST',
                                                              _sgstController,
                                                              _sgstAmountController),
                                                          _taxDiscRow(
                                                              'CGST',
                                                              _cgstController,
                                                              _cgstAmountController),
                                                          _taxDiscRow(
                                                              'IGST',
                                                              _igstController,
                                                              _igstAmountController),
                                                          _taxRow(
                                                              'ROUND OFF',
                                                              '',
                                                              _roundoffController),
                                                          TableRow(
                                                            decoration:
                                                                const BoxDecoration(
                                                                    color: Colors
                                                                        .grey),
                                                            children: [
                                                              Padding(
                                                                padding:
                                                                    EdgeInsets
                                                                        .all(2),
                                                                child: Text(
                                                                  'G.TOTAL',
                                                                  style:
                                                                      TextStyle(
                                                                    fontSize:
                                                                        isMobile
                                                                            ? 9
                                                                            : 15,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                                ),
                                                              ),
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(2),
                                                                child:
                                                                    TextField(
                                                                  controller:
                                                                      _grandTotalController,
                                                                  cursorColor:
                                                                      Colors
                                                                          .black,
                                                                  style: TextStyle(
                                                                      fontSize: FontWidget.getFooterSize(
                                                                          _grandTotalController
                                                                              .text,
                                                                          10,
                                                                          7),
                                                                      color: Colors
                                                                          .black),
                                                                  readOnly:
                                                                      false,
                                                                  decoration:
                                                                      const InputDecoration(
                                                                    border:
                                                                        InputBorder
                                                                            .none,
                                                                    isDense:
                                                                        true,
                                                                    contentPadding:
                                                                        EdgeInsets
                                                                            .zero,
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
                                            ],
                                          ),
                                        ),
                                      SizedBox(
                                        height: isMobile ? 4 : 10,
                                      ),
                                      _buildTermsAndSign(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                //   Positioned(
                //     right: 10,
                //     child: SizedBox(
                //       height: 40,
                //       width: 380,
                //       child: Container(
                //         decoration: BoxDecoration(
                //           borderRadius: BorderRadius.circular(10),
                //           border: Border.all(
                //               color: const Color.fromARGB(255, 152, 152, 152),
                //               width: 1),
                //         ),
                //         child: ClipRRect(
                //           borderRadius: BorderRadius.circular(10),
                //           child: BackdropFilter(
                //               filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                //               child: Container(
                //                 decoration: BoxDecoration(
                //                   color: Colors.white.withOpacity(0.35),
                //                   borderRadius: BorderRadius.circular(10),
                //                   border: Border.all(
                //                       color: Colors.white.withOpacity(0.2)),
                //                   boxShadow: [
                //                     BoxShadow(
                //                       color: Colors.black.withOpacity(0.08),
                //                       blurRadius: 16,
                //                       offset: Offset(0, 4),
                //                     ),
                //                   ],
                //                 ),
                //                 child: Row(
                //                   mainAxisAlignment: MainAxisAlignment.start,
                //                   crossAxisAlignment: CrossAxisAlignment.stretch,
                //                   children: [
                //                     GestureDetector(
                //                       onTap: _importFromPdf,
                //                       child: Container(
                //                         padding:
                //                             EdgeInsets.symmetric(horizontal: 20),
                //                         decoration: BoxDecoration(
                //                           border: Border(
                //                             right: BorderSide(
                //                               width: 1,
                //                               color: const Color.fromARGB(
                //                                   255, 152, 152, 152),
                //                             ),
                //                           ),
                //                         ),
                //                         child: Row(
                //                           children: [
                //                             if (_isProcessingPdf)
                //                               SizedBox(
                //                                   width: 50,
                //                                   height: 8,
                //                                   child: JumpingDots(
                //                                     color: const Color.fromARGB(
                //                                         255, 104, 104, 104),
                //                                     numberOfDots: 4,
                //                                     innerPadding: 0.6,
                //                                   )),
                //                             if (!_isProcessingPdf)
                //                               Text('Import',
                //                                   style: TextStyle(
                //                                     fontSize: 15,
                //                                     color: const Color.fromARGB(
                //                                         255, 39, 39, 39),
                //                                   )),
                //                           ],
                //                         ),
                //                       ),
                //                     ),
                //                     // ElevatedButton(
                //                     //     onPressed: _generateBill,
                //                     //     style: ElevatedButton.styleFrom(
                //                     //       backgroundColor:
                //                     //           const Color.fromARGB(255, 191, 191, 191),
                //                     //       foregroundColor: const Color.fromARGB(255, 36, 36, 36),
                //                     //       padding: const EdgeInsets.symmetric(
                //                     //         horizontal: 14,
                //                     //         vertical: 12,
                //                     //       ),
                //                     //       shape: RoundedRectangleBorder(
                //                     //         borderRadius:
                //                     //             BorderRadius.circular(10),
                //                     //       ),
                //                     //     ),
                //                     //     child: Text(
                //                     //         isEditMode ? 'Update' : 'Generate'),
                //                     //   ),
                //                     //   ElevatedButton.icon(
                //                     //     onPressed: _clearForm,
                //                     //     icon: Icon(Icons.refresh),
                //                     //     label: Text('Reset'),
                //                     //     style: ElevatedButton.styleFrom(
                //                     //       backgroundColor:
                //                     //           const Color.fromARGB(115, 220, 100, 100),
                //                     //       foregroundColor: Colors.white,
                //                     //       padding: const EdgeInsets.symmetric(
                //                     //         horizontal: 14,
                //                     //         vertical: 12,
                //                     //       ),
                //                     //       shape: RoundedRectangleBorder(
                //                     //         borderRadius:
                //                     //             BorderRadius.circular(10),
                //                     //       ),
                //                     //     ),
                //                     //   ),
                //                     // ],

                //                     GestureDetector(
                //                       onTap: _generateBill,
                //                       child: Container(
                //                         padding:
                //                             EdgeInsets.symmetric(horizontal: 20),
                //                         decoration: BoxDecoration(
                //                           border: Border(
                //                             right: BorderSide(
                //                               width: 1,
                //                               color: const Color.fromARGB(
                //                                   255, 152, 152, 152),
                //                             ),
                //                           ),
                //                         ),
                //                         child: Row(
                //                           children: [
                //                             if (_isGeneratingPdf)
                //                               SizedBox(
                //                                 width: 50,
                //                                 height: 8,
                //                                 child: JumpingDots(
                //                                   color: const Color.fromARGB(
                //                                       255, 56, 56, 56),
                //                                   numberOfDots: 4,
                //                                   innerPadding: 0.7,
                //                                 ),
                //                               )
                //                             else
                //                               Text('Generate',
                //                                   style: TextStyle(
                //                                     fontSize: 15,
                //                                     color: const Color.fromARGB(
                //                                         255, 39, 39, 39),
                //                                   )),
                //                           ],
                //                         ),
                //                       ),
                //                     ),
                //                     GestureDetector(
                //                       onTap: () => setState(() {}),
                //                       child: Container(
                //                         padding:
                //                             EdgeInsets.symmetric(horizontal: 20),
                //                         decoration: BoxDecoration(
                //                           border: Border(
                //                             right: BorderSide(
                //                               width: 1,
                //                               color: const Color.fromARGB(
                //                                   255, 152, 152, 152),
                //                             ),
                //                           ),
                //                         ),
                //                         child: Row(
                //                           children: [
                //                             Text('Reload',
                //                                 style: TextStyle(
                //                                   fontSize: 15,
                //                                   color: const Color.fromARGB(
                //                                       255, 39, 39, 39),
                //                                 )),
                //                           ],
                //                         ),
                //                       ),
                //                     ),

                //                     GestureDetector(
                //                       onTap: _clearForm,
                //                       child: Container(
                //                         padding:
                //                             EdgeInsets.symmetric(horizontal: 20),
                //                         child: Row(
                //                           children: [
                //                             Text('Reset',
                //                                 style: TextStyle(
                //                                   fontSize: 15,
                //                                   color: const Color.fromARGB(
                //                                       255, 39, 39, 39),
                //                                 )),
                //                           ],
                //                         ),
                //                       ),
                //                     ),
                //                   ],
                //                 ),
                //               )),
                //         ),
                //       ),
                //     ),
                //   ),
                if (_isGeneratingPdf | _isProcessingPdf)
                  Container(
                    color: Colors.black.withValues(alpha: 0.80),
                    child: const Center(child: JumpingDotsLoader()),
                  ),
              ],
            ),
            bottomNavigationBar: !_isGeneratingPdf
                ? ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        color: Theme.of(context).scaffoldBackgroundColor.withAlpha(120),
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(6, 8, 6, 15),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                              ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                flex: 1,
                                child: GestureDetector(
                                  onTap: _importFromLocalFile,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary
                                          .withAlpha(60),
                                      border: Border.all(
                                        width: 1,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Import',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 1,
                                child: GestureDetector(
                                  onTap:
                                      _isProcessingPdf ? null : _generateBill,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary
                                          .withAlpha(60),
                                      border: Border.all(
                                        width: 1,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Generate',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 1,
                                child: GestureDetector(
                                  onTap: () => setState(() {}),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary
                                          .withAlpha(60),
                                      border: Border.all(
                                        width: 1,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Reload',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 1,
                                child: GestureDetector(
                                  onTap: _clearForm,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary
                                          .withAlpha(60),
                                      border: Border.all(
                                        width: 1,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Reset',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

class ProductData {
  final String description;
  final String hsn;
  final String qty;
  final String box;
  final String rate;
  final String amount;

  ProductData({
    required this.description,
    required this.hsn,
    required this.qty,
    required this.box,
    required this.rate,
    required this.amount,
  });
}
