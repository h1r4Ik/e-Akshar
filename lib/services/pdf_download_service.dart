// lib/services/pdf_download_service.dart
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class PdfDownloadService {
  /// Request storage permissions
  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      // For Android 6+ (API 23+)
      final status = await Permission.storage.request();

      debugPrint('📱 Storage permission status: $status');

      if (status.isDenied) {
        debugPrint('❌ Storage permission denied');
        return false;
      } else if (status.isPermanentlyDenied) {
        debugPrint('⚠️ Storage permission permanently denied');
        openAppSettings();
        return false;
      }
      return true;
    } else if (Platform.isIOS) {
      // iOS doesn't require storage permission for app documents
      return true;
    }
    return true;
  }

  /// Download PDF from URL and save to mobile storage
  static Future<String?> downloadAndSavePdf({
    required String pdfUrl,
    required String fileName,
    bool saveToDownloads = true,
  }) async {
    try {
      debugPrint('📥 Starting PDF download: $pdfUrl');

      // Request permission first
      final hasPermission = await requestStoragePermission();
      if (!hasPermission) {
        debugPrint('❌ No storage permission');
        return null;
      }

      // Download PDF
      final response = await http.get(Uri.parse(pdfUrl)).timeout(
            const Duration(minutes: 5),
            onTimeout: () => throw TimeoutException('Download timeout'),
          );

      if (response.statusCode != 200) {
        throw Exception('Failed to download: ${response.statusCode}');
      }

      // Determine save location
      Directory directory;

      if (Platform.isAndroid) {
        if (saveToDownloads) {
          // Save to Downloads folder on Android
          final downloadsDir = await getDownloadsDirectory();
          if (downloadsDir != null) {
            directory = downloadsDir;
            debugPrint('📂 Saving to Android Downloads: ${directory.path}');
          } else {
            // Fallback to app documents
            directory = await getApplicationDocumentsDirectory();
            debugPrint('📂 Fallback to app documents: ${directory.path}');
          }
        } else {
          directory = await getApplicationDocumentsDirectory();
        }
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
        debugPrint('📂 iOS Documents: ${directory.path}');
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      // Create unique filename if file exists
      String finalFileName = fileName;
      File file = File('${directory.path}/$finalFileName');

      if (file.existsSync()) {
        // Add timestamp to make unique
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final nameWithoutExt = fileName.replaceAll('.pdf', '');
        finalFileName = '${nameWithoutExt}_$timestamp.pdf';
        file = File('${directory.path}/$finalFileName');
        debugPrint('⚠️ File exists, using unique name: $finalFileName');
      }

      // Save PDF
      await file.writeAsBytes(response.bodyBytes);
      debugPrint('✅ PDF saved successfully: ${file.path}');

      return file.path;
    } catch (e) {
      debugPrint('❌ PDF download error: $e');
      return null;
    }
  }

  /// Download PDF to temporary directory (for sharing, etc.)
  static Future<String?> downloadPdfToTemp({
    required String pdfUrl,
    required String fileName,
  }) async {
    try {
      debugPrint('📥 Downloading to temp: $pdfUrl');

      final response = await http.get(Uri.parse(pdfUrl)).timeout(
            const Duration(minutes: 5),
            onTimeout: () => throw TimeoutException('Download timeout'),
          );

      if (response.statusCode != 200) {
        throw Exception('Failed to download: ${response.statusCode}');
      }

      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final nameWithoutExt = fileName.replaceAll('.pdf', '');
      final tempFileName = '${nameWithoutExt}_$timestamp.pdf';

      final file = File('${directory.path}/$tempFileName');
      await file.writeAsBytes(response.bodyBytes);

      debugPrint('✅ Temp PDF saved: ${file.path}');
      return file.path;
    } catch (e) {
      debugPrint('❌ Temp download error: $e');
      return null;
    }
  }

  /// Check if file exists at given path
  static bool fileExists(String filePath) {
    try {
      return File(filePath).existsSync();
    } catch (e) {
      return false;
    }
  }

  /// Delete a saved PDF file
  static Future<bool> deletePdf(String filePath) async {
    try {
      final file = File(filePath);
      if (file.existsSync()) {
        await file.delete();
        debugPrint('🗑️ PDF deleted: $filePath');
        return true;
      }
    } catch (e) {
      debugPrint('❌ Delete error: $e');
    }
    return false;
  }
}

class TimeoutException implements Exception {
  final String message;
  TimeoutException(this.message);

  @override
  String toString() => message;
}
