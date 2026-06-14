// lib/pages/pdfview_screen.dart - Complete PDF Viewer with Edit/Download/Share
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/services/pdf_download_service.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'dart:ui' as ui;
import 'package:share_plus/share_plus.dart';
import 'package:flutter/rendering.dart';
// import 'package:whatsapp_share/whatsapp_share.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:iconsax/iconsax.dart';
import 'package:open_file/open_file.dart';

class PdfViewScreen extends StatefulWidget {
  final String? pdfUrl;
  final String title;
  final String? docId;
  final Map<String, dynamic>? voucherData;
  final Color? backgroundColor;
  final VoidCallback? onBack;

  const PdfViewScreen({
    super.key,
    required this.pdfUrl,
    required this.title,
    this.docId,
    this.voucherData,
    this.backgroundColor,
    this.onBack,
  });

  @override
  State<PdfViewScreen> createState() => _PdfViewScreenState();
}

class _PdfViewScreenState extends State<PdfViewScreen> {
  final GlobalKey<SfPdfViewerState> _pdfViewerKey = GlobalKey();
  final GlobalKey _pdfRepaintKey = GlobalKey();
  late String _currentPdfUrl;
  Map<String, dynamic> get _voucherData => widget.voucherData ?? {};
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
  Future<Map<String, dynamic>?> _resolveVoucherData(
      String docId, Map<String, dynamic> voucherData) async {
    final hasMainKeys = voucherData.containsKey('billNo') ||
        voucherData.containsKey('receiptNo') ||
        voucherData.containsKey('paymentNo') ||
        voucherData.containsKey('purchaseNo') ||
        voucherData.containsKey('crNoteNo') ||
        voucherData.containsKey('dbNoteNo') ||
        voucherData.containsKey('noteNo');

    if (voucherData.isNotEmpty && hasMainKeys) return voucherData;

    try {
      for (final collection in const [
        'receipts',
        'payments',
        'purchases',
        'bills',
        'debit_notes',
        'credit_notes',
      ]) {
        final doc = await _accountCollection(collection)
            .doc(docId)
            .get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            return {
              ...data,
              'voucherType': data['voucherType']?.toString().isNotEmpty == true
                  ? data['voucherType']
                  : collection == 'receipts'
                      ? 'Receipt'
                      : collection == 'payments'
                          ? 'Payment'
                          : collection == 'purchases'
                              ? 'Purchase'
                              : collection == 'debit_notes'
                                  ? 'Debit Note'
                                  : collection == 'credit_notes'
                                      ? 'Credit Note'
                                      : 'Sales',
            };
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to resolve voucher data for edit: $e');
    }

    return voucherData.isNotEmpty ? voucherData : null;
  }

  @override
  void initState() {
    super.initState();
    _currentPdfUrl = widget.pdfUrl ?? '';
  }

  Future<Color> _samplePdfViewerBackground() async {
    try {
      await Future.delayed(const Duration(milliseconds: 180));
      final boundary = _pdfRepaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return Theme.of(context).scaffoldBackgroundColor;
      final ui.Image image = await boundary.toImage(pixelRatio: 0.12);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) return Theme.of(context).scaffoldBackgroundColor;
      final bytes = byteData.buffer.asUint8List();
      int r = 0, g = 0, b = 0, count = 0;
      for (int i = 0; i + 3 < bytes.length; i += 4) {
        r += bytes[i];
        g += bytes[i + 1];
        b += bytes[i + 2];
        count++;
      }
      if (count == 0) return Theme.of(context).scaffoldBackgroundColor;
      return Color.fromARGB(255, (r ~/ count), (g ~/ count), (b ~/ count));
    } catch (e) {
      debugPrint('Color sample failed: $e');
      return Theme.of(context).scaffoldBackgroundColor;
    }
  }

  Future<void> _showAdaptiveSnackBar(String message,
      {SnackBarType type = SnackBarType.info,
      Duration duration = const Duration(seconds: 16)}) async {
    final sampled = await _samplePdfViewerBackground();
    if (!mounted) return;
    CustomSnackBar.show(
      context,
      message: message,
      type: type,
      duration: duration,
      backgroundColor: sampled,
    );
  }

  Future<Map<String, dynamic>> _resolveFileNameVoucherData() async {
    if (_voucherData.isNotEmpty) {
      return _voucherData;
    }

    final docId = widget.docId;
    if (docId != null && docId.isNotEmpty) {
      final resolved = await _resolveVoucherData(docId, <String, dynamic>{});
      if (resolved != null && resolved.isNotEmpty) {
        return resolved;
      }
    }

    return <String, dynamic>{};
  }

  String _sanitizeFileSegment(String value, {required String fallback}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return fallback;
    }

    final sanitized = trimmed
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return sanitized.isEmpty ? fallback : sanitized;
  }

  Future<String> _buildVoucherFileName() async {
    final data = await _resolveFileNameVoucherData();
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();

    final rawClient = (data['clientName'] ?? data['party'] ?? '').toString();
    final rawVoucherNo = (data['billNo'] ??
            data['receiptNo'] ??
            data['reciptNo'] ??
            data['purchaseNo'] ??
            data['paymentNo'] ??
            data['voucherNo'] ??
            '')
        .toString();

    final client = _sanitizeFileSegment(rawClient, fallback: 'Unknown');
    final voucherNo = _sanitizeFileSegment(rawVoucherNo, fallback: stamp);
    return 'Voucher_${client}_$voucherNo.pdf';
  }

  void _editVoucher(String docId, Map<String, dynamic> voucherData) async {
    final resolvedVoucherData = await _resolveVoucherData(docId, voucherData);
    if (resolvedVoucherData == null) {
      if (mounted) {
        _showAdaptiveSnackBar('Edit not available: unable to load voucher data',
            type: SnackBarType.warning);
      }
      return;
    }

    final voucherType = resolvedVoucherData['voucherType']?.toString() ?? '';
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
            voucherData: resolvedVoucherData,
          ),
        ),
      );
      return;
    }

    if (isDesktopLayout) {
      try {
        Provider.of<NavProvider>(context, listen: false).setIndexWithParams(6, {
          'voucherId': docId,
          'voucherData': resolvedVoucherData,
        });
        return;
      } catch (e) {
        debugPrint('NavProvider not available here: $e');
        // fall through to fallback below
      }
    }

    // Fallback: open AddVoucher in a new route so Edit still works when NavProvider
    // isn't in scope (small window, mobile-like layouts, or provider scoping differences)
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVoucher(
          voucherType: voucherType,
          voucherId: docId,
          voucherData: resolvedVoucherData,
        ),
      ),
    );

    if (!mounted) return;
    setState(() {}); // Refresh if needed
    debugPrint('Edit navigated: $voucherType / $docId');
  }

  Future<void> _openFileLocation(String filePath) async {
    try {
      if (Platform.isAndroid) {
        await OpenFile.open(filePath);
      } else if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', filePath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [filePath]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [filePath]);
      } else {
        debugPrint('Open file location is not supported on this platform.');
      }
    } catch (e, stackTrace) {
      debugPrint('Error: $e');
      debugPrint('Stack: $stackTrace');
    }
  }

  Future<void> _sharePdf() async {
    if (widget.pdfUrl == null) return;

    _showAdaptiveSnackBar('Sharing PDF...', type: SnackBarType.warning);

    try {
      final localPath = await _downloadPdf(widget.pdfUrl!);
      if (localPath != null) {
        await Share.shareXFiles(
          [XFile(localPath, mimeType: 'application/pdf')],
        );
      } else {
        _showAdaptiveSnackBar('Failed to prepare PDF for sharing',
            type: SnackBarType.error);
      }
    } catch (e) {
      debugPrint('Share failed: $e');
      _showAdaptiveSnackBar('Share failed: $e', type: SnackBarType.error);
    }
  }

  Future<void> _downloadPdfToDownloads() async {
    if (widget.pdfUrl == null) return;

    _showAdaptiveSnackBar('Downloading to Downloads folder...',
        type: SnackBarType.warning);

    try {
      final downloadsPath = await _getDownloadsDirectory();
      if (downloadsPath == null) {
        throw Exception('Downloads folder not accessible');
      }

      final fileName = await _buildVoucherFileName();
      debugPrint(fileName);
      final filePath = p.join(downloadsPath, fileName);
      final file = File(filePath);

      final response = await http.get(Uri.parse(widget.pdfUrl!));

      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);

        // Open folder on desktop
        if (Platform.isWindows || Platform.isMacOS || Platform.isLinux || kIsWeb || Platform.isAndroid) {
          _openFileLocation(filePath);
        }

        CustomSnackBar.show(
          context,
          message: 'Saved to Downloads',
          type: SnackBarType.success,
          duration: const Duration(seconds: 30),
          actionLabel: 'View',
          action: () => _openFileLocation(filePath),
          backgroundColor: await _samplePdfViewerBackground(),
        );
      } else {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      _showAdaptiveSnackBar('Download failed: $e', type: SnackBarType.error);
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
        return p.join(Platform.environment['HOME']!, 'Downloads');
      } else if (Platform.isLinux) {
        // Linux Downloads
        return p.join(Platform.environment['HOME']!, 'Downloads');
      }
    } catch (e) {
      debugPrint('Downloads path error: $e');
    }
    return null;
  }

  Future<String?> _downloadPdf(String url) async {
    try {
      final directory = await getTemporaryDirectory();
      final cleanFileName = await _buildVoucherFileName();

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
        _showAdaptiveSnackBar('No PDF available to debugPrint',
            type: SnackBarType.error);
        return;
      }

      _showAdaptiveSnackBar('Loading PDF for printing...',
          type: SnackBarType.warning);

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
        _showAdaptiveSnackBar('Working on it...maybe try Download first?',
            type: SnackBarType.error);
      }
    } catch (e) {
      if (!mounted) return;
      _showAdaptiveSnackBar('Print failed: $e', type: SnackBarType.error);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          title: Text(
            widget.title,
            style:
                Theme.of( context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
          ),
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
                  icon: Icon(Icons.more_vert,
                      color: Theme.of(context).iconTheme.color, size: 25),
                  tooltip: 'Options',
                  onSelected: (value) async {
                    switch (value) {
                      case 'edit':
                        if (widget.docId != null) {
                          _editVoucher(widget.docId!, widget.voucherData ?? {});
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
                          _currentPdfUrl =
                              '${widget.pdfUrl}?t=${DateTime.now().millisecondsSinceEpoch}';
                        });
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    
                    PopupMenuItem(
                      
                      value: 'edit',
                      child: ListTile(
                       title: const Text('Edit'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'download',
                      child: ListTile(
                       title: const Text('Download'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'share',
                      child: ListTile(
                        title: const Text('Share'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'print',
                      child: ListTile(
                        title: const Text('Print'),
                      ),
                    ),
                    const PopupMenuDivider(color: Colors.grey, height: 0.5),
                    PopupMenuItem(
                      value: 'reload',
                      child: ListTile(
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
                  onPressed: widget.docId != null
                      ? () =>
                          _editVoucher(widget.docId!, widget.voucherData ?? {})
                      : null,
                ),
                IconButton(
                  icon:
                      const Icon(Icons.download, color: Colors.grey, size: 20),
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
                      _currentPdfUrl =
                          '${widget.pdfUrl}?t=${DateTime.now().millisecondsSinceEpoch}';
                    });
                  },
                ),
              ]);
            }),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SfPdfViewerTheme(
            data: SfPdfViewerThemeData(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
            child: SfPdfViewerTheme(
              data: SfPdfViewerThemeData(
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              ),
              child: RepaintBoundary(
                key: _pdfRepaintKey,
                child: SfPdfViewer.network(
                  _currentPdfUrl,
                  key: _pdfViewerKey,
                  canShowScrollHead: false,
                  canShowScrollStatus: false,
                  onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
                    if (details.description.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                         margin: const EdgeInsets.symmetric(horizontal: 45, vertical: 15),
                        content: Container(child:Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                          Text('Check your Network connection',style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 15),),
                          GestureDetector(
                            onTap:()=> showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('You might be offline:'),
                          content: Text('Sorry!\nWe process the document in cloud servers.\nMake sure you have an active internet connection'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      ),
                            child: Icon(Iconsax.info_circle,color: Theme.of(context).iconTheme.color,),
                          )],),),
                        backgroundColor:Theme.of(context).cardColor,
                        behavior: SnackBarBehavior.floating,
                         shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    ),

                      ),
                      
                    );
                    }
                  },
                  onDocumentLoaded: (PdfDocumentLoadedDetails details) async {
                    debugPrint(
                        'PDF loaded: ${details.document.pages.count} pages');
                    // warm sample once page renders
                    await _samplePdfViewerBackground();
                  },
                ),
              ),
            ),
          ),
        ));
  }
}
