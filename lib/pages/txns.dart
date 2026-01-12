import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class Transactions extends StatefulWidget {
  const Transactions({super.key});

  @override
  State<Transactions> createState() => _Transactionstate();
}

class _Transactionstate extends State<Transactions> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Transactions", style: AppWidget.boldTextFieldStyle()),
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
                                "All the transaction you've made at single place",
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
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 120.0,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                child: const Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image(
                          image: AssetImage("assets/portf_emp.png"),
                          height: 250.0,
                          width: 250.0,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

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
                            showDialog(
                              context: context,
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  title: const Text("Add Transactions"),
                                  content: const Text(
                                    "This function is under construction.",
                                  ),
                                  actions: [
                                    TextButton(
                                      child: const Text("OK"),
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                  ],
                                );
                              },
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
            ],
          ),
        ),
      ),
    );
  }
}
