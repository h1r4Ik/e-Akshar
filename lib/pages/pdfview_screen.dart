// lib/pages/pdfview_screen.dart - Complete PDF Viewer with Edit/Download/Share
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
// import 'package:whatsapp_share/whatsapp_share.dart';
import 'package:e_akshar/widget/snakebar.dart';

class PdfViewScreen extends StatefulWidget {
  final String? pdfUrl;
  final String title;
  final String? docId;
  final Map<String, dynamic>? voucherData;
  final VoidCallback? onBack;

  const PdfViewScreen({
    super.key,
    required this.pdfUrl,
    required this.title,
    this.docId,
    this.voucherData,
    this.onBack,
  });

  @override
  State<PdfViewScreen> createState() => _PdfViewScreenState();
}

class _PdfViewScreenState extends State<PdfViewScreen> {
  final GlobalKey<SfPdfViewerState> _pdfViewerKey = GlobalKey();

  void _editVoucher(String docId, Map<String, dynamic> voucherData) async {
    final voucherType = voucherData['voucherType']?.toString() ?? 'Sales';

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVoucher(
          voucherType: voucherType,
          voucherId: docId,
          voucherData: voucherData,
        ),
      ),
    );
    if (mounted) setState(() {}); // Refresh if needed
    debugPrint('✅ Edit navigated: $voucherType / $docId');
  }

  Future<void> _downloadPdf() async {
    try {
      CustomSnackBar.show(
        context,
        message: 'Downloading PDF...',
        type: SnackBarType.warning,
      );

      final response = await http.get(Uri.parse(widget.pdfUrl!));
      if (response.statusCode == 200) {
        final directory =
            await getDownloadsDirectory() ?? await getTemporaryDirectory();
        final fileName = '${widget.title.replaceAll(' ', '_')}.pdf';
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);

        if (!mounted) return;

        CustomSnackBar.show(
          context,
          message: 'PDF saved to Downloads',
          type: SnackBarType.success,
          onTap: () {
            _openFileLocation(file.path);
          },
        );
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Download Failed: $e',
        type: SnackBarType.error,
      );
    }
  }

// Method to open file location in file explorer
  Future<void> _openFileLocation(String filePath) async {
    // debugPrint('📂 Opening file location...');
    // debugPrint('📄 File path: $filePath');
    // debugPrint('📁 Directory: ${File(filePath).parent.path}');
    // debugPrint('🖥️ Platform: ${Platform.operatingSystem}');

    try {
      final directory = File(filePath).parent.path;

      ProcessResult result;

      if (Platform.isWindows) {
        debugPrint('🪟 Using Windows command...');
        result = await Process.run('cmd', ['/c', 'start', '', directory]);
        debugPrint('Exit code: ${result.exitCode}');
        debugPrint('Output: ${result.stdout}');
        debugPrint('Error: ${result.stderr}');
      } else if (Platform.isMacOS) {
        result = await Process.run('open', [directory]);
      } else if (Platform.isLinux) {
        result = await Process.run('xdg-open', [directory]);
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error: $e');
      debugPrint('Stack: $stackTrace');
    }
  }

  Future<void> _sharePdf() async {
    try {
      CustomSnackBar.show(
        context,
        message: 'Preparing to share...',
        type: SnackBarType.info,
      );

      final response = await http.get(Uri.parse(widget.pdfUrl!));
      if (response.statusCode == 200) {
        final directory = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;

        final file =
            File('${directory.path}/shared_${widget.title}_$timestamp.pdf');
        await file.writeAsBytes(response.bodyBytes);

        if (!mounted) return;

        // Show share options dialog
        _shareViaOtherApps(file.path);
      } else {
        if (!mounted) return;
        CustomSnackBar.show(
          context,
          message:
              'Failed to prepare file: Server returned ${response.statusCode}',
          type: SnackBarType.error,
        );
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Share failed: $e',
        type: SnackBarType.error,
      );
    }
  }

// Future<void> _shareViaWhatsApp(String filePath) async {
//     try {
//       final xFile = XFile(filePath);
//       shareWhatsapp.shareFile(xFile);

//       if (!mounted) return;
//       CustomSnackBar.show(
//         context,
//         message: 'Opening WhatsApp...',
//         type: SnackBarType.success,
//       );
//     } catch (e) {
//       if (!mounted) return;
//       CustomSnackBar.show(
//         context,
//         message: 'Failed to share: $e',
//         type: SnackBarType.error,
//       );
//     }
//   }

  Future<void> _shareViaOtherApps(String filePath) async {
    try {
      // Explicitly set MIME type for PDF
      await Share.shareXFiles(
        [XFile(filePath, mimeType: 'application/pdf')],
        text: '${widget.title}\nShared from Akshar Depo',
        subject: widget.title,
        sharePositionOrigin: _getSharePositionOrigin(),
      );
    } catch (e) {
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Share failed: $e',
        type: SnackBarType.error,
      );
    }
  }

// Helper method for better share sheet positioning on iPad
  Rect? _getSharePositionOrigin() {
    try {
      final RenderBox? box = context.findRenderObject() as RenderBox?;
      if (box != null) {
        return box.localToGlobal(Offset.zero) & box.size;
      }
    } catch (e) {
      // Ignore positioning errors
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: widget.onBack,
              )
            : null,
        actions: [
          // Edit Button (only if voucher data available)
          IconButton(
            icon: const Icon(Icons.edit,
                color: Color.fromARGB(255, 0, 0, 0), size: 20),
            tooltip: 'Edit Voucher',
            onPressed: widget.docId != null && widget.voucherData != null
                ? () => _editVoucher(widget.docId!, widget.voucherData!)
                : null, // ✅ Disabled when no data
          ),

          // Download Button
          IconButton(
            icon: const Icon(Icons.download, color: Colors.grey, size: 20),
            tooltip: 'Download PDF',
            onPressed: _downloadPdf,
          ),

          // Share Button
          IconButton(
            icon: const Icon(Icons.share, color: Colors.grey, size: 20),
            tooltip: 'Share PDF',
            onPressed: _sharePdf,
          ),

          // // Refresh Button (CORRECTED - no refresh method exists)
          //   IconButton(
          //     icon: const Icon(Icons.refresh, color: Colors.grey, size: 20),
          //     tooltip: 'Reload PDF',
          //     onPressed: () {
          //       // Force rebuild by changing key
          //         setState(() {
          //         = GlobalKey<SfPdfViewerState>();
          //       });
          //       ScaffoldMessenger.of(context).showSnackBar(
          //         const SnackBar(content: Text('PDF reloaded')),
          //       );
          //     },
          //   ),
        ],
      ),
      body: SfPdfViewer.network(
        widget.pdfUrl!,
        key: _pdfViewerKey,
        canShowScrollHead: false,
        canShowScrollStatus: false,
        onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
          CustomSnackBar.show(
            context,
            message: 'PDF load failed',
            type: SnackBarType.error,
          );
          return;
        },
        onDocumentLoaded: (PdfDocumentLoadedDetails details) {
          debugPrint('PDF loaded: ${details.document.pages.count} pages');
        },
      ),
    );
  }
}
