import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/pages/add_bills.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:open_file/open_file.dart';
import 'package:url_launcher/url_launcher.dart';

class Billing extends StatefulWidget {
  const Billing({super.key});

  @override
  State<Billing> createState() => _BillingState();
}

class _BillingState extends State<Billing> {
  final _firestore = FirebaseFirestore.instance;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Billing", style: AppWidget.boldTextFieldStyle()),
      ),
      body: SingleChildScrollView(
        child: Container(
          color: const Color(0xFFf9fdff),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8DC6FB), Colors.white],
                    begin: Alignment.bottomRight,
                    end: Alignment.topLeft,
                  ),
                  border: Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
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
                                "Just enter the values like a form! The bill will get generated automatically",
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

              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Saved Bills", style: AppWidget.boldTextFieldStyle()),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 280,
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _firestore
                            .collection('bills')
                            .orderBy('createdAt', descending: true)
                            .limit(10) // show latest 10 bills
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return Container(
                              height: 200,
                              padding: const EdgeInsets.all(40),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: const Color(0xFF8DC6FB)),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Image(
                                        image: AssetImage(
                                          "assets/portf_emp.png",
                                        ),
                                        height: 250.0,
                                        width: 250.0,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }

                          final docs = snapshot.data!.docs;
                          return ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final bill =
                                  docs[index].data() as Map<String, dynamic>;
                              final billNo = bill['billNo'] ?? 'N/A';
                              final clientName =
                                  bill['clientName'] ?? 'Unknown';
                              final date = bill['date'] ?? 'N/A';
                              final grandTotal = bill['grandTotal'] ?? '0';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: const Color(0xFF8DC6FB),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withAlpha(30),
                                      blurRadius: 8,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  title: Text(
                                    "Bill #$billNo",
                                    style: AppWidget.headerTextFieldStyle(),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "$clientName",
                                        style: AppWidget.lightTextFieldStyle(),
                                      ),
                                      Text("$date"),
                                      
                                    ],
                                  ),
                                  trailing: Text(
                                    "₹ $grandTotal",
                                    style: AppWidget.headerTextFieldStyle(),
                                  ),
                                  onTap: () async {
                                    final pdfUrl = bill['pdfUrl'] ?? '';
                                    if (pdfUrl.isEmpty) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text("PDF not available"),
                                        ),
                                      );
                                      return;
                                    }

                                    // Open PDF from Firebase Storage
                                    await OpenFile.open(pdfUrl);
                                    await launchUrl(Uri.parse(pdfUrl));
                                  },
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 50.0,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddBills(),
                              ),
                            );
                          },
                          child: const Column(
                            children: [
                              Icon(
                                Icons.add_circle_rounded,
                                color: Color(0xFF1A2D90),
                                size: 60.0,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // bottom spacin
            ],
          ),
        ),
      ),
    );
  }
}
