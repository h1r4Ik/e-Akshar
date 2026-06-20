import 'package:flutter/material.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Mobile-friendly Vouchers wrapper that handles PDF opening
class MobileVouchersPage extends StatefulWidget {
  const MobileVouchersPage({super.key});

  @override
  State<MobileVouchersPage> createState() => _MobileVouchersPageState();
}

class _MobileVouchersPageState extends State<MobileVouchersPage> {
  /// Opens PDF in a new screen on mobile
void _handleOpenPdf(String pdfUrl, String title, String? docId, String? voucherType, Map<String, dynamic>? voucherData) async {
  Map<String, dynamic>? voucherData;
  if (docId != null && docId.isNotEmpty) {
    try {
      final coll = _collectionForVoucherType(voucherType);
      final snap = await FirebaseFirestore.instance.collection(coll).doc(docId).get();
      if (snap.exists) voucherData = snap.data();
    } catch (e) {
      debugPrint('Failed to fetch voucher data: $e');
    }
  }

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PdfViewScreen(
        pdfUrl: pdfUrl,
        title: title,
        docId: docId,
        voucherData: voucherData,
      ),
    ),
  );
}

String _collectionForVoucherType(String? t) {
  final type = (t ?? '').toLowerCase().trim();
  switch (type) {
    case 'receipt':
      return 'receipts';
    case 'payment':
      return 'payments';
    case 'purchase':
      return 'purchases';
    case 'debit note':
      return 'debit_notes';
    case 'credit note':
      return 'credit_notes';
    case 'sales':
    default:
      return 'bills';
  }
}
  @override
  Widget build(BuildContext context) {
    return Vouchers(
      onOpenPdf: _handleOpenPdf,
    );
  }
}




