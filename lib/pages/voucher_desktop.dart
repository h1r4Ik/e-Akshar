import 'package:flutter/material.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';

class SelectedVoucherPdf {
  final String pdfUrl;
  final String title;
  final String? docId;
  final String? voucherType;

  const SelectedVoucherPdf({
    required this.pdfUrl,
    required this.title,
    required this.docId,
    required this.voucherType,
  });
}

class VoucherDesktopScreen extends StatefulWidget {
  const VoucherDesktopScreen({super.key});

  @override
  State<VoucherDesktopScreen> createState() => _VoucherDesktopScreenState();
}

class _VoucherDesktopScreenState extends State<VoucherDesktopScreen> {
  final ValueNotifier<SelectedVoucherPdf?> selectedPdfNotifier =
      ValueNotifier<SelectedVoucherPdf?>(null);

  double leftPaneWidth = 420;
  final double minLeftWidth = 0;
   double minRightWidth = 420;
  final double dividerWidth = 8;

  void _openPdfInPane(
    String pdfUrl,
    String title,
    String? docId,
    String? voucherType,
  ) {
    final current = selectedPdfNotifier.value;

    if (current?.pdfUrl == pdfUrl &&
        current?.docId == docId &&
        current?.title == title &&
        current?.voucherType == voucherType) {
      return;
    }

    selectedPdfNotifier.value = SelectedVoucherPdf(
      pdfUrl: pdfUrl,
      title: title,
      docId: docId,
      voucherType: voucherType,
    );
  }

  void _closePdfPane() {
    selectedPdfNotifier.value = null;
  }

  @override
  void dispose() {
    selectedPdfNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;

          return ValueListenableBuilder<SelectedVoucherPdf?>(
            valueListenable: selectedPdfNotifier,
            builder: (context, selectedPdf, _) {
              final hasPdf =
                  selectedPdf != null && selectedPdf.pdfUrl.trim().isNotEmpty;

              if (!hasPdf) {
                return _VoucherPane(
                  selectedDocId: selectedPdf?.docId,
                  onOpenPdf: (pdfUrl, title, docId, voucherType, voucherData) {
                    leftPaneWidth = totalWidth * 0.4;
                    _openPdfInPane(pdfUrl, title, docId, voucherType);
                  },
                );
              }

          final maxLeftWidth =
    (totalWidth - minRightWidth - dividerWidth).clamp(0.0, totalWidth);
final safeLeftWidth =
    leftPaneWidth.clamp(minLeftWidth, maxLeftWidth).toDouble();

const double collapseThreshold = 400;
final bool showVoucherContent = safeLeftWidth > collapseThreshold;
final bool showDivider = safeLeftWidth > 0;
if(safeLeftWidth >= collapseThreshold){
  minRightWidth = 420;
}


return Row(
  children: [
    SizedBox(
      width: safeLeftWidth,
      child: showVoucherContent
          ? _VoucherPane(
              selectedDocId: selectedPdf.docId,
              onOpenPdf: (pdfUrl, title, docId, voucherType, voucherData) {
                _openPdfInPane(pdfUrl, title, docId, voucherType);
              },
            )
          : const SizedBox.expand(), // blank area while dragging
    ),


      MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (details) {
            setState(() {
              leftPaneWidth = (leftPaneWidth + details.delta.dx)
                  .clamp(minLeftWidth, maxLeftWidth)
                  .toDouble();
            });
          },
          child: Container(
            width: dividerWidth,
            color: Theme.of(context)
                .dividerColor
                .withValues(alpha: 0.065),
            child: Center(
              child: Container(
                width: 3,
                height: 75,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ),

    Expanded(
      child: _PdfPane(
        selectedPdf: selectedPdf,
        onBack: _closePdfPane,
      ),
    ),
  ],
);   },
          );
        },
      ),
    );
  }
}

class _VoucherPane extends StatelessWidget {
  final String? selectedDocId;
  final void Function(
    String pdfUrl,
    String title,
    String? docId,
    String? voucherType,
    Map<String, dynamic>? voucherData,
  ) onOpenPdf;

  const _VoucherPane({
    this.selectedDocId,
    required this.onOpenPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Vouchers(
      selectedDocId: selectedDocId,
      onOpenPdf: onOpenPdf,
    );
  }
}

class _PdfPane extends StatelessWidget {
  final SelectedVoucherPdf selectedPdf;
  final VoidCallback onBack;

  const _PdfPane({
    required this.selectedPdf,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return PdfViewScreen(
      key: ValueKey('${selectedPdf.docId ?? ''}_${selectedPdf.pdfUrl}'),
      pdfUrl: selectedPdf.pdfUrl,
      title: selectedPdf.title,
      docId: selectedPdf.docId,
      onBack: onBack,
    );
  }
}
