import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';


/// Mobile-friendly Billing wrapper that handles PDF opening
class MobileAccountPage extends StatefulWidget {
  const MobileAccountPage({super.key});

  @override
  State<MobileAccountPage> createState() => _MobileAccountPageState();
}

class _MobileAccountPageState extends State<MobileAccountPage> {
  /// Opens PDF in a new screen on mobile
 void _handleOpenAccount(
      String docId, String name, double openingBalance, {LedgerAutoAction? autoAction}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountLedger(
           ledgerId: docId,
        ledgerName: name,
        openingBalance: openingBalance,
        autoAction: autoAction,
        
      onOpenPdf: (pdfUrl, title, docId, voucherType, voucherData) async {
  Map<String, dynamic>? resolvedVoucherData = voucherData;

  if (resolvedVoucherData == null && docId != null && docId.isNotEmpty) {
    try {
      final coll = _collectionForVoucherType(voucherType);
      final snap = await FirebaseFirestore.instance
          .collection(coll)
          .doc(docId)
          .get();

      if (snap.exists) {
        resolvedVoucherData = Map<String, dynamic>.from(snap.data()!);
      }
    } catch (e) {
      debugPrint('Failed to fetch voucher data: $e');
    }
  }

  if (!mounted) return;

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PdfViewScreen(
        pdfUrl: pdfUrl,
        title: title,
        docId: docId,
        voucherData: resolvedVoucherData,
      ),
    ),
  );
},  ),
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
    return AccountBook(
      onLedgerTap: _handleOpenAccount,
    );
  }
}




