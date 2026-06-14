import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/settings.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/vouchers_types.dart';

class DesktopHome extends StatelessWidget {
  const DesktopHome({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NavProvider>(
      create: (_) => NavProvider(),
      child: const _DesktopHomeShell(),
    );
  }
}

class _DesktopHomeShell extends StatefulWidget {
  const _DesktopHomeShell();

  @override
  State<_DesktopHomeShell> createState() => _DesktopHomeShellState();
}

Future<Map<String, dynamic>?> _fetchVoucherData(
    String? docId, String? voucherType) async {
  if (docId == null || voucherType == null) return null;

  try {
    final collection = _getCollectionName(voucherType);
    final doc = await FirebaseFirestore.instance
        .collection(collection)
        .doc(docId)
        .get();

    if (doc.exists) {
      return Map<String, dynamic>.from(doc.data()!);
    }
  } catch (e) {
    debugPrint('Fetch voucher error: $e');
  }
  return null;
}

String _getCollectionName(String voucherType) {
  switch (voucherType) {
    case 'Sales':
      return 'bills';
    case 'Credit Note':
      return 'credit_notes';
    case 'Debit Note':
      return 'debit_notes';
    case 'Purchase':
      return 'purchases';
    case 'Receipt':
      return 'receipts';
    default:
      return 'bills';
  }
}

class _DesktopHomeShellState extends State<_DesktopHomeShell> {
  String? _selectedPdfUrl;
  String? _selectedPdfTitle;
  String? _selectedDocId;
  String? _selectedVoucherType;
   String? ledgerId;
  String? ledgerName;

  @override
  Widget build(BuildContext context) {
    final navProvider = Provider.of<NavProvider>(context);

    Widget content;

    // Example: index 7 = "Display" → show Vouchers list
    //          index 100 = internal "PDF view" page
    // ✅ DEFAULT: Vouchers screen on startup (index 7)
    if (navProvider.currentIndex == 7 || navProvider.currentIndex == 0) {
// In DesktopHome _DesktopHomeShellState build method
      content = Vouchers(
        onOpenPdf: (pdfUrl, title, docId, voucherType) {
          setState(() {
            _selectedPdfUrl = pdfUrl;
            _selectedPdfTitle = title;
            _selectedDocId = docId; // Add these
            _selectedVoucherType = voucherType;
          });
          navProvider.setIndex(100);
        },
      );
    } else if (navProvider.currentIndex == 100 && _selectedPdfUrl != null) {
      content = FutureBuilder<Map<String, dynamic>?>(
        future: _fetchVoucherData(_selectedDocId, _selectedVoucherType),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return  Center(
                child: JumpingDots(
              color: Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ));
          }

          return PdfViewScreen(
            pdfUrl: _selectedPdfUrl!,
            title: _selectedPdfTitle ?? 'PDF View',
            docId: _selectedDocId,
            voucherData: snapshot.data, // ✅ Pass fetched data
            onBack: () => navProvider.setIndex(7),
          );
        },
      );
    } else if(navProvider.currentIndex == 12) {
      content = AccountBook(
        onLedgerTap: (ledgerId, ledgerName, openingBalance) {
          // Navigate to AccountLedger with data
         setState(() {
            _selectedDocId = ledgerId;
            _selectedPdfTitle = ledgerName;
          });
            navProvider.setIndex(101);
        }
      );

    }

    else if(navProvider.currentIndex ==101) {
      content = AccountLedger(
        ledgerId: _selectedDocId!,
        ledgerName: _selectedPdfTitle!,
        openingBalance: 0.0, 
                    onBack: () => navProvider.setIndex(12),// You can pass actual opening balance if needed
      );}

      else if(navProvider.currentIndex == 13){
        content = Profile(
         onTap: () => navProvider.setIndex(102),
        );
       
      }

      else if(navProvider.currentIndex == 102){
        content = SettingsScreen(
          onBack: () =>navProvider.setIndex(13),
        );
      }
    else 
    {
      // Other screens based on sidebar selection
      content = Consumer<NavProvider>(
        // Listen to changes
        builder: (context, navProvider, child) {
          switch (navProvider.currentIndex) {
            case 4:
              return SingleGroup();
            case 5:
              return MultipleGroup();
            case 6:
               final params = Provider.of<NavProvider>(context).params;
              final voucherData = params != null ? params['voucherData'] as Map<String, dynamic>? : null;
              final voucherId = params != null ? params['voucherId'] as String? : null;
              final voucherType = voucherData != null ? voucherData['voucherType']?.toString() ?? '' : '';
              return AddVoucher(
                voucherType: voucherType,
                voucherId: voucherId,
                voucherData: voucherData,
                   onBack: params != null
                    ? () => Provider.of<NavProvider>(context, listen: false).setIndex(100)
                    : null, 
              );
            case 7:
              return Vouchers();
            case 8:
              return SingleLedgerScreen();
            case 9:
              return MultipleLedgerScreen();
            case 10:
              return VoucherType();
            // case 11:
            //   return Transactions();
            case 12:
              return AccountBook();
            case 13:
              return Profile();
            default:
              return Vouchers();
          }
        },
      );
    }

    return Scaffold(
      body: Row(
        children: [
          const DesktopSidebar(),
          Expanded(child: content),
        ],
      ),
    );
  }
}



