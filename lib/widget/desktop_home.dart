import 'package:e_akshar/pages/voucher_desktop.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/providers/shortcut_provider.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:e_akshar/widget/shortcut_wrapper.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/settings.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
import 'package:e_akshar/pages/manage_accounts.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/pages/ledger_desktop.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:e_akshar/pages/notification.dart';
import 'package:e_akshar/pages/shortcuts_screen.dart';

class DesktopHome extends StatelessWidget {
  const DesktopHome({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<NavProvider>(create: (_) => NavProvider()),
        ChangeNotifierProvider<ShortcutProvider>(create: (_) {
          final provider = ShortcutProvider();
          provider.init();
          return provider;
        }),
      ],
      child: const _DesktopHomeShell(),
    );
  }
}

class _DesktopHomeShell extends StatefulWidget {
  const _DesktopHomeShell();

  @override
  State<_DesktopHomeShell> createState() => _DesktopHomeShellState();
}

class _DesktopHomeShellState extends State<_DesktopHomeShell> {
  String? _selectedPdfUrl;
  String? _selectedPdfTitle;
  String? _selectedDocId;
  String? _selectedVoucherType;
  double _selectedOpeningBalance = 0.0;
  LedgerAutoAction? _selectedAutoAction;

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavProvider>();

    Widget content;

    switch (navProvider.currentIndex) {
      case 0:
      case 7:
        content = const VoucherDesktopScreen();
        break;

      case 4:
        content = const SingleGroup();
        break;

      case 5:
        content = const MultipleGroup();
        break;

      case 8:
        content = const SingleLedgerScreen();
        break;

      case 9:
        content = const MultipleLedgerScreen();
        break;

      case 10:
        content = const VoucherType();
        break;

      case 12:
        content = AccountBook(
          onLedgerTap: (ledgerId, ledgerName, openingBalance, {autoAction}) {
            setState(() {
              _selectedDocId = ledgerId;
              _selectedPdfTitle = ledgerName;
              _selectedOpeningBalance = openingBalance;
              _selectedAutoAction = autoAction;
            });
            navProvider.setIndex(101);
          },
        );
        break;

      case 101:
        content = LedgerDesktopScreen(
          ledgerId: _selectedDocId ?? '',
          ledgerName: _selectedPdfTitle ?? '',
          openingBalance: _selectedOpeningBalance,
          autoAction: _selectedAutoAction,
          onBack: () {
            setState(() {
              _selectedDocId = null;
              _selectedPdfTitle = null;
              _selectedOpeningBalance = 0.0;
              _selectedAutoAction = null;
            });
            navProvider.setIndex(12);
          },
        );
        break;

     case 13:
  content = Profile(
    onTap: () => navProvider.setIndex(14)
  );
  break;

case 14:
  content = SettingsScreen(
    onBack: () => navProvider.setIndex(13),
  );
  break;

      case 15:
        content = ShortcutsScreen(
          onBack: () => navProvider.setIndex(14),
        );
        break;

      case 30:
        content = const ManageAccountsPage();
        break;

      case 31:
        content = const AccountFormPage();
        break;

      case 32:
        final accountId = context.watch<NavProvider>().selectedAccountId;
        content = accountId == null
            ? const ManageAccountsPage()
            : AccountDetailsPage(accountId: accountId);
        break;

      case 33:
        final nav = context.watch<NavProvider>();
        final accountId = nav.selectedAccountId;
        final accountProvider = context.watch<AccountProvider>();
        final account =
            accountId == null ? null : accountProvider.getAccountById(accountId);

        content = account == null
            ? const ManageAccountsPage()
            : AccountFormPage(account: account);
        break;

      case 16:
        final params = navProvider.params;
        content = AddVoucher(
          key: ValueKey('voucher_${params?['voucherId'] ?? 'new'}'),
          voucherType: (params?['voucherType'] ?? 'Sales') as String,
          voucherId: params?['voucherId'] as String?,
          voucherData: params?['voucherData'] as Map<String, dynamic>?,
        );
        break;

      case 17:
        content = const AddVoucher(
          startWithReceipt: true,
          voucherType: 'Receipt',
          key: ValueKey('voucher_receipt'),
        );
        break;

      case 18:
        content = const AddVoucher(
          startWithPayment: true,
          voucherType: 'Payment',
          key: ValueKey('voucher_payment'),
        );
        break;

      case 19:
        content = const AddVoucher(
          startWithPurchase: true,
          voucherType: 'Purchase',
          key: ValueKey('voucher_purchase'),
        );
        break;

      case 20:
        content = const AddVoucher(
          startWithCreditNote: true,
          voucherType: 'Credit Note',
          key: ValueKey('voucher_credit_note'),
        );
        break;

      case 21:
        content = const AddVoucher(
          startWithDebitNote: true,
          voucherType: 'Debit Note',
          key: ValueKey('voucher_debit_note'),
        );
        break;
       case 22:
        content = const Notifications();
        break;

      case 100:
        if (_selectedPdfUrl == null) {
          content = const VoucherDesktopScreen();
          break;
        }
        content = FutureBuilder<Map<String, dynamic>?>(
          future: _fetchVoucherData(_selectedDocId, _selectedVoucherType),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return  Center(
                child: JumpingDots(
                  color: Colors.grey,
                  numberOfDots: 4,
                  innerPadding: 4,
                ),
              );
            }
            return PdfViewScreen(
              pdfUrl: _selectedPdfUrl!,
              title: _selectedPdfTitle ?? 'PDF View',
              docId: _selectedDocId,
              voucherData: snapshot.data,
              onBack: () => navProvider.setIndex(7),
            );
          },
        );
        break;

      default:
        content = const VoucherDesktopScreen();
    }

    return Scaffold(
      body: DesktopShortcutWrapper(
        child: Row(
          children: [
            const DesktopSidebar(),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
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




