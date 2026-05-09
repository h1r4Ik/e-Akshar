import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/pages/notification.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:e_akshar/pages/scan_and_upload_pdf.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:e_akshar/widget/mobile_billing_page.dart';
import 'package:e_akshar/widget/mobile_account_page.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  void initState() {
    super.initState();
  }

  String _getInitials() {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? user?.email ?? 'Akshar Depo';
    if (name.contains('@')) name = name.split('@')[0];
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

  String _getInitials() {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? user?.email ?? 'Akshar Depo';
    if (name.contains('@')) name = name.split('@')[0];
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
    {'name': 'Billing', 'page': null, 'icon': Icons.receipt},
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
      case 'Billing':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MobileBillingPage()),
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
      case 'Scan Voucher':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ScanAndUploadPdf()),
        );
        break;

      case 'Recent Transactions':
        Navigator.push(
      case 'Recent Transactions':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const Transactions()),
        );
        break;
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 245, 245, 245),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  margin:
                      const EdgeInsets.only(top: 40.0, right: 5.0, left: 0.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: const Color.fromARGB(0, 255, 255, 255),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 40.0, right: 10.0),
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
                                color: const Color(0xFF1A2D90),
                                width: 1.0,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 18.0,
                              backgroundColor: Color.fromARGB(28, 26, 99, 144),
                              child: Text(
                                _getInitials(),
                                style: const TextStyle(
                                    color: Color(0xFF1A2D90),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15),
                              ),
                            ),
                          )),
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
                                color: const Color(0xFF1A2D90),
                                width: 1.0,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 18.0,
                              backgroundColor: Color.fromARGB(28, 26, 99, 144),
                              child: Text(
                                _getInitials(),
                                style: const TextStyle(
                                    color: Color(0xFF1A2D90),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15),
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 40.0, right: 50.0),
                  margin: const EdgeInsets.only(top: 40.0, right: 50.0),
                  child: Text(
                    'Akshar Depo',
                    style: AppWidget.boldTextFieldStyle(),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  margin: const EdgeInsets.only(top: 40.0, left: 10.0),
                  margin: const EdgeInsets.only(top: 40.0, left: 10.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: GestureDetector(
                    onTap: _openSearchDialog,
                    child: const Icon(
                      FontAwesomeIcons.magnifyingGlass,
                      color: Color.fromARGB(255, 0, 0, 0),
                      size: 18.0,
                      FontAwesomeIcons.magnifyingGlass,
                      color: Color.fromARGB(255, 0, 0, 0),
                      size: 18.0,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(right: 3, top: 3, bottom: 3),
                  margin:
                      const EdgeInsets.only(top: 40.0, right: 20.0, left: 0),
                  padding: const EdgeInsets.only(right: 3, top: 3, bottom: 3),
                  margin:
                      const EdgeInsets.only(top: 40.0, right: 20.0, left: 0),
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
                        child: const Column(
                          children: [
                            Icon(
                              FontAwesomeIcons.bell,
                              color: Color.fromARGB(255, 0, 0, 0),
                              size: 20.0,
                              FontAwesomeIcons.bell,
                              color: Color.fromARGB(255, 0, 0, 0),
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
              margin: const EdgeInsets.symmetric(horizontal: 30,vertical: 10),
              
              padding: const EdgeInsets.only(top: 20),

              margin: const EdgeInsets.symmetric(horizontal: 30,vertical: 10),
              
              padding: const EdgeInsets.only(top: 20),

              // 2. Place your grid of icons inside it
              child: Column(
               
               
                children: [
                  // First Row
  Row(
  Row(
                    children: [
                      Text(
                        "Accounting Vouchers",
                        style: AppWidget.subTextFieldStyle().copyWith(
                            fontSize: 16,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.0),
                 
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ScanAndUploadPdf(),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A2D90),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Iconsax.scan,
                                  color: Colors.white,
                                  size: 24.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Scan",
                                textAlign: TextAlign.center,
                                style: AppWidget.subTextFieldStyle()
                                    .copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A2D90),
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
                                style: AppWidget.subTextFieldStyle()
                                    .copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddVoucher(startWithPurchase: true),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A2D90),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Iconsax.wallet,
                                  color: Colors.white,
                                  size: 24.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Purchase",
                                textAlign: TextAlign.center,
                                style: AppWidget.subTextFieldStyle()
                                    .copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddVoucher(startWithReceipt: true),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A2D90),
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
                                "Receipt",
                                textAlign: TextAlign.center,
                                style: AppWidget.subTextFieldStyle()
                                    .copyWith(fontSize: 13),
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


             

        
              Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 20.0,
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
                              builder: (context) => const MobileBillingPage()),
                        );
                      },
                      child: Container(
                        height: 150,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.0),
                          borderRadius: BorderRadius.circular(25.0),
                          color: Colors.white,
                          // optional: light shadow

                          // optional: small background image bottom‑left
                          
                          
                        ),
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
                                  style: AppWidget.headerTextFieldStyle()
                                      .copyWith(fontSize: 18),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),

                            // Subtitle
                            Row(
                              children: [
                                Text(
                                  'Generate, Download\nPrint, Share',
                                  style: AppWidget.subTextFieldStyle(),
                                ),
                              ],
                            ),
                            const Spacer(),


                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Icon(
                                Icon(
                                  Iconsax.receipt_edit,
                                  color: Color(0xFF8DC6FB),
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

                  const SizedBox(width: 12), // space between the two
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
                                    builder: (context) => const AccountBook()),
                              );
                            },
                            child: Container(
                              height: 70,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(25.0),
                                borderRadius: BorderRadius.circular(25.0),
                                color: Colors.white,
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
                                        style: AppWidget.subTextFieldStyle()
                                            .copyWith(
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),

                                  // Icon bottom‑right
                                  const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Iconsax.book,
                                        color: Color(0xFF8DC6FB),
                                        size: 30,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12), // space between the two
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
                              height: 70,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(25.0),
                                borderRadius: BorderRadius.circular(25.0),
                                color: Colors.white,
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
                                        style: AppWidget.subTextFieldStyle()
                                            .copyWith(
                                          fontSize: 14,
                                        ),
                                      ),

                                      // Subtitle
                                    ],
                                  ),
                                  const Spacer(),

                                  // Icon bottom‑right
                                  const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Iconsax.profile_2user,
                                        color: Color(0xFF8DC6FB),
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
               Container(
              // 1. Style the main background container
              margin: const EdgeInsets.symmetric(
                horizontal: 0.0,
                vertical: 0.0,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25.0),
                borderRadius: BorderRadius.circular(25.0),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Container(
                          margin: EdgeInsets.only(left: 20, right: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 255, 255, 255),
                            borderRadius: BorderRadius.circular(25.0),
                            borderRadius: BorderRadius.circular(25.0),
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
                                    const Icon(
                                      Iconsax.coin,
                                      color: Color.fromARGB(255, 141, 198, 251),
                                      size: 20.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Recent Transactions",
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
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
                            color: const Color.fromARGB(255, 255, 255, 255),
                            borderRadius: BorderRadius.circular(15),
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
                                    const Icon(
                                      Iconsax.bill,
                                      color: Color.fromARGB(255, 141, 198, 251),
                                      size: 20.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Voucher Types",
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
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
                            color: const Color.fromARGB(255, 255, 255, 255),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SingleGroup(
                                    startWithAdd: true,
                                  ),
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
                                    const Icon(
                                      Iconsax.bag_2,
                                      color: Color.fromARGB(255, 141, 198, 251),
                                      size: 20.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Add Group",
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.only(left: 4, right: 20),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 255, 255, 255),
                            borderRadius: BorderRadius.circular(15),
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
                                    const Icon(
                                      Iconsax.profile_2user,
                                      color: Color.fromARGB(255, 141, 198, 251),
                                      size: 20.0,
                                    ),
                                    SizedBox(
                                      width: 5,
                                    ),
                                    Text(
                                      "Add Ledger",
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
                                      style: AppWidget.subTextFieldStyle()
                                          .copyWith(fontSize: 13),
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


               Container(
              // 1. Style the main background container
              margin: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 20.0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25.0),
                borderRadius: BorderRadius.circular(25.0),
              ),
              // 2. Place your grid of icons inside it
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        "Quick Actions",
                        style: AppWidget.subTextFieldStyle().copyWith(
                            fontSize: 15,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600),
                        style: AppWidget.subTextFieldStyle().copyWith(
                            fontSize: 15,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.0),
                  // First Row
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
                              builder: (context) => const SingleGroup(),
                              builder: (context) => const SingleGroup(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            const Icon(
                              Iconsax.chart,
                              Iconsax.chart,
                              color: Color.fromARGB(255, 141, 198, 251),
                              size: 32.0,
                              size: 32.0,
                            ),
                            SizedBox(
                              height: 8,
                            ),
                            Text(
                              "Groups",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 13),
                            ),
                            Text(
                              "Groups",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 13),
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
                              builder: (context) => const MultipleGroup(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            const Icon(
                              Iconsax.bag_2,
                              Iconsax.bag_2,
                              color: Color.fromARGB(255, 141, 198, 251),
                              size: 32.0,
                              size: 32.0,
                            ),
                            SizedBox(
                              height: 8,
                            ),
                            Text(
                              "Multiple",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Groups",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Multiple",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Groups",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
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
                                  const MultipleLedgerScreen(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            const Icon(
                              Iconsax.profile_2user,
                              Iconsax.profile_2user,
                              color: Color.fromARGB(255, 141, 198, 251),
                              size: 32.0,
                              size: 32.0,
                            ),
                            SizedBox(
                              height: 8,
                            ),
                            Text(
                              "Multiple",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Ledgers",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Multiple",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                            Text(
                              "Ledgers",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const Transactions(),
                              builder: (context) => const Transactions(),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            const Icon(
                              Iconsax.coin,
                              Iconsax.coin,
                              color: Color.fromARGB(255, 141, 198, 251),
                              size: 32.0,
                              size: 32.0,
                            ),
                            SizedBox(
                              height: 8,
                            ),
                            Text(
                              "Txns",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 13),
                            Text(
                              "Txns",
                              style: AppWidget.subTextFieldStyle()
                                  .copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),


           // Container(
            //   // 1. Style the main background container
            //   margin: const EdgeInsets.symmetric(
            //     horizontal: 20.0,
            //     vertical: 20.0,
            //   ),
            //   padding: const EdgeInsets.all(16.0),
            //   decoration: BoxDecoration(
            //     color: Colors.white,
            //     borderRadius: BorderRadius.circular(12.0),
            //     boxShadow: [
            //       BoxShadow(
            //         color: Colors.grey.withAlpha(25),
            //         spreadRadius: 3,
            //         blurRadius: 8,
            //       ),
            //     ],
            //   ),
            //   child: Column(
            //     children: [
            //       // First Row
            //       Row(
            //         mainAxisAlignment: MainAxisAlignment.start,
            //         children: [
            //           const SizedBox(width: 10.0, height: 20.0),
            //           // 3. The icon and text, now without their own Material background
            //           Column(
            //             children: [
            //               Text(
            //                 "Next Invoice to be filled",
            //                 style: AppWidget.lightTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 90.0),
            //           Column(
            //             children: [
            //               Text("On", style: AppWidget.lightTextFieldStyle()),
            //             ],
            //           ),
            //         ],
            //       ),
            //       Row(
            //         mainAxisAlignment: MainAxisAlignment.start,
            //         children: [
            //           const SizedBox(width: 10.0, height: 40.0),

            //           // 3. The icon and text, now without their own Material background
            //           const Column(
            //             children: [
            //               Icon(
            //                 Iconsax.receipt_2_1,
            //                 color: Color.fromARGB(255, 141, 198, 251),
            //                 size: 30.0,
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 20.0),
            //           Column(
            //             children: [
            //               Text(
            //                 "GSTR-3B",
            //                 style: AppWidget.boldTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 65.0),
            //           Column(
            //             children: [
            //               Text(
            //                 "20 Feb",
            //                 style: AppWidget.boldTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //         ],
            //       ),
            //     ],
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
          //         colors: [Color(0xFF8DC6FB), Colors.white],
          //         begin: Alignment.bottomRight,
          //         end: Alignment.topLeft,
          //       ),
          //       border: Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),


           // Container(
            //   // 1. Style the main background container
            //   margin: const EdgeInsets.symmetric(
            //     horizontal: 20.0,
            //     vertical: 20.0,
            //   ),
            //   padding: const EdgeInsets.all(16.0),
            //   decoration: BoxDecoration(
            //     color: Colors.white,
            //     borderRadius: BorderRadius.circular(12.0),
            //     boxShadow: [
            //       BoxShadow(
            //         color: Colors.grey.withAlpha(25),
            //         spreadRadius: 3,
            //         blurRadius: 8,
            //       ),
            //     ],
            //   ),
            //   child: Column(
            //     children: [
            //       // First Row
            //       Row(
            //         mainAxisAlignment: MainAxisAlignment.start,
            //         children: [
            //           const SizedBox(width: 10.0, height: 20.0),
            //           // 3. The icon and text, now without their own Material background
            //           Column(
            //             children: [
            //               Text(
            //                 "Next Invoice to be filled",
            //                 style: AppWidget.lightTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 90.0),
            //           Column(
            //             children: [
            //               Text("On", style: AppWidget.lightTextFieldStyle()),
            //             ],
            //           ),
            //         ],
            //       ),
            //       Row(
            //         mainAxisAlignment: MainAxisAlignment.start,
            //         children: [
            //           const SizedBox(width: 10.0, height: 40.0),

            //           // 3. The icon and text, now without their own Material background
            //           const Column(
            //             children: [
            //               Icon(
            //                 Iconsax.receipt_2_1,
            //                 color: Color.fromARGB(255, 141, 198, 251),
            //                 size: 30.0,
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 20.0),
            //           Column(
            //             children: [
            //               Text(
            //                 "GSTR-3B",
            //                 style: AppWidget.boldTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //           const SizedBox(width: 65.0),
            //           Column(
            //             children: [
            //               Text(
            //                 "20 Feb",
            //                 style: AppWidget.boldTextFieldStyle(),
            //               ),
            //             ],
            //           ),
            //         ],
            //       ),
            //     ],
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
          //         colors: [Color(0xFF8DC6FB), Colors.white],
          //         begin: Alignment.bottomRight,
          //         end: Alignment.topLeft,
          //       ),
          //       border: Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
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
          //                     style: AppWidget.subTextFieldStyle(),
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
          //             Expanded(
          //               child: Column(
          //                 crossAxisAlignment: CrossAxisAlignment.start,
          //                 children: [
          //                   Text(
          //                     "Keep your records up to date synced with the app for better efficiency",
          //                     style: AppWidget.subTextFieldStyle(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(
            Icons.arrow_back_ios,
            color: Color(0xFF4F5056),
            size: 24,
          ),
        ),
        title: Text(
          'Search',
          style: AppWidget.boldTextFieldStyle(),
        ),
      ),
      body: Column(
        children: [
          // Search field
          Container(
            margin: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search features',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide:
                      const BorderSide(color: Color.fromARGB(255, 92, 92, 92)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: const BorderSide(
                      color: Color.fromARGB(255, 94, 94, 94), width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: const BorderSide(
                      color: Color.fromARGB(255, 42, 42, 42), width: 2),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: _updateSearch,
            ),
          ),
          // Results list
          Expanded(
            child: filteredItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          searchController.text.isEmpty
                              ? 'Start typing to search'
                              : 'No results found',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(0),
                          border: Border(
                            bottom: BorderSide(
                              color: const Color.fromARGB(255, 90, 90, 90),
                              width: 0.5,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withAlpha(25),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ListTile(
                          title: Text(
                            item['name'],
                            style: AppWidget.settingTextFieldStyle().copyWith(
                                color: const Color.fromARGB(255, 32, 32, 32)),
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            color: Color(0xFF8DC6FB),
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onNavigate(item['name']);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
