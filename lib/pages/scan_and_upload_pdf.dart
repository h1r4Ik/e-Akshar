import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:flutter/material.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';

import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:image/image.dart' as img_pkg;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';

import 'package:e_akshar/pages/add_sales.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

class ImageDimensions {
  final int width;
  final int height;
  ImageDimensions(this.width, this.height);
}

ImageDimensions? _getImageDimensions(Uint8List bytes) {
  try {
    final decoded = img_pkg.decodeImage(bytes);
    if (decoded == null) return null;
    return ImageDimensions(decoded.width, decoded.height);
  } catch (_) {
    return null;
  }
}

class ScanAndUploadPdf extends StatefulWidget {
  const ScanAndUploadPdf({super.key});

  @override
  State<ScanAndUploadPdf> createState() => _ScanAndUploadPdfState();
}

class _ScanAndUploadPdfState extends State<ScanAndUploadPdf> {
  bool _isCheckingPermissions = true;
  Permission? _storageOrPhotosPermission;
  bool _hasStartedScan = false;

  bool _isBusy = false;
  String _statusText = 'Please wait...';
  double? _progress;

  pw.Widget _buildFullBleedImagePage(pw.MemoryImage image) {
    return pw.Container(
      color: PdfColors.white,
      child: pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(image, fit: pw.BoxFit.fill),
      ),
    );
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
        CustomSnackBar.show(
          context,
          message: 'Camera and storage permissions are required to scan.',
          type: SnackBarType.error,
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _startScan() async {
    if (_hasStartedScan) return;
    _hasStartedScan = true;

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

        final originalBytes = await File(imagePath).readAsBytes();
        final image = pw.MemoryImage(originalBytes);
        
        final dims = await compute(_getImageDimensions, originalBytes);
        final pageFormat = dims == null
            ? PdfPageFormat.a4
            : PdfPageFormat(
                dims.width * 72.0 / 300.0,
                dims.height * 72.0 / 300.0,
                marginAll: 0,
              );

        pdf.addPage(
          pw.Page(
            pageFormat: pageFormat,
            build: (pw.Context context) => _buildFullBleedImagePage(image),
          ),
        );
      }

      _setBusy(busy: true, text: 'Creating PDF...', progress: 0.9);

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'scanned_$timestamp.pdf';

      final tempDir = await getTemporaryDirectory();
      final pdfFile = File('${tempDir.path}/$fileName');
      await pdfFile.writeAsBytes(await pdf.save(), flush: true);

      _setBusy(busy: false, progress: null);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AddVoucher(
              voucherType: 'Sales',
              scannedPdfFile: pdfFile,
            ),
          ),
        );
      }
    } catch (e) {
      _setBusy(busy: false, progress: null);
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Processing failed: $e',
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
        body: Center(child: JumpingDotsLoader()),
      );
    }




    return Stack(
      children: [
       
        _buildWaitingOverlay(),
      ],
    );
  }
}