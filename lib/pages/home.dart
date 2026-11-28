import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/manage_accounts.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/pages/notification.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:e_akshar/pages/scan_and_upload_pdf.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/widget/mobile_billing_page.dart';
import 'package:e_akshar/widget/mobile_account_page.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool _showGstrNewTag = true;

  @override
  void initState() {
    super.initState();
    _checkGstrNewTagStatus();
  }

  Future<void> _checkGstrNewTagStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool('has_seen_gstr_new_tag') ?? false;
    if (mounted) {
      setState(() {
        _showGstrNewTag = !hasSeen;
      });
    }
  }

  Future<void> _markGstrNewTagSeen() async {
    if (!_showGstrNewTag) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_gstr_new_tag', true);
    if (mounted) {
      setState(() {
        _showGstrNewTag = false;
      });
    }
  }

  String _getInitials() {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? user?.email ?? 'Demo Account';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final p = parts[0];
      return p.length >= 2
          ? p.substring(0, 2).toUpperCase()
          : p.substring(0, 1).toUpperCase();
    }
    final a = parts[0].isNotEmpty ? parts[0][0] : '';
    final b = parts[1].isNotEmpty ? parts[1][0] : '';
    return (a + b).toUpperCase();
  }

  final List<Map<String, dynamic>> searchItems = [
    {'name': 'Groups', 'page': null, 'icon': Icons.category},
    {'name': 'Multi Groups', 'page': null, 'icon': Icons.dashboard},
    {'name': 'Multi Ledgers', 'page': null, 'icon': Icons.people},
    {'name': 'Transactions', 'page': null, 'icon': Icons.money},
    {'name': 'Vouchers', 'page': null, 'icon': Icons.receipt},
    {'name': 'Account Book', 'page': null, 'icon': Icons.book},
    {'name': 'Scan Voucher', 'page': null, 'icon': Icons.scanner},
    {'name': 'Recent Transactions', 'page': null, 'icon': Icons.history},
  ];

  void _openSearchDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchScreen(
          searchItems: searchItems,
          onNavigate: _navigateToPage,
        ),
      ),
    );
  }

  void _navigateToPage(String pageName) {
    switch (pageName) {
      case 'Groups':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SingleGroup()),
        );
        break;
      case 'Multi Groups':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MultipleGroup()),
        );
        break;
      case 'Multi Ledgers':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MultipleLedgerScreen()),
        );
        break;
      case 'Transactions':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const Transactions()),
        );
        break;
      case 'Vouchers':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MobileVouchersPage()),
        );
        break;

      case 'Account Book':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MobileAccountPage()),
        );
        break;

      case 'Scan Voucher':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ScanAndUploadPdf()),
        );
        break;

      case 'Recent Transactions':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const Transactions()),
        );
        break;
    }
  }

  void showGridMenu(BuildContext context) {
    showDialog(
        context: context,
        barrierColor: Theme.of(context).colorScheme.surface.withAlpha(180),
        builder: (context) {
          return Dialog(
            insetPadding: EdgeInsets.all(10),
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.85,
              height: 350,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Theme.of(context).cardColor,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.only(
                          left: 25, right: 3, top: 15, bottom: 10),
                      decoration: BoxDecoration(),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Accounting Vouchers",
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    fontSize: 20, fontWeight: FontWeight.w600),
                          ),
                          IconButton(
                            color: Theme.of(context).cardColor,
                            splashColor: Theme.of(context).cardColor,
                            highlightColor: Theme.of(context).cardColor,
                            focusColor: Theme.of(context).cardColor,
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            icon: Icon(
                              Icons.close,
                              size: 22,
                              color: Theme.of(context).iconTheme.color,
                            ),
                          )
                        ],
                      ),
                    ),
                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 3,
                        mainAxisSpacing: 30,
                        crossAxisSpacing: 30,
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        children: [
                          menuItem(Iconsax.receipt, "Sales", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher()));
                          }),
                          menuItem(Iconsax.wallet, "Purchase", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher(
                                        startWithPurchase: true)));
                          }),
                          menuItem(Iconsax.moneys, "Receipt", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher(
                                        startWithReceipt: true)));
                          }),
                          menuItem(Iconsax.money_send, "Payment", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher(
                                        startWithPayment: true)));
                          }),
                          menuItem(Iconsax.ticket, "Credit Note", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher(
                                        startWithCreditNote: true)));
                          }),
                          menuItem(Iconsax.ticket_2, "Debit Note", context, () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const AddVoucher(
                                        startWithDebitNote: true)));
                          }),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .secondary
                            .withAlpha(200),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                        color: Theme.of(context).primaryColor.withAlpha(200),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        });
  }

  static Widget menuItem(
      IconData icon, String title, context, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 30,
            color: Theme.of(context).iconTheme.color,
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  margin:
                      const EdgeInsets.only(top: 40.0, right: 3.0, left: 0.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: const Color.fromARGB(0, 255, 255, 255),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 40.0, right: 5.0),
                  child: Column(
                    children: [
                      GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              PageRouteBuilder(
                                opaque: false,
                                pageBuilder: (BuildContext context, _, __) =>
                                    const Profile(),
                                transitionsBuilder: (context, animation,
                                    secondaryAnimation, child) {
                                  const begin = Offset(-1.0, 0.0);
                                  const end = Offset.zero;
                                  const curve = Curves.ease;
                                  var tween = Tween(begin: begin, end: end)
                                      .chain(CurveTween(curve: curve));
                                  return SlideTransition(
                                    position: animation.drive(tween),
                                    child: child,
                                  );
                                },
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).primaryColor,
                                width: 1.0,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 18.0,
                              backgroundColor: Color.fromARGB(28, 26, 99, 144),
                              child: Text(
                                _getInitials(),
                                style: TextStyle(
                                    color: Theme.of(context).primaryColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15),
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ManageAccountsPage(),
                      ),
                    );
                  },
                  child: Container(
                    width: 210,
                    margin: const EdgeInsets.only(
                      top: 40.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _HoverGradientTitle(
                          text: 'Akshar',
                          color1: isDark
                              ? const Color(0xFF006FC0)
                              : Color.fromARGB(
                                  255, 26, 54, 144), // Primary Blue
                          color2: isDark
                              ? const Color(0xFF8DDEFB)
                              : Color.fromARGB(
                                  255, 92, 172, 225), // Secondary Cyan
                          color3: isDark
                              ? const Color(0xFF006FC0)
                              : Color.fromARGB(255, 26, 54, 144),
                          time: 400,
                          style: Theme.of(context)
                              .appBarTheme
                              .titleTextStyle
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color,
                              ),
                        ),
                        const SizedBox(width: 7),
                        const _AnimatedAccountPostfix(),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  margin: const EdgeInsets.only(top: 40.0, left: 5.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: GestureDetector(
                    onTap: _openSearchDialog,
                    child: FaIcon(
                      FontAwesomeIcons.magnifyingGlass,
                      color: Theme.of(context).iconTheme.color,
                      size: 18.0,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(right: 5, top: 3, bottom: 3),
                  margin:
                      const EdgeInsets.only(top: 40.0, right: 15.0, left: 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const Notifications(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            FaIcon(
                              FontAwesomeIcons.bell,
                              color: Theme.of(context).iconTheme.color,
                              size: 20.0,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // This is the structure you want to create

            Container(
              // 1. Style the main background container
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),

              padding: const EdgeInsets.only(top: 10),

              // 2. Place your grid of icons inside it
              child: Column(
                children: [
                  // First Row

                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Accounting Vouchers",
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  fontSize: 18,
                                  fontFamily: 'Roboto',
                                  fontWeight: FontWeight.w800),
                        ),
                        GestureDetector(
                          onTap: () {
                            showGridMenu(context);
                          },
                          child: Row(
                            children: [
                              Text(
                                "View more",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                        fontSize: 13,
                                        fontFamily: 'Roboto',
                                        fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.arrow_forward,
                                color: Theme.of(context).primaryColor,
                                size: 16.0,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20.0),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddVoucher(),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Iconsax.receipt,
                                  color: Colors.white,
                                  size: 24.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Sales",
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AddVoucher(startWithPurchase: true),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                  child: const Icon(Iconsax.moneys, size: 24),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Receipt",
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AddVoucher(startWithPayment: true),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Iconsax.money_send,
                                  color: Colors.white,
                                  size: 24.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Payment",
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontSize: 13,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 20.0,
              ),
              child: Row(
                children: [
                  // Inside your parent Row (left card)
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const MobileVouchersPage()),
                        );
                      },
                      child: Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        color:
                            Theme.of(context).colorScheme.surfaceContainerLow,
                        child: SizedBox(
                          height: 150,
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Title
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vouchers',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                              color: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.color),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),

                                // Subtitle
                                Row(
                                  children: [
                                    Text(
                                      'Generate, Download\nPrint, Share',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                                ?.withValues(alpha: 0.6),
                                          ),
                                    ),
                                  ],
                                ),
                                const Spacer(),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Icon(
                                      Iconsax.receipt_edit,
                                      color: Theme.of(context)
                                          .iconTheme
                                          .color
                                          ?.withAlpha(150),
                                      size: 32,
                                    ),
                                  ],
                                ),

                                // Icon bottom‑right
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8), // space between the two
                  // Right inner card
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const MobileAccountPage()),
                              );
                            },
                            child: Container(
                              height: 71,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(25.0),
                                color: Theme.of(context).cardColor,
                                // optional: light shadow
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Manage \nAccount Books',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontSize: 14,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),

                                  // Icon bottom‑right
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Iconsax.book,
                                        color: Theme.of(context)
                                            .iconTheme
                                            .color
                                            ?.withAlpha(150),
                                        size: 30,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8), // space between the two
                        Container(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const SingleLedgerScreen()),
                              );
                            },
                            child: Container(
                              height: 71,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(25.0),
                                color: Theme.of(context).cardColor,
                                // optional: light shadow
                                //  ptional: small background image bottom‑left
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Check Your \nLedgers',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontSize: 14,
                                            ),
                                      ),

                                      // Subtitle
                                    ],
                                  ),
                                  const Spacer(),

                                  // Icon bottom‑right
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Iconsax.profile_2user,
                                        color: Theme.of(context)
                                            .iconTheme
                                            .color
                                            ?.withAlpha(150),
                                        size: 30,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Container(
              // 1. Style the main background container
              margin: const EdgeInsets.symmetric(
                horizontal: 0.0,
                vertical: 0.0,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30.0),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Container(
                          margin: EdgeInsets.only(left: 10, right: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(50.0),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const Transactions(),
                                ),
                              );
                            },
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      Iconsax.coin,
                                      color: Theme.of(context)
                                          .iconTheme
                                          .color
                                          ?.withAlpha(150),
                                      size: 20.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Recent Transactions",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.symmetric(horizontal: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const VoucherType(),
                                ),
                              );
                            },
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      Iconsax.bill,
                                      color: Theme.of(context)
                                          .iconTheme
                                          .color
                                          ?.withAlpha(150),
                                      size: 18.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Voucher Types",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.symmetric(horizontal: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SingleGroup(
                                    startWithAdd: true,
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      Iconsax.bag_2,
                                      color: Theme.of(context)
                                          .iconTheme
                                          .color
                                          ?.withAlpha(150),
                                      size: 18.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Add Group",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.only(left: 4, right: 10),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const SingleLedgerScreen(
                                    startWithAdd: true,
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      Iconsax.profile_2user,
                                      color: Theme.of(context)
                                          .iconTheme
                                          .color
                                          ?.withAlpha(150),
                                      size: 18.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Add Ledger",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            Container(
              // 1. Style the main background container
              margin: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 20.0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20.0),
              ),
              // 2. Place your grid of icons inside it
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Quick Actions',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                      ),
                    ],
                  ),
                  SizedBox(height: 30.0),
                  // First Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 3. The icon and text, now without their own Material background
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ScanAndUploadPdf(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Icon(
                              Iconsax.scan,
                              color: Theme.of(context)
                                  .iconTheme
                                  .color
                                  ?.withValues(alpha: 0.75),
                              size: 28.0,
                            ),
                            SizedBox(
                              height: 12,
                            ),
                            Text(
                              "Scan",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SingleGroup(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Icon(
                              Iconsax.shop,
                              color: Theme.of(context)
                                  .iconTheme
                                  .color
                                  ?.withValues(alpha: 0.75),
                              size: 28.0,
                            ),
                            SizedBox(
                              height: 12,
                            ),
                            Text(
                              "Groups",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MultipleGroup(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Icon(
                              Iconsax.bag_2,
                              color: Theme.of(context)
                                  .iconTheme
                                  .color
                                  ?.withValues(alpha: 0.75),
                              size: 28.0,
                            ),
                            SizedBox(
                              height: 12,
                            ),
                            Text(
                              "Multiple",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 13),
                            ),
                            Text(
                              "Groups",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const MultipleLedgerScreen(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Icon(
                              Iconsax.profile_2user,
                              color: Theme.of(context)
                                  .iconTheme
                                  .color
                                  ?.withValues(alpha: 0.75),
                              size: 28.0,
                            ),
                            SizedBox(
                              height: 12,
                            ),
                            Text(
                              "Multiple",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 13),
                            ),
                            Text(
                              "Ledgers",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // GestureDetector(
            //   onTap: () {
            //     _markGstrNewTagSeen();
            //     Navigator.push(
            //       context,
            //       MaterialPageRoute(builder: (context) => const GstrReportsPage()),
            //     );
            //   },
            //   child: Container(
            //     margin: const EdgeInsets.symmetric(
            //       horizontal: 10.0,
            //       vertical: 0.0,
            //     ),
            //     padding: const EdgeInsets.symmetric(
            //       horizontal: 16.0,
            //       vertical: 10.0,
            //     ),
            //     decoration: BoxDecoration(
            //       color: Theme.of(context).cardColor,
            //       borderRadius: BorderRadius.circular(20.0),
            //     ),
            //     child: Column(
            //       children: [
            //         Row(
            //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
            //           children: [
            //             Row(
            //               children: [
            //                 _HoverGradientTitle(
            //                   time: 600,
            //                   text: 'Generate GST Returns',
            //                   color1: isDark ? const Color.fromARGB(255, 255, 255, 255) : const Color.fromARGB(255, 0, 0, 0), // Primary Blue
            //                   color2: isDark ? const Color(0xFF8DDEFB) : const Color.fromARGB(255, 92, 172, 225), // Secondary Cyan
            //                   color3: isDark ? const Color.fromARGB(255, 255, 255, 255) : const Color.fromARGB(255, 0, 0, 0), // Primary Blue
            //                   style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 16.0, fontWeight: FontWeight.w600),
            //                 ),
            //                 if (_showGstrNewTag) ...[
            //                   const SizedBox(width: 10.0),
            //                   const _HoveringBlueGradientNewTag(),
            //                 ],
            //               ],
            //             ),
            //             IconButton(
            //               onPressed: () {
            //                 _markGstrNewTagSeen();
            //                 Navigator.push(
            //                   context,
            //                   MaterialPageRoute(builder: (context) => const GstrReportsPage()),
            //                 );
            //               },
            //               icon: const Icon(Icons.arrow_forward_ios_outlined, size: 15.0),
            //             ),
            //           ],
            //         ),
            //       ],
            //     ),
            //   ),
            // ),

            //   Container(
            //     margin: const EdgeInsets.symmetric(
            //       horizontal: 20.0,
            //       vertical: 20.0,
            //     ),
            //     padding:
            //         const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
            //     decoration: BoxDecoration(
            //       gradient: const LinearGradient(
            //         colors: [Theme.of(context).IconTheme?.color?.copyWith(alpha: 150), Colors.white],
            //         begin: Alignment.bottomRight,
            //         end: Alignment.topLeft,
            //       ),
            //       border: Border.all(color: const Theme.of(context).IconTheme?.color?.copyWith(alpha: 150), width: 2.0),
            //       borderRadius: BorderRadius.circular(30.0),
            //       boxShadow: [
            //         BoxShadow(
            //           color: Colors.grey.withAlpha(51),
            //           spreadRadius: 3.0,
            //           blurRadius: 8.0,
            //         ),
            //       ],
            //     ),
            //     child: Column(
            //       children: [
            //         // First Row
            //         Row(
            //           mainAxisAlignment: MainAxisAlignment.start,
            //           children: [
            //             // 3. The icon and text, now without their own Material background
            //             Column(
            //               children: [
            //                 Container(
            //                   margin: const EdgeInsets.symmetric(
            //                     horizontal: 0.0,
            //                     vertical: 0.0,
            //                   ),
            //                   padding: const EdgeInsets.symmetric(
            //                     horizontal: 10.0,
            //                     vertical: 6.0,
            //                   ),
            //                   decoration: BoxDecoration(
            //                     color: Colors.white,
            //                     border: Border.all(
            //                       color: const Color(0xFF1A2D90),
            //                       width: 1.0,
            //                     ),
            //                     borderRadius: BorderRadius.circular(25.0),
            //                     boxShadow: [
            //                       BoxShadow(
            //                         color: Colors.grey.withAlpha(51),
            //                         spreadRadius: 3.0,
            //                         blurRadius: 8.0,
            //                       ),
            //                     ],
            //                   ),
            //                   child: const Column(
            //                     children: [
            //                       Icon(
            //                         FontAwesomeIcons.lightbulb,
            //                         color: Color(0xFF1A2D90),
            //                         size: 20.0,
            //                       ),
            //                     ],
            //                   ),
            //                 ),
            //               ],
            //             ),
            //             const SizedBox(width: 12.0),

            //             Expanded(
            //               child: Column(
            //                 crossAxisAlignment: CrossAxisAlignment.start,
            //                 children: [
            //                   Text(
            //                     "Keep your records up to date synced with the app for better efficiency",
            //                     style: Theme.of(context).textTheme.bodySmall,
            //                     softWrap: true,
            //                   ),
            //                 ],
            //               ),
            //             ),
            //           ],
            //         ),
            //       ],
            //     ),
            //   ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedAccountPostfix extends StatefulWidget {
  const _AnimatedAccountPostfix();

  @override
  State<_AnimatedAccountPostfix> createState() =>
      _AnimatedAccountPostfixState();
}

class _AnimatedAccountPostfixState extends State<_AnimatedAccountPostfix> {
  Timer? _timer;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();

    final accountNames = _accountNames(context);
    if (accountNames.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 600), (_) {
        if (!mounted) return;
        setState(() {
          _index = (_index + 1) % accountNames.length;
        });
      });
    }
  }

  List<String> _accountNames(BuildContext context) {
    final accounts = context.read<AccountProvider>().accounts;
    final names = accounts
        .map((account) =>
            (account['name'] ?? account['displayName'] ?? account['id'])
                .toString())
        .where((name) => name.trim().isNotEmpty)
        .toList();

    if (names.isEmpty) {
      return [''];
    }

    return names.map((name) {
      final parts = name.trim().split(RegExp(r'\s+'));
      if (parts.length <= 1) {
        return parts.first;
      }
      return parts.sublist(1).join(' ');
    }).toList();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _toPostfix(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length <= 1) return parts.first;
    return parts.sublist(1).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final accountProvider = context.watch<AccountProvider>();
    final postfixes = _accountNames(context);
    final postfix = postfixes[_index % postfixes.length];
    final currentKey = ValueKey(postfix);

    final activeAccountId = accountProvider.activeAccountId;
    final activeAccount = accountProvider.accounts.firstWhere(
      (account) => account['id'] == activeAccountId,
      orElse: () => <String, dynamic>{},
    );
    final activeName = (activeAccount['name'] ??
            activeAccount['displayName'] ??
            activeAccount['id'] ??
            '')
        .toString();

    final activePostfix =
        activeName.trim().isEmpty ? '' : _toPostfix(activeName);

    if (activePostfix.isNotEmpty && postfix == activePostfix) {
      _timer?.cancel();
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 100),
      transitionBuilder: (child, animation) {
        final isIncoming = child.key == currentKey;
        final offsetTween = isIncoming
            ? Tween<Offset>(
                begin: const Offset(0, 0.45),
                end: Offset.zero,
              )
            : Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(0, -0.45),
              );

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(animation),
            child: child,
          ),
        );
      },
      child: Align(
        key: currentKey,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: 116,
          child: Text(
            postfix,
            textAlign: TextAlign.left,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }
}

class _HoverGradientTitle extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Color color1;
  final Color color2;
  final Color? color3;
  final int time;

  const _HoverGradientTitle({
    required this.text,
    this.style,
    required this.color1,
    required this.color2,
    this.color3,
    required this.time,
  });

  @override
  State<_HoverGradientTitle> createState() => _HoverGradientTitleState();
}

class _HoverGradientTitleState extends State<_HoverGradientTitle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animatedValue;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _animatedValue = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final List<Color> colors = [
      widget.color1,
      widget.color2,
      if (widget.color3 != null) widget.color3!,
    ];

    final int time = widget.time;

    return AnimatedContainer(
        duration: Duration(milliseconds: time),
        curve: Curves.easeOut,
        transform: Matrix4.identity()
          ..translate(0.0, 0.0)
          ..scale(1.00),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(-2.0 + 4.0 * _animatedValue.value, -2.0),
                  end: Alignment(0.0 + 4.0 * _animatedValue.value, 1.0),
                  colors: colors,
                  stops: const [0.0, 0.65, 0.95],
                  tileMode: TileMode.clamp,
                ).createShader(bounds);
              },
              child: Text(
                widget.text,
                style: widget.style?.copyWith(
                  color: Colors.white,
                ),
              ),
            );
          },
        ));
  }
}

class SearchScreen extends StatefulWidget {
  final List<Map<String, dynamic>> searchItems;
  final Function(String) onNavigate;

  const SearchScreen({
    required this.searchItems,
    required this.onNavigate,
    super.key,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late TextEditingController searchController;
  late List<Map<String, dynamic>> filteredItems;

  static const int _itemsPerRow = 4;

  @override
  void initState() {
    super.initState();
    searchController = TextEditingController();
    filteredItems = widget.searchItems;
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _updateSearch(String value) {
    setState(() {
      filteredItems = widget.searchItems
          .where((item) =>
              item['name'].toLowerCase().contains(value.toLowerCase()))
          .toList();
    });
  }

  List<_SearchAction> _allActions() {
    return [
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Sales',
        icon: Iconsax.receipt,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Purchase',
        icon: Iconsax.wallet,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(startWithPurchase: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Receipt',
        icon: Iconsax.money_send,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(startWithReceipt: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Payment',
        icon: Iconsax.coin,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(startWithPayment: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Credit Note',
        icon: Iconsax.ticket,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(startWithCreditNote: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Accounting Actions',
        name: 'Debit Note',
        icon: Iconsax.ticket_2,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddVoucher(startWithDebitNote: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Vouchers',
        icon: Iconsax.receipt_edit,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const Vouchers(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Book',
        icon: Iconsax.book,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AccountBook(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Ledgers',
        icon: Iconsax.profile_2user,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SingleLedgerScreen(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Groups',
        icon: Iconsax.shop,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SingleGroup(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Scan',
        icon: Iconsax.scan,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ScanAndUploadPdf(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Group',
        icon: Iconsax.shop_add,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SingleGroup(startWithAdd: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Ledger',
        icon: Iconsax.profile_add,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SingleLedgerScreen(startWithAdd: true),
          ),
        ),
      ),
      _SearchAction(
        section: 'Quick Actions',
        name: 'Txns',
        icon: Iconsax.coin,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const Transactions(),
          ),
        ),
      ),
      _SearchAction(
        section: 'Voucher Types',
        name: 'Types',
        icon: Iconsax.ticket,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const VoucherType(),
          ),
        ),
      ),
      // _SearchAction(
      //   section: 'Voucher Types',
      //   name: 'Add\nType',
      //   icon: Iconsax.add,
      //   onTap: () => Navigator.push(
      //     context,
      //     MaterialPageRoute(
      //       builder: (context) => const VoucherType(),
      //     ),
      //   ),
      // ),
    ];
  }

  List<_SearchAction> _filteredActions() {
    final query = searchController.text.trim().toLowerCase();
    final actions = _allActions();
    if (query.isEmpty) {
      return actions;
    }

    return actions
        .where((action) => action.name.toLowerCase().contains(query))
        .toList();
  }

  Widget _buildActionTile(_SearchAction action) {
    return GestureDetector(
      onTap: action.onTap,
      child: Column(
        children: [
          Icon(
            action.icon,
            color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.75),
            size: 30.0,
          ),
          const SizedBox(height: 12),
          Text(
            action.name,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<_SearchAction> actions) {
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    final rows = <List<_SearchAction>>[];
    for (var index = 0; index < actions.length; index += _itemsPerRow) {
      rows.add(actions.sublist(
        index,
        index + _itemsPerRow > actions.length
            ? actions.length
            : index + _itemsPerRow,
      ));
    }

    return Container(
      margin: EdgeInsets.only(top: 20.0, left: 20.0, right: 20.0),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18.0),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 18,
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 30.0),
          for (final row in rows) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: row
                  .map(
                    (action) => SizedBox(
                      width: MediaQuery.of(context).size.width * 0.20,
                      child: _buildActionTile(action),
                    ),
                  )
                  .toList(),
            ),
            if (row != rows.last) const SizedBox(height: 30.0),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredActions = _filteredActions();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        title: Container(
          width: 800,
          margin: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 0.0),
          padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 0.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25.0),
          ),
          child: TextField(
            controller: searchController,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontSize: 17),
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search features',
              suffixIcon: searchController.text.isEmpty
                  ? const Icon(Icons.search)
                  : GestureDetector(
                      onTap: () {
                        searchController.clear();
                        _updateSearch('');
                      },
                      child: const Icon(Icons.close),
                    ),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            ),
            onChanged: _updateSearch,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildSection(
              'Accounting Actions',
              filteredActions
                  .where((action) => action.section == 'Accounting Actions')
                  .toList(),
            ),
            _buildSection(
              'Quick Actions',
              filteredActions
                  .where((action) => action.section == 'Quick Actions')
                  .toList(),
            ),
            _buildSection(
              'Voucher Types',
              filteredActions
                  .where((action) => action.section == 'Voucher Types')
                  .toList(),
            ),

            //   Expanded(
            //     child: filteredItems.isEmpty
            //         ? Center(
            //             child: Column(
            //               mainAxisAlignment: MainAxisAlignment.center,
            //               children: [
            //                 Icon(
            //                   Icons.search_off,
            //                   size: 64,
            //                   color: Colors.grey[300],
            //                 ),
            //                 const SizedBox(height: 16),
            //                 Text(
            //                   searchController.text.isEmpty
            //                       ? 'Start typing to search'
            //                       : 'No results found',
            //                   style: TextStyle(
            //                     color:Theme.of(context).textTheme.bodySmall?.color,
            //                     fontSize: 16,
            //                   ),
            //                 ),
            //               ],
            //             ),
            //           )
            //         : ListView.builder(
            //             padding: const EdgeInsets.symmetric(horizontal: 16),
            //             itemCount: filteredItems.length,
            //             itemBuilder: (context, index) {
            //               final item = filteredItems[index];
            //               return Container(
            //                 margin: const EdgeInsets.only(bottom: 12),
            //                 decoration: BoxDecoration(
            //                            color: Theme.of(context).scaffoldBackgroundColor,

            //                   borderRadius: BorderRadius.circular(0),
            //                   border: Border(
            //                     bottom: BorderSide(
            //                       color: const Color.fromARGB(255, 90, 90, 90),
            //                       width: 0.5,
            //                     ),
            //                   ),
            //                   boxShadow: [
            //                     BoxShadow(
            //                       color: Colors.grey.withAlpha(25),
            //                       blurRadius: 4,
            //                       spreadRadius: 1,
            //                     ),
            //                   ],
            //                 ),
            //                 child: ListTile(
            //                   title: Text(
            //                     item['name'],
            //                     style: Theme.of(context)
            //                         .textTheme
            //                         .titleMedium
            //                        ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)
            //                   ),
            //                   trailing: const Icon(
            //                     Icons.arrow_forward_ios,
            //                     color: Theme.of(context).IconTheme?.color?.copyWith(alpha: 150),
            //                     size: 16,
            //                   ),
            //                   onTap: () {
            //                     Navigator.pop(context);
            //                     widget.onNavigate(item['name']);
            //                   },
            //                 ),
            //               );
            //             },
            //           ),
            //   ),
          ],
        ),
      ),
    );
  }
}

class _SearchAction {
  final String section;
  final String name;
  final IconData icon;
  final VoidCallback onTap;

  const _SearchAction({
    required this.section,
    required this.name,
    required this.icon,
    required this.onTap,
  });
}

class _HoveringBlueGradientNewTag extends StatefulWidget {
  const _HoveringBlueGradientNewTag({Key? key}) : super(key: key);

  @override
  State<_HoveringBlueGradientNewTag> createState() =>
      _HoveringBlueGradientNewTagState();
}

class _HoveringBlueGradientNewTagState
    extends State<_HoveringBlueGradientNewTag>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _translateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _translateAnimation = Tween<double>(begin: 0.0, end: -2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _translateAnimation.value),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor.withAlpha(100),
                  Theme.of(context).colorScheme.secondary
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10.0),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.secondary.withAlpha(100),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'NEW',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
        );
      },
    );
  }
}
