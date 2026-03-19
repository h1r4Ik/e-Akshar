import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:flutter/material.dart';
import 'package:e_akshar/pages/vouchers.dart';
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
      String docId, String name, double openingBalance, ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountLedger(
           ledgerId: docId,
        ledgerName: name,
        openingBalance: openingBalance,
        onOpenPdf: (pdfUrl, title, docId, voucherType) {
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
        }, ) 
        ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AccountBook(
      onLedgerTap: _handleOpenAccount,
    );
  }
}
