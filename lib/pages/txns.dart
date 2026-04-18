import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:jumping_dot/jumping_dot.dart';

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
      body: FutureBuilder<List<QuerySnapshot>>(
        future: Future.wait([
          FirebaseFirestore.instance
              .collection('bills')
              .orderBy('date', descending: false)
              .get(),
          FirebaseFirestore.instance
              .collection('receipts')
              .orderBy('date', descending: false)
              .get(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return Center(
                child: JumpingDots(
              color: Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ));
          }

          final billsSnapshot = snapshot.data![0];
          final receiptsSnapshot = snapshot.data![1];

          final transactions = <Map<String, dynamic>>[];

          // Get client names map for efficiency
          final clientNames = <String, String>{};

          for (var doc in billsSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final gstin = data['clientGstin'] ?? '';
            if (!clientNames.containsKey(gstin)) {
              // For now, we'll use gstin as name, but ideally fetch client name
              clientNames[gstin] = gstin;
            }
            DateTime date;
            try {
              date = DateFormat('dd/MM/yyyy').parse(data['date'] ?? '');
            } catch (e) {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': gstin,
              'type': 'Bill',
              'date': date,
              'debit': double.tryParse(data['grandTotal'] ?? '0') ?? 0.0,
              'credit': 0.0,
              'description': 'Bill #${data['billNo'] ?? ''}',
            });
          }

          for (var doc in receiptsSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final gstin = data['clientGstin'] ?? '';
            if (!clientNames.containsKey(gstin)) {
              clientNames[gstin] = gstin;
            }
            DateTime date;
            if (data['date'] is Timestamp) {
              date = (data['date'] as Timestamp).toDate();
            } else if (data['date'] is String) {
              try {
                date = DateFormat('dd/MM/yyyy').parse(data['date']);
              } catch (e) {
                date = DateTime.now();
              }
            } else {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': gstin,
              'type': 'Receipt',
              'date': date,
              'debit': 0.0,
              'credit': data['amount'] ?? 0.0,
              'description': data['description'] ?? 'Receipt',
            });
          }

          transactions.sort((a, b) =>
              (a['date'] as DateTime).compareTo(b['date'] as DateTime));

          return Column(
            children: [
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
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
                                "All transactions across all clients in chronological order",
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
              if (transactions.isEmpty) ...[
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'No transactions found',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ] else
                Expanded(
                  child: ListView.builder(
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = transactions[index];
                      final isDebit = transaction['debit'] > 0;
                      final color =
                          Colors.white; // Could customize based on type
                      final borderColor =
                          isDebit ? Colors.red : const Color(0xFF1A2D90);
                      final amount = isDebit
                          ? transaction['debit']
                          : transaction['credit'];
                      final amountText = '₹${amount.toStringAsFixed(2)}';

                      return Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: borderColor,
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
                            transaction['description'],
                            style: AppWidget.headerTextFieldStyle(),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${transaction['client']} - ${transaction['type']}",
                                style: AppWidget.lightTextFieldStyle(),
                              ),
                              Text(DateFormat('dd/MM/yyyy')
                                  .format(transaction['date'])),
                            ],
                          ),
                          trailing: Text(
                            amountText,
                            style: AppWidget.headerTextFieldStyle().copyWith(
                              color: borderColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () {
                            // Could add navigation to client or bill details
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}




