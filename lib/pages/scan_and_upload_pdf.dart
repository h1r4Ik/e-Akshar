import 'package:flutter/material.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:image/image.dart' as img_pkg;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:async';

class GeminiApiKeyManager {
  static final GeminiApiKeyManager _instance = GeminiApiKeyManager._internal();
  factory GeminiApiKeyManager() => _instance;
  GeminiApiKeyManager._internal();

  final List<String> _geminiApiKeys = <String>[];
  int _currentIndex = 0;
  final Set<int> _exhaustedIndices = <int>{};
  
  Future<void> _ensureKeysLoaded() async {
    if (_geminiApiKeys.isNotEmpty) return;

    dotenv.env.forEach((key, value) {
      if (key.startsWith('GEMINI_API_KEY_') && value.trim().isNotEmpty) {
        _geminiApiKeys.add(value.trim());
      }
    });

    if (_geminiApiKeys.isEmpty) {
      throw Exception('No Gemini API keys found');
    }
  }

  Future<String> getNextKey() async {
    await _ensureKeysLoaded();
    final start = _currentIndex;
    do {
      if (!_exhaustedIndices.contains(_currentIndex)) {
        final key = _geminiApiKeys[_currentIndex];
        _currentIndex = (_currentIndex + 1) % _geminiApiKeys.length;
        return key;
      }
      _currentIndex = (_currentIndex + 1) % _geminiApiKeys.length;
    } while (_currentIndex != start);

    throw Exception('All Gemini API keys exhausted');
  }

  void markExhausted(String failedKey) {
    final index = _geminiApiKeys.indexOf(failedKey);
    if (index != -1) {
      _exhaustedIndices.add(index);
    }
  }
}

class ScanAndUploadPdf extends StatefulWidget {
  const ScanAndUploadPdf({super.key});

  @override
  State<ScanAndUploadPdf> createState() => _ScanAndUploadPdfState();
}

class _ScanAndUploadPdfState extends State<ScanAndUploadPdf> {
  PermissionStatus? _cameraPermissionStatus;
  PermissionStatus? _storageOrPhotosPermissionStatus;
  bool _isCheckingPermissions = true;
  Permission? _storageOrPhotosPermission;

  bool _isBusy = false;
  String _statusText = 'Please wait...';
  double? _progress;

  static const String _defaultAccountId = 'akshar_depo';

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

   @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountId = context.watch<AccountProvider>().activeAccountId;
    if (_accountId != accountId) {
      setState(() {
        _accountId = accountId;
      });
    }
  }

  PdfPageFormat _pageFormatForImage(img_pkg.Image image) {
    const sourceDpi = 300.0;
    return PdfPageFormat(
      image.width * 72.0 / sourceDpi,
      image.height * 72.0 / sourceDpi,
      marginAll: 0,
    );
  }

  pw.Widget _buildFullBleedImagePage(pw.MemoryImage image) {
    return pw.Container(
      color: PdfColors.white,
      child: pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(image, fit: pw.BoxFit.fill),
      ),
    );
  }

  pw.Widget _buildSearchablePage(pw.MemoryImage image, String ocrText) {
    return pw.Container(
      color: PdfColors.white,
      child: pw.Stack(
        children: [
          if (ocrText.isNotEmpty)
            pw.Positioned.fill(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(1),
                child: pw.Text(
                  ocrText,
                  style: const pw.TextStyle(
                    fontSize: 1,
                    color: PdfColors.white,
                    height: 1,
                  ),
                ),
              ),
            ),
          pw.Positioned.fill(
            child: pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(image, fit: pw.BoxFit.fill),
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _extractTextWithGemini(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);

    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        final apiKey = await GeminiApiKeyManager().getNextKey();
        final response = await http
            .post(
              Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
              ),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {
                        'text':
                            'Extract all readable text from this document image. Preserve line breaks and reading order. Return text only.'
                      },
                      {
                        'inlineData': {
                          'mimeType': 'image/png',
                          'data': base64Image,
                        }
                      }
                    ]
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
            .timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final candidates = data['candidates'] as List<dynamic>?;
          if (candidates != null && candidates.isNotEmpty) {
            final candidate0 = candidates.first as Map<String, dynamic>;
            final content = candidate0['content'] as Map<String, dynamic>?;
            final parts = content?['parts'] as List<dynamic>?;
            final text = parts
                    ?.map((part) => (part as Map<String, dynamic>)['text'] as String? ?? '')
                    .join('\n')
                    .trim() ??
                '';
            if (text.isNotEmpty) {
              return text;
            }
          }
          return '';
        }

        if (response.statusCode == 429 || response.statusCode == 403) {
          GeminiApiKeyManager().markExhausted(apiKey);
          continue;
        }
      } catch (_) {}
    }

    return '';
  }

  void _setBusy({required bool busy, String? text, double? progress}) {
    if (!mounted) return;
    setState(() {
      _isBusy = busy;
      if (text != null) _statusText = text;
      _progress = progress;
    });
  }

  Widget _buildWaitingOverlay() {
    if (!_isBusy) return const SizedBox.shrink();

    return Positioned.fill(
      child: AbsorbPointer(
        absorbing: true,
        child: Container(
          color: Colors.black.withValues(alpha: 0.45),
          child: Center(
            child: Container(
              width: 320,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _statusText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_progress != null) ...[
                    LinearProgressIndicator(value: _progress),
                    const SizedBox(height: 8),
                    Text(
                      '${(_progress! * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ] else ...[
                    const Text(
                      'This may take a few moments.',
                      style: TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndRequestPermissions());
    _checkAndRequestPermissions(request: true);
  }

  Future<Permission> _getStoragePermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        return Permission.photos;
      }
    }
    return Permission.storage;
  }

  Future<void> _checkAndRequestPermissions({bool request = false}) async {
    setState(() {
      _isCheckingPermissions = true;
    });

    _storageOrPhotosPermission = await _getStoragePermission();
    final permissionsToRequest = [Permission.camera, _storageOrPhotosPermission!];

    Map<Permission, PermissionStatus> statuses;
    if (request) {
      statuses = await permissionsToRequest.request();
    } else {
      statuses = {for (var perm in permissionsToRequest) perm: await perm.status};
    }

    final allGranted = statuses.values.every((status) => status.isGranted);

    if (allGranted) {
      _startScan();
    } else {
      if (mounted) {
        setState(() {
          _cameraPermissionStatus = statuses[Permission.camera];
          _storageOrPhotosPermissionStatus = statuses[_storageOrPhotosPermission];
          _isCheckingPermissions = false;
        });
      }
    }
  }

  Future<void> _startScan() async {
    // _setBusy(busy: true, text: 'Opening scanner...', progress: null);

    List<String> imagePaths = [];
    try {
      imagePaths = await CunningDocumentScanner.getPictures() ?? [];
      if (imagePaths.isEmpty) {
        _setBusy(busy: false, progress: null);
        if (mounted) Navigator.pop(context);
        return;
      }
    } catch (e) {
      _setBusy(busy: false, progress: null);
      if (mounted) {
        CustomSnackBar.show(context, message: e.toString(), type: SnackBarType.error);
        Navigator.pop(context);
      }
      return;
    }

    try {
      final pdf = pw.Document();
      final total = imagePaths.length;

      for (int i = 0; i < total; i++) {
        final imagePath = imagePaths[i];
        final currentPage = i + 1;

        _setBusy(
          busy: true,
          text: 'Processing page $currentPage of $total',
          progress: currentPage / (total + 1),
        );

        try {
          final raw = await File(imagePath).readAsBytes();
          final decoded = img_pkg.decodeImage(raw);
          if (decoded == null) continue;

          final gray = img_pkg.grayscale(decoded);
          final resized = img_pkg.copyResize(
            gray,
            width: 1600,
            interpolation: img_pkg.Interpolation.cubic,
          );

          final pngBytes = Uint8List.fromList(img_pkg.encodePng(resized));
          final image = pw.MemoryImage(pngBytes);

          _setBusy(
            busy: true,
            text: 'Reading text from page $currentPage of $total',
            progress: currentPage / (total + 1),
          );

          final ocrText = await _extractTextWithGemini(pngBytes);

          pdf.addPage(
            pw.Page(
              pageFormat: _pageFormatForImage(resized),
              build: (pw.Context context) => _buildSearchablePage(image, ocrText),
            ),
          );
        } catch (_) {
          final originalBytes = await File(imagePath).readAsBytes();
          final image = pw.MemoryImage(originalBytes);
          final fallbackImage = img_pkg.decodeImage(originalBytes);
          final pageFormat =
              fallbackImage == null ? PdfPageFormat.a4 : _pageFormatForImage(fallbackImage);

          pdf.addPage(
            pw.Page(
              pageFormat: pageFormat,
              build: (pw.Context context) => _buildFullBleedImagePage(image),
            ),
          );
        }
      }

      _setBusy(busy: true, text: 'Creating PDF...', progress: 0.9);

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User is not logged in.');
      }
      final fileName = 'scanned_$timestamp.pdf';

      final tempDir = await getTemporaryDirectory();
      final pdfFile = File('${tempDir.path}/$fileName');
      await pdfFile.writeAsBytes(await pdf.save(), flush: true);

      _setBusy(busy: true, text: 'Uploading PDF...', progress: 0.0);

      final ref = FirebaseStorage.instance.ref('accounts/$_accountId/scanned_pdfs/$userId/$fileName');
      final uploadTask = ref.putFile(
        pdfFile,
        SettableMetadata(contentType: 'application/pdf'),
      );

      uploadTask.snapshotEvents.listen((snapshot) {
        if (!mounted || snapshot.totalBytes == 0) return;
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        _setBusy(
          busy: true,
          text: 'Uploading PDF...',
          progress: progress,
        );
      });

      await uploadTask;

      await _accountCollection('scanned_pdfs').add({
        'userId': userId,
        'fileName': fileName,
        'fileSize': await pdfFile.length(),
        'filePrefix': 'scanned_$timestamp',
        'pageCount': imagePaths.length,
        'uploadDate': DateTime.now().toString().split(' ')[0],
        'timestamp': FieldValue.serverTimestamp(),
        'storageFolder': 'accounts/$_accountId/scanned_pdfs/$userId',
      });

      _setBusy(busy: false, progress: null);

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'PDF uploaded successfully!',
          type: SnackBarType.success,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _setBusy(busy: false, progress: null);
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Upload failed: $e',
          type: SnackBarType.error,
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingPermissions) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isPermanentlyDenied =
        _cameraPermissionStatus?.isPermanentlyDenied == true ||
        _storageOrPhotosPermissionStatus?.isPermanentlyDenied == true;
    final isDenied = !_cameraPermissionStatus!.isGranted ||
        !_storageOrPhotosPermissionStatus!.isGranted;

    Widget content;


    return Stack(
      children: [
       
        _buildWaitingOverlay(),
      ],
    );
  }
}