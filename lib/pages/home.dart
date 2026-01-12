import 'package:e_akshar/pages/salary.dart';
import 'package:flutter/material.dart';
import 'package:e_akshar/pages/billing.dart';
import 'package:e_akshar/backups/reports_fld.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/pages/agencies.dart';
import 'package:e_akshar/pages/client.dart';
import 'package:e_akshar/pages/inventory.dart';
import 'package:e_akshar/pages/notification.dart';
import 'package:e_akshar/pages/portfolio.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          color: const Color(0xFFf9fdff),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    margin: const EdgeInsets.only(
                        top: 40.0, right: 5.0, left: 10.0),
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
                                    const ProfileDrawer(),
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
                          child: const Icon(
                            Icons.account_circle_rounded,
                            color: Color(0xFF1A2D90),
                            size: 40.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 40.0, right: 10.0),
                    child: Text(
                      'Akshar Enterprise',
                      style: AppWidget.boldTextFieldStyle(),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    margin: const EdgeInsets.only(top: 40.0, left: 10.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.search,
                      color: Color(0xFF4F5056),
                      size: 28.0,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    margin: const EdgeInsets.only(top: 40.0, right: 20.0),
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
                                Iconsax.notification,
                                color: Color(0xFF4F5056),
                                size: 26.0,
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
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                // 2. Place your grid of icons inside it
                child: Column(
                  children: [
                    // First Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // 3. The icon and text, now without their own Material background
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Reports(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.calendar_1,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Reports",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),

                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Clients(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.profile_2user,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Clients",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Portfolio(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.briefcase,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Portfolio",
                                style: AppWidget.subTextFieldStyle(),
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
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.money_recive,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Txns",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20), // Spacer between rows
                    // Second Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Inventory(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.box,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Inventory",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const Agency()),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.buildings,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Agencies",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Billing(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.receipt_edit,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Billing",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const Salary()),
                            );
                          },
                          child: Column(
                            children: [
                              const Icon(
                                Iconsax.money_add,
                                color: Color.fromARGB(255, 141, 198, 251),
                                size: 30.0,
                              ),
                              Text(
                                "Salary",
                                style: AppWidget.subTextFieldStyle(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 0.0,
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
                                builder: (context) => const Billing()),
                          );
                        },
                        child: Container(
                          height: 140,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.white,
                            // optional: light shadow
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withAlpha(25),
                                blurRadius: 6,
                                spreadRadius: 3,
                              ),
                            ],
                            // optional: small background image bottom‑left
                            image: const DecorationImage(
                              image: AssetImage('assets/billing.png'),
                              alignment: Alignment.bottomLeft,
                              fit: BoxFit.none,
                              scale: 3, // change size
                              opacity: 0.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Title
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Text(
                                    'Billing',
                                    style: AppWidget.headerTextFieldStyle(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),

                              // Subtitle
                              Row(
                                children: [
                                  Text(
                                    'Generate, Download\nPrint',
                                    style: AppWidget.subTextFieldStyle(),
                                  ),
                                ],
                              ),
                              const Spacer(),

                              // Icon bottom‑right
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(
                                    Iconsax.receipt_edit,
                                    color: Color(0xFF8DC6FB),
                                    size: 40,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12), // space between the two
                    // Right inner card
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const Clients()),
                          );
                        },
                        child: Container(
                          height: 140,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.white,
                            // optional: light shadow
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withAlpha(25),
                                blurRadius: 6,
                                spreadRadius: 3,
                              ),
                            ],
                            // optional: small background image bottom‑left
                            image: const DecorationImage(
                              image: AssetImage('assets/clients.png'),
                              alignment: Alignment.bottomLeft,
                              fit: BoxFit.none,
                              scale: 3, // change size
                              opacity: 0.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Title
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Text(
                                    'Clients',
                                    style: AppWidget.headerTextFieldStyle(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),

                              // Subtitle
                              Row(
                                children: [
                                  Text(
                                    'Manage Acoounts,\nAdd',
                                    style: AppWidget.subTextFieldStyle(),
                                  ),
                                ],
                              ),
                              const Spacer(),

                              // Icon bottom‑right
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(
                                    Iconsax.profile_2user,
                                    color: Color(0xFF8DC6FB),
                                    size: 40,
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
              Container(
                // 1. Style the main background container
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // First Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 20.0),
                        // 3. The icon and text, now without their own Material background
                        Column(
                          children: [
                            Text(
                              "Next Invoice to be filled",
                              style: AppWidget.lightTextFieldStyle(),
                            ),
                          ],
                        ),
                        const SizedBox(width: 90.0),
                        Column(
                          children: [
                            Text("On", style: AppWidget.lightTextFieldStyle()),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 40.0),

                        // 3. The icon and text, now without their own Material background
                        const Column(
                          children: [
                            Icon(
                              Iconsax.receipt_2_1,
                              color: Color.fromARGB(255, 141, 198, 251),
                              size: 30.0,
                            ),
                          ],
                        ),
                        const SizedBox(width: 20.0),
                        Column(
                          children: [
                            Text(
                              "GSTR-3B",
                              style: AppWidget.boldTextFieldStyle(),
                            ),
                          ],
                        ),
                        const SizedBox(width: 65.0),
                        Column(
                          children: [
                            Text(
                              "20 Feb",
                              style: AppWidget.boldTextFieldStyle(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                // 1. Style the main background container
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 0.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 20.0),
                        Column(
                          children: [
                            GestureDetector(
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
                                  Text(
                                    "Recent Transactions",
                                    style: AppWidget.headerTextFieldStyle(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8DC6FB), Colors.white],
                    begin: Alignment.bottomRight,
                    end: Alignment.topLeft,
                  ),
                  border:
                      Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
                  borderRadius: BorderRadius.circular(30.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(51),
                      spreadRadius: 3.0,
                      blurRadius: 8.0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // First Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // 3. The icon and text, now without their own Material background
                        Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 0.0,
                                vertical: 0.0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10.0,
                                vertical: 6.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFF1A2D90),
                                  width: 1.0,
                                ),
                                borderRadius: BorderRadius.circular(25.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withAlpha(51),
                                    spreadRadius: 3.0,
                                    blurRadius: 8.0,
                                  ),
                                ],
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    FontAwesomeIcons.lightbulb,
                                    color: Color(0xFF1A2D90),
                                    size: 20.0,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12.0),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Keep your records up to date synced with the app for better efficiency",
                                style: AppWidget.subTextFieldStyle(),
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
