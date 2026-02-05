import 'package:flutter/material.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';

/// Mobile-friendly Billing wrapper that handles PDF opening
class MobileBillingPage extends StatefulWidget {
  const MobileBillingPage({super.key});

  @override
  State<MobileBillingPage> createState() => _MobileBillingPageState();
}

class _MobileBillingPageState extends State<MobileBillingPage> {
  /// Opens PDF in a new screen on mobile
  void _handleOpenPdf(
      String pdfUrl, String title, String? docId, String? voucherType) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewScreen(
          pdfUrl: pdfUrl,
          title: title,
          docId: docId,
          voucherData: null, // Can be enhanced to fetch voucher data if needed
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Billing(
      onOpenPdf: _handleOpenPdf,
    );
  }
}
