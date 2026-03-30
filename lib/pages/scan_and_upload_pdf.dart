import 'package:flutter/material.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:image/image.dart' as img_pkg;
import 'package:device_info_plus/device_info_plus.dart';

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

          // Resize to A4 @ 300 DPI for better OCR: A4 ~ 2480 x 3508 px
          final resized = img_pkg.copyResize(gray, width: 2480);

          final pngBytes = img_pkg.encodePng(resized);
          final image = pw.MemoryImage(pngBytes);

          pdf.addPage(pw.Page(
              pageFormat: PdfPageFormat.a4,
              build: (pw.Context context) => pw.Center(
                  child: pw.Image(image, fit: pw.BoxFit.contain))));
        } catch (e) {
          // Fallback: embed original if processing fails
          final image = pw.MemoryImage(File(imagePath).readAsBytesSync());
          pdf.addPage(pw.Page(
              pageFormat: PdfPageFormat.a4,
              build: (pw.Context context) => pw.Image(image)));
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
  