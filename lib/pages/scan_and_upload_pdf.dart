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

class GeminiApiKeyManager {
  static final GeminiApiKeyManager _instance = GeminiApiKeyManager._internal();
  factory GeminiApiKeyManager() => _instance;
  GeminiApiKeyManager._internal();

  final List<String> _geminiApiKeys = <String>[];

  int _currentIndex = 0;
  final Set<int> _exhaustedIndices = <int>{};

  Future<void> _ensureKeysLoaded() async {
    if (_geminiApiKeys.isNotEmpty) return;

    final envString = await rootBundle.loadString('assets/.env');
    for (final line in envString.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final parts = trimmed.split('=');
      if (parts.length != 2) continue;
      final key = parts[0].trim();
      if (key.startsWith('GEMINI_API_KEY_')) {
        _geminiApiKeys.add(parts[1].trim());
      }
    }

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
      child: pw.FullPage(ignoreMargins: true, child: pw.Image(image, fit: pw.BoxFit.fill)),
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
              Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey'),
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
      } catch (_) {
        // Try the next key.
      }
    }

    return '';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _checkAndRequestPermissions());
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
    final permissionsToRequest = [
      Permission.camera,
      _storageOrPhotosPermission!
    ];

    Map<Permission, PermissionStatus> statuses;
    if (request) {
      statuses = await permissionsToRequest.request();
    } else {
      statuses = {
        for (var perm in permissionsToRequest) perm: await perm.status
      };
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
    // Show a loading dialog during the scan and upload process
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      },
    );

    List<String> imagePaths = [];
    try {
      imagePaths = await CunningDocumentScanner.getPictures() ?? [];
      if (imagePaths.isEmpty) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        if (mounted) Navigator.pop(context); // Go back if user cancelled
        return;
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      if (mounted) {
        CustomSnackBar.show(context,
            message: e.toString(), type: SnackBarType.error);
        Navigator.pop(context);
      }
      return;
    }

    try {
      final pdf = pw.Document();
      for (var imagePath in imagePaths) {
        try {
          final raw = File(imagePath).readAsBytesSync();
          final decoded = img_pkg.decodeImage(raw);
          if (decoded == null) continue;

          // Convert to grayscale to match MS365 scanning output
          final gray = img_pkg.grayscale(decoded);

          // Resize to a high OCR-friendly width while preserving the document's aspect ratio.
          final resized = img_pkg.copyResize(
            gray,
            width: 2480,
            interpolation: img_pkg.Interpolation.cubic,
          );

          final pngBytes = img_pkg.encodePng(resized);
          final image = pw.MemoryImage(pngBytes);
          final ocrText = await _extractTextWithGemini(pngBytes);

          pdf.addPage(
            pw.Page(
              pageFormat: _pageFormatForImage(resized),
              build: (pw.Context context) => _buildSearchablePage(image, ocrText),
            ),
          );
        } catch (e) {
          // Fallback: embed original if processing fails
          final originalBytes = File(imagePath).readAsBytesSync();
          final image = pw.MemoryImage(originalBytes);
          final fallbackImage = img_pkg.decodeImage(originalBytes);
          final pageFormat = fallbackImage == null
              ? PdfPageFormat.a4
              : _pageFormatForImage(fallbackImage);

          pdf.addPage(
            pw.Page(
              pageFormat: pageFormat,
              build: (pw.Context context) => _buildFullBleedImagePage(image),
            ),
          );
        }
      }

      final pdfBytes = await pdf.save();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final userId = 'JxUwZWP2H6RsA64wQvxQPEpvW423'; 
      final fileName = 'scanned_$timestamp.pdf';

      final ref =
          FirebaseStorage.instance.ref('scanned_pdfs/$userId/$fileName');
      await ref.putData(pdfBytes);

      await FirebaseFirestore.instance.collection('scanned_pdfs').add({
        'userId': userId,
        'fileName': fileName,
        'fileSize': pdfBytes.length,
          'filePrefix': 'scanned_$timestamp',       // Add this  
  'pageCount': imagePaths.length,           // Add this (pages = images)
  'uploadDate': DateTime.now().toString().split(' ')[0],  // YYYY-MM-DD
        'timestamp': FieldValue.serverTimestamp(),
        'storageFolder': 'scanned_pdfs/$userId',  // Add this


      });

      if (mounted) Navigator.pop(context); // Close loading dialog
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'PDF uploaded successfully!',
          type: SnackBarType.success,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      if (mounted) {
        CustomSnackBar.show(context,
            message: 'Upload failed: $e', type: SnackBarType.error);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingPermissions) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final isPermanentlyDenied =
        _cameraPermissionStatus?.isPermanentlyDenied == true ||
            _storageOrPhotosPermissionStatus?.isPermanentlyDenied == true;
    final isDenied = !_cameraPermissionStatus!.isGranted ||
        !_storageOrPhotosPermissionStatus!.isGranted;

    if (isPermanentlyDenied) {
      return Scaffold(
        appBar: AppBar(title: const Text('Permission Required')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'To scan documents, please grant camera and storage access in your phone settings.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: openAppSettings,
                  child: const Text('Open Settings'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                )
              ],
            ),
          ),
        ),
      );
    }

    if (isDenied) {
      return Scaffold(
        appBar: AppBar(title: const Text('Permission Required')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Camera and file access are required to scan and save documents.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => _checkAndRequestPermissions(request: true),
                  child: const Text('Grant Permissions'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                )
              ],
            ),
          ),
        ),
      );
    }

    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
          child:
              Text('Something went wrong.', style: TextStyle(color: Colors.white))),
    );
  }
}
  