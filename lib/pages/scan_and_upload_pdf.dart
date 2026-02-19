import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:e_akshar/widget/snakebar.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:e_akshar/widget/widget_support.dart';

class ScanAndUploadPdf extends StatefulWidget {
  const ScanAndUploadPdf({super.key});

  @override
  State<ScanAndUploadPdf> createState() => _ScanAndUploadPdfState();
}

class _ScanAndUploadPdfState extends State<ScanAndUploadPdf> {
  List<File> _scannedDocuments = []; // List of scanned image files
  bool _isUploading = false;
  int _uploadProgress = 0;
  final ImagePicker _imagePicker = ImagePicker();

  /// Scan documents using camera
  Future<void> _scanDocument() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _scannedDocuments.add(File(photo.path));
        });
        CustomSnackBar.show(
          context,
          message: '📸 Document scanned successfully',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      debugPrint('❌ Scan error: $e');
      CustomSnackBar.show(
        context,
        message: 'Scanning failed: $e',
        type: SnackBarType.error,
      );
    }
  }

  /// Convert scanned images to PDF
  Future<Uint8List> _convertImagesToPdf() async {
    try {
      debugPrint('🔄 Converting ${_scannedDocuments.length} images to PDF...');
      
      final PdfDocument document = PdfDocument();
      
      for (int i = 0; i < _scannedDocuments.length; i++) {
        final file = _scannedDocuments[i];
        final imageBytes = await file.readAsBytes();
        
        // Decode image to get dimensions
        final image = img.decodeImage(imageBytes);
        if (image == null) {
          throw Exception('Failed to decode image ${i + 1}');
        }
        
        // Create page matching image aspect ratio
        final double imageWidth = image.width.toDouble();
        final double imageHeight = image.height.toDouble();
        
        // Standard sizes - adjust to fit A4
        final double pageWidth = 595; // A4 width in points
        final double pageHeight = (imageHeight / imageWidth) * pageWidth;
        
        final page = document.pages.add();
        
        // Add image to page
        final PdfBitmap pdfImage = PdfBitmap(imageBytes);
        page.graphics.drawImage(
          pdfImage,
          Rect.fromLTWH(0, 0, pageWidth, pageHeight),
        );
        
        debugPrint('✅ Added page ${i + 1}/${_scannedDocuments.length} to PDF');
      }
      
      // Convert document to bytes
      final List<int> pdfBytes = await document.save();
      document.dispose();
      
      debugPrint('✅ PDF conversion complete: ${pdfBytes.length} bytes');
      return Uint8List.fromList(pdfBytes);
    } catch (e) {
      debugPrint('❌ PDF conversion error: $e');
      throw Exception('Failed to convert images to PDF: $e');
    }
  }

  /// Upload all scanned documents to Firebase
  Future<void> _uploadToFirebase() async {
    if (_scannedDocuments.isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'No documents to upload',
        type: SnackBarType.warning,
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      // TODO: Replace with actual authenticated user ID
      final userId = 'JxUwZWP2H6RsA64wQvxQPEpvW423';

      debugPrint('🔵 Starting upload process with userId: $userId');

      // Step 1: Convert images to PDF
      setState(() => _uploadProgress = 10);
      debugPrint('📄 Converting images to PDF...');
      final pdfBytes = await _convertImagesToPdf();
      setState(() => _uploadProgress = 40);

      // Step 2: Upload PDF to Firebase Storage
      final fileName = 'scanned_${timestamp}.pdf';
      debugPrint('📤 Uploading PDF: $fileName');

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('scanned_pdfs')
          .child(userId)
          .child(fileName);

      debugPrint('📁 Path: scanned_pdfs/$userId/$fileName');

      final uploadTask = await storageRef.putData(pdfBytes);
      
      debugPrint('✅ PDF uploaded: ${uploadTask.ref.fullPath}');
      setState(() => _uploadProgress = 70);

      // Step 3: Save metadata to Firestore
      try {
        await FirebaseFirestore.instance
            .collection('scanned_pdfs')
            .add({
          'userId': userId,
          'fileName': fileName,
          'timestamp': DateTime.now(),
          'uploadDate': DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
          'pageCount': _scannedDocuments.length,
          'fileSizeBytes': pdfBytes.length,
          'storageFolder': 'scanned_pdfs/$userId',
          'filePrefix': 'scanned_${timestamp}',
        });
        
        debugPrint('✅ Firestore metadata saved');
        setState(() => _uploadProgress = 100);
      } catch (firestoreError) {
        debugPrint('❌ Firestore error: $firestoreError');
        throw Exception('Failed to save metadata: $firestoreError');
      }

      setState(() {
        _isUploading = false;
        _scannedDocuments.clear();
        _uploadProgress = 0;
      });

      CustomSnackBar.show(
        context,
        message: '✨ PDF uploaded successfully!',
        type: SnackBarType.success,
      );

      // Navigate back
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      debugPrint('❌ UPLOAD ERROR: $e');
      setState(() => _isUploading = false);
      CustomSnackBar.show(
        context,
        message: 'Upload failed: $e',
        type: SnackBarType.error,
      );
    }
  }

  /// Remove a scanned document
  void _removeDocument(int index) {
    setState(() {
      _scannedDocuments.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Upload PDFs'),
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
        foregroundColor: const Color.fromARGB(255, 68, 68, 68),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                     Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 0.0,
                  vertical: 20.0,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8DC6FB), Colors.white],
                    begin: Alignment.bottomRight,
                    end: Alignment.topLeft,
                  ),
                  border:
                      Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
                  borderRadius: BorderRadius.circular(30.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(51),
                      spreadRadius: 3.0,
                      blurRadius: 8.0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // First Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // 3. The icon and text, now without their own Material background
                        Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 0.0,
                                vertical: 0.0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10.0,
                                vertical: 6.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFF1A2D90),
                                  width: 1.0,
                                ),
                                borderRadius: BorderRadius.circular(25.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withAlpha(51),
                                    spreadRadius: 3.0,
                                    blurRadius: 8.0,
                                  ),
                                ],
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    FontAwesomeIcons.lightbulb,
                                    color: Color(0xFF1A2D90),
                                    size: 20.0,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12.0),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Scan invoices and bills using your mobile camera. All documents will be stored in Firebase for easy access on desktop",
                                style: AppWidget.subTextFieldStyle(),
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          
           const SizedBox(height: 20),

              // Scanned documents preview
              if (_scannedDocuments.isNotEmpty) ...[
                Text(
                  'Scanned Pages (${_scannedDocuments.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.7,
                  ),
                  itemCount: _scannedDocuments.length,
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        // Thumbnail
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.grey[300]!,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            image: DecorationImage(
                              image: FileImage(_scannedDocuments[index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        // Delete button
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removeDocument(index),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 25, 65, 165),
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                        // Page number
                        Positioned(
                          bottom: 4,
                          left: 4,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Text(
                              'Page ${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
              ],

              // Upload progress
              if (_isUploading) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Uploading to Firebase...',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '$_uploadProgress%',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _uploadProgress / 100,
                            minHeight: 8,
                            color: Colors.black12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isUploading ? null : _scanDocument,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Scan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                        foregroundColor: const Color.fromARGB(255, 35, 35, 35),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isUploading || _scannedDocuments.isEmpty
                          ? null
                          : _uploadToFirebase,
                      icon: _isUploading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Color.fromARGB(255, 49, 49, 49)),
                              ),
                            )
                          : const Icon(Icons.cloud_upload),
                      label: Text(
                        _isUploading ? 'Uploading...' : 'Upload',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                        foregroundColor: const Color.fromARGB(255, 46, 46, 46),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
 