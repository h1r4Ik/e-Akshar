import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';

class ScanAndUploadPdf extends StatefulWidget {
  const ScanAndUploadPdf({super.key});

  @override
  State<ScanAndUploadPdf> createState() => _ScanAndUploadPdfState();
}

class _ScanAndUploadPdfState extends State<ScanAndUploadPdf> {
  dynamic _scannedDocuments;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  Future<void> _startScan() async {
    dynamic result;
    try {
      result = await FlutterDocScanner().getScannedDocumentAsImages(page: 10);
      if (result == null) return;
    } on PlatformException catch (e) {
      if (mounted) CustomSnackBar.show(context, message: '${e.message}', type: SnackBarType.error);
      return;
    }

    if (mounted) {
      setState(() => _scannedDocuments = result);
      await _uploadImmediately(result);
    }
  }

  Future<Uint8List> _createPdf(dynamic scanResult) async {
    if (scanResult.paths == null) throw Exception('No scan paths');

    final paths = scanResult.paths as List<String>;
    final document = sf.PdfDocument(); 

    for (String path in paths) {
      final imageBytes = await File(path).readAsBytes();
      final page = document.pages.add();  
      final pdfImage = sf.PdfBitmap(imageBytes);
      
     page.graphics.drawImage(
        pdfImage,
        Rect.fromLTWH(40, 40, 515, 755),  
      );
    }

    final pdfBytes = await document.save();
    document.dispose();
    return Uint8List.fromList(pdfBytes);
  }

  /// Auto-upload
  Future<void> _uploadImmediately(dynamic scanResult) async {
    try {
      final pdfBytes = await _createPdf(scanResult);
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'scanned_$timestamp.pdf';
      
      final ref = FirebaseStorage.instance.ref('scanned_pdfs/$fileName');
      await ref.putData(pdfBytes);
      
      await FirebaseFirestore.instance.collection('scanned_pdfs').add({
        'fileName': fileName,
        'pageCount': (scanResult.paths as List).length,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: '${(scanResult.paths as List).length} pages uploaded!',
          type: SnackBarType.success,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(context, message: 'Error: $e', type: SnackBarType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
          JumpingDots(
              color: Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ),
            SizedBox(height: 20),
            Text('Launching scanner...', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
