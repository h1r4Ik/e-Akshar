// lib/pages/pdfview_screen.dart - Complete PDF Viewer with Edit/Download/Share
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/services/pdf_download_service.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
// import 'package:whatsapp_share/whatsapp_share.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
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
late String _currentPdfUrl;
   Map<String, dynamic> get _voucherData => widget.voucherData ?? {};
 @override
  void initState() {
    super.initState();
    _currentPdfUrl = widget.pdfUrl ?? '';
  }
   
  void _editVoucher(String docId, Map<String, dynamic> voucherData) async {
    final voucherType = voucherData['voucherType']?.toString() ?? '';
    debugPrint(voucherType);
    final width = MediaQuery.of(context).size.width;
    final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    final isDesktopLayout = width > 1024; // match ResponsiveScaffold breakpoint

    if (isMobile) {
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
      return;
    }

    if (isDesktopLayout) {
      try {
        Provider.of<NavProvider>(context, listen: false).setIndexWithParams(6, {
          'voucherId': docId,
          'voucherData': voucherData,
        });
        return;
      } catch (e) {
        debugPrint('NavProvider not available here: $e');
        // fall through to fallback below
      }
    }

    // Fallback: open AddVoucher in a new route so Edit still works when NavProvider
    // isn't in scope (small window, mobile-like layouts, or provider scoping differences)
    final dataToUse = widget.voucherData ?? voucherData;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVoucher(
          voucherType: voucherType,
          voucherId: docId,
          voucherData: dataToUse,
        ),
      ),
    );

    if (!mounted) return;
    setState(() {}); // Refresh if needed
    debugPrint('Edit navigated: $voucherType / $docId');
  }

  Future<void> _openFileLocation(String filePath) async {


    try {
      final directory = File(filePath).parent.path;

      ProcessResult result;

      if (Platform.isWindows) {
        debugPrint('Using Windows command...');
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
      debugPrint('Error: $e');
      debugPrint('Stack: $stackTrace');
    }
  }
    Future<void> _sharePdf() async {
    if (widget.pdfUrl == null) return;
    
    CustomSnackBar.show(
      context,
      message: 'Sharing PDF...',
      type: SnackBarType.warning,
    );

    try {
      final localPath = await _downloadPdf(widget.pdfUrl!);
      if (localPath != null) {
        await Share.shareXFiles(
          [XFile(localPath, mimeType: 'application/pdf')],
        );
      } else {
        CustomSnackBar.show(
          context,
          message: 'Failed to prepare PDF for sharing',
          type: SnackBarType.error,
        );
      }
    } catch (e) {
      debugPrint('Share failed: $e');
      CustomSnackBar.show(
        context,
        message: 'Share failed: $e',
        type: SnackBarType.error,
      );
    }
  }

Future<void> _downloadPdfToDownloads() async {
  if (widget.pdfUrl == null) return;
  
  CustomSnackBar.show(
    context,
    message: 'Downloading to Downloads folder...',
    type: SnackBarType.warning,
  );

  try {
    final downloadsPath = await _getDownloadsDirectory();
    if (downloadsPath == null) {
      throw Exception('Downloads folder not accessible');
    }

    final voucherNo= _voucherData['billNo']?.toString() ??
        _voucherData['reciptNo']?.toString() ?? DateTime.now().millisecondsSinceEpoch;

    final fileName = 'Voucher_${_voucherData['clientName']}_$voucherNo.pdf';
    final filePath = p.join(downloadsPath, fileName);
    final file = File(filePath);
    
    final response = await http.get(Uri.parse(widget.pdfUrl!));
    
    if (response.statusCode == 200) {
      await file.writeAsBytes(response.bodyBytes);
      
      // Open folder on desktop
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        _openFileLocation(filePath);
      }
      
      CustomSnackBar.show(
        context,
        message: ' Saved to Downloads:\n$fileName',
        type: SnackBarType.success,
      );
    } else {
      throw Exception('HTTP ${response.statusCode}');
    }
  } catch (e) {
    CustomSnackBar.show(
      context,
      message: 'Download failed: $e',
      type: SnackBarType.error,
    );
  }
}

//  NEW: Get proper Downloads folder
Future<String?> _getDownloadsDirectory() async {
  try {
    if (Platform.isAndroid) {
      // Android Downloads folder
      final directory = await getExternalStorageDirectory();
      return p.join(directory!.path.split('/Android')[0], 'Download');
    } else if (Platform.isIOS) {
      // iOS Downloads (Documents)
      return (await getApplicationDocumentsDirectory()).path;
    } else if (Platform.isWindows) {
      // Windows Downloads
      return '${Platform.environment['USERPROFILE']!}\\Downloads';
    } else if (Platform.isMacOS) {
      // macOS Downloads
      return p.join(
        Platform.environment['HOME']!, 
        'Downloads'
      );
    } else if (Platform.isLinux) {
      // Linux Downloads
      return p.join(
        Platform.environment['HOME']!, 
        'Downloads'
      );
    }
  } catch (e) {
    debugPrint('Downloads path error: $e');
  }
  return null;
}
Future<String?> _downloadPdf(String url) async {
  try {
    final directory = await getTemporaryDirectory();
    final voucherNo= _voucherData['billNo']?.toString() ??
        _voucherData['reciptNo']?.toString() ?? DateTime.now().millisecondsSinceEpoch;
    final fileName = 'Voucher_${_voucherData['clientName']}_$voucherNo.pdf';
    final cleanFileName = fileName.endsWith('.pdf') 
        ? fileName 
        : 'Voucher_${_voucherData['clientName']}_$voucherNo.pdf';

        debugPrint(cleanFileName);
    
    final file = File(p.join(directory.path, cleanFileName));
    final response = await http.get(Uri.parse(url));
    
    if (response.statusCode == 200) {
      await file.writeAsBytes(response.bodyBytes);
      debugPrint('PDF downloaded: ${file.absolute.path}');
      return file.absolute.path; //  Absolute path for desktop
    }
  } catch (e) {
    debugPrint(' Download failed: $e');
  }
  return null;
}
  Future<void> _printPdf() async {
    try {
      if (widget.pdfUrl == null) {
        CustomSnackBar.show(
          context,
          message: 'No PDF available to debugPrint',
          type: SnackBarType.error,
        );
        return;
      }

      CustomSnackBar.show(
        context,
        message: 'Loading PDF for printing...',
        type: SnackBarType.warning,
      );

      final fileName = '${widget.title.replaceAll(' ', '_')}.pdf';
      final pdfBytes = await PdfDownloadService.downloadAndSavePdf(
        pdfUrl: widget.pdfUrl!,
        fileName: fileName,
        saveToDownloads: false,
      );

      if (!mounted) return;

      if (pdfBytes != null) {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async {
            final file = File(pdfBytes);
            return file.readAsBytes();
          },
          name: widget.title,
        );

        if (!mounted) return;
        
      } else {
        if (!mounted) return;
        CustomSnackBar.show(
          context,
          message: 'Failed to load PDF for printing',
          type: SnackBarType.error,
        );
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Print failed: $e',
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
          Builder(builder: (context) {
            final isNarrow = MediaQuery.of(context).size.width < 600;
            if (isNarrow) {
              return PopupMenuButton<String>(
                borderRadius: BorderRadius.circular(30),
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                tooltip: 'Options',
                onSelected: (value) async {
                  switch (value) {
                    case 'edit':
                      if (widget.docId != null && widget.voucherData != null) {
                        _editVoucher(widget.docId!, widget.voucherData!);
                      } else {
                        CustomSnackBar.show(
                          context,
                          message: 'Edit not available: missing voucher data',
                          type: SnackBarType.warning,
                        );
                      }
                      break;
                    case 'download':
                      await _downloadPdfToDownloads();
                      break;
                    case 'share':
                      await _sharePdf();
                      break;
                    case 'print':
                      await _printPdf();
                      break;
                    case 'reload':
                      setState(() {
                        _currentPdfUrl = '${widget.pdfUrl}?t=${DateTime.now().millisecondsSinceEpoch}';
                      });
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: const Icon(Icons.edit,color: Colors.grey, size: 20),
                      title: const Text('Edit'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'download',
                    child: ListTile(
                      leading: const Icon(Icons.download,color: Colors.grey, size: 20),
                      title: const Text('Download'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: ListTile(
                      leading: const Icon(Icons.share,color: Colors.grey, size: 20),
                      title: const Text('Share'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'print',
                    child: ListTile(
                      leading: const Icon(Icons.print,color: Colors.grey, size: 20),
                      title: const Text('Print'),
                    ),
                  ),
                  const PopupMenuDivider(color: Colors.grey,height: 0.5),
                  PopupMenuItem(
                    value: 'reload',
                    child: ListTile(
                      leading: const Icon(Icons.refresh,color: Colors.grey, size: 20),
                      title: const Text('Reload'),
                    ),
                  ),
                ],
              );
            }

            // Wide screens: keep individual buttons
            return Row(children: [
              IconButton(
                icon: const Icon(Icons.edit,
                    color: Color.fromARGB(255, 0, 0, 0), size: 20),
                tooltip: 'Edit Voucher',
                onPressed: widget.docId != null && widget.voucherData != null
                    ? () => _editVoucher(widget.docId!, widget.voucherData!)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.download, color: Colors.grey, size: 20),
                tooltip: 'Download PDF',
                onPressed: _downloadPdfToDownloads,
              ),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.grey, size: 20),
                tooltip: 'Share PDF',
                onPressed: _sharePdf,
              ),
              IconButton(
                icon: const Icon(Icons.print, color: Colors.grey, size: 20),
                tooltip: 'Print PDF',
                onPressed: _printPdf,
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.grey, size: 20),
                tooltip: 'Reload PDF',
                onPressed: () {
                  setState(() {
                    _currentPdfUrl = '${widget.pdfUrl}?t=${DateTime.now().millisecondsSinceEpoch}';
                  });
                },
              ),
            ]);
          }),
        ],
      ),
      body:
      SfPdfViewer.network(
        
        _currentPdfUrl,
        key: _pdfViewerKey,
        canShowScrollHead: false,
        canShowScrollStatus: false,
        
        onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
          CustomSnackBar.show(
            context,
            message: 'PDF load failed, Check your Internet Connection!',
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
