import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/pages/add_clients.dart';
import 'package:iconsax/iconsax.dart';

class Clients extends StatefulWidget {
  const Clients({super.key});

  @override
  State<Clients> createState() => _ClientsState();
}

enum RightPaneMode {
  empty,
  details,
  add,
}

class _ClientsState extends State<Clients> {
  String? selectedClientId;
  RightPaneMode rightPaneMode = RightPaneMode.empty;

  Widget _buildRightPaneContent() {
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _premiumEmptyState();
      case RightPaneMode.add:
        return Container(
          color: const Color(0xFFF8FAFF),
          child:
              // 🔥 FORM (scrollable)

              const AddClientsBody(),
        );

      case RightPaneMode.details:
        if (selectedClientId == null) return _premiumEmptyState();

        // 🔥 REAL CLIENT DATA FROM FIRESTORE
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('clients')
              .doc(selectedClientId!)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

            // Map Firestore data to ClientModel
            return ExtendedClientCard(
              client: ClientModel(
                businessName:
                    data['displayName'] ?? data['legalName'] ?? 'Unnamed',
                entityType: data['entityType'] ?? 'Unknown',
                industry: data['industry'] ?? 'N/A',
                contactPerson:
                    data['primaryContact'] ?? data['contactPerson'] ?? 'N/A',
                primaryEmail: data['primaryEmail'] ?? '',
                billingEmail: data['billingEmail'] ?? '',
                phone: data['phone'] ?? '',
                billingAddress: data['billingAddress'] ?? '',
                shippingAddress: data['shippingAddress'] ?? '',
                gstin: data['gstin'] ?? '',
                pan: data['pan'] ?? '',
                creditTerms: data['creditTerms'] ?? 'Net 30',
                openingBalance: (data['openingBalance'] ?? 0).toDouble(),
                balance: (data['balance'] ?? 0).toDouble(),
                accountNumber: data['accountNo'] ?? data['accountNumber'] ?? '',
              ),
            );
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Manage Clients", style: AppWidget.boldTextFieldStyle()),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 1024) {
            // DESKTOP: Split view (left list, right details)
            return Row(
              children: [
                // LEFT: Clients List (40% width)
                Container(
                  width: constraints.maxWidth * 0.4,
                  decoration: BoxDecoration(
                    color: Color(0xFFF5F7FA),
                    border: Border(
                      right: BorderSide(
                        color: Color(0xFF8DC6FB),
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('clients')
                              .where('isActive', isEqualTo: true)
                              .orderBy('displayName')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Text('Error: ${snapshot.error}');
                            }
                            if (!snapshot.hasData ||
                                snapshot.data!.docs.isEmpty) {
                              return Center(
                                  child: Text('No clients yet. Add one!'));
                            }
                            final clients = snapshot.data!.docs;
                            return ListView.builder(
                              itemCount: clients.length,
                              itemBuilder: (context, index) {
                                final client = clients[index];
                                final data =
                                    client.data() as Map<String, dynamic>;

                                final displayName =
                                    data['displayName']?.toString() ??
                                        'Unnamed Client';
                                final gstin =
                                    data['gstin']?.toString() ?? 'No GSTIN';
                                final selected = selectedClientId == client.id;

                                return Container(
                                    margin: const EdgeInsets.only(
                                        left: 16, right: 16, bottom: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(15),
                                      border: selected
                                          ? Border.all(
                                              color: const Color(0xFF8DC6FB),
                                              width: 2,
                                            )
                                          : Border.all(
                                              color: const Color.fromARGB(
                                                  255, 31, 31, 31),
                                              width: 0.5,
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                      title: Text(displayName,
                                          style: AppWidget
                                                  .settingsubTextFieldStyle()
                                              .copyWith(
                                                  color: Colors.black,
                                                  fontSize: 16)),
                                      subtitle: Text(gstin,
                                          style: AppWidget
                                                  .settingsubTextFieldStyle()
                                              .copyWith(
                                                  color: Colors.grey[600],
                                                  fontSize: 14)),
                                      onTap: () {
                                        setState(() {
                                          selectedClientId = client.id;
                                          rightPaneMode = RightPaneMode.details;
                                        });
                                      },
                                    ));
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _buildRightPaneContent(),
                  ),
                ),
                // Divider
                VerticalDivider(width: 1, color: Colors.grey),
              ],
            );
          } else {
            // MOBILE: Full list + FAB
            return _mobileListView();
          }
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 20, right: 10),
        child: FloatingActionButton(
          onPressed: () {
            if (MediaQuery.of(context).size.width > 1024) {
              // DESKTOP: Show in right pane
              setState(() {
                rightPaneMode = RightPaneMode.add;
                selectedClientId = null;
              });
            } else {
              // MOBILE: Navigate to full screen (your existing code)
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddClientsPage()),
              );
            }
          },
          backgroundColor: const Color(0xFF1A2D90),
          shape: const CircleBorder(),
          child: const Icon(Icons.add_outlined, color: Colors.white, size: 37),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Iconsax.profile_2user, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text("No client selected",
              style: TextStyle(fontSize: 20, color: Colors.grey)),
          SizedBox(height: 8),
          Text("Select a client from the list or add new one",
              style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _premiumEmptyState() {
    return Container(
      padding: EdgeInsets.all(40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Color(0xFFF8FAFF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.blue.withOpacity(0.1),
                    blurRadius: 40,
                    spreadRadius: 0),
              ],
            ),
            child: Column(
              children: [
                Icon(Iconsax.profile_2user, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text("No client selected",
                    style: TextStyle(fontSize: 20, color: Colors.grey)),
                SizedBox(height: 8),
                Text("Select a client from the list or add new one",
                    style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailItem(String label, String value) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500)),
          SizedBox(height: 4),
          Text(value,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // Widget _detailItem(String label, String value) {
  //   return Container(
  //     padding: EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: Colors.grey[50],
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: Colors.grey[200]!),
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       mainAxisAlignment: MainAxisAlignment.center,
  //       children: [
  //         Text(label,
  //             style: TextStyle(
  //                 fontSize: 12,
  //                 color: Colors.grey[600],
  //                 fontWeight: FontWeight.w500)),
  //         SizedBox(height: 4),
  //         Text(value,
  //             style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
  //       ],
  //     ),
  //   );
  // }

  Widget _mobileListView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('clients').snapshots(),
      builder: (context, snapshot) {
        return ListView.builder(
          itemCount: snapshot.data?.docs.length ?? 0,
          itemBuilder: (context, index) {
            final client = snapshot.data!.docs[index];
            return ListTile(
              leading: CircleAvatar(child: Text('C')),
              title: Text(client['displayName']),
              subtitle: Text(client['gstin']),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ExtendedClientCard(
                      client: ClientModel(
                        businessName: client['displayName'] ?? '',
                        entityType: client['entityType'] ?? '',
                        industry: client['industry'] ?? '',
                        contactPerson: client['primaryContact'] ?? '',
                        primaryEmail: client['primaryEmail'] ?? '',
                        billingEmail: client['billingEmail'] ?? '',
                        phone: client['phone'] ?? '',
                        billingAddress: client['billingAddress'] ?? '',
                        shippingAddress: client['shippingAddress'] ?? '',
                        gstin: client['gstin'] ?? '',
                        pan: client['pan'] ?? '',
                        creditTerms: client['creditTerms'] ?? '',
                        openingBalance:
                            (client['openingBalance'] ?? 0).toDouble(),
                        balance: (client['balance'] ?? 0).toDouble(),
                        accountNumber: client['accountNo'] ?? '',
                      ),
                    ),
                  )),
            );
          },
        );
      },
    );
  }

  // void _showAddClientDialog() {
  //   showDialog(context: context, builder: (context) => AddClientsPage());
  // }
}

// // Right panel for selected client
// class ClientDetails extends StatelessWidget {
//   final String clientId;
//   const ClientDetails({super.key, required this.clientId});

//   @override
//   Widget build(BuildContext context) {
//     return StreamBuilder<DocumentSnapshot>(
//       stream: FirebaseFirestore.instance
//           .collection('clients')
//           .doc(clientId)
//           .snapshots(),
//       builder: (context, snapshot) {
//         if (!snapshot.hasData) {
//           return Center(child: CircularProgressIndicator());
//         }

//         final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

//         return Padding(
//           padding: EdgeInsets.all(24),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   CircleAvatar(child: Text(data['displayName']?[0] ?? 'C')),
//                   SizedBox(width: 16),
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(data['displayName'] ?? '',
//                           style: TextStyle(
//                               fontSize: 24, fontWeight: FontWeight.bold)),
//                       Text(data['gstin'] ?? '',
//                           style: TextStyle(color: Colors.grey)),
//                     ],
//                   ),
//                 ],
//               ),
//               SizedBox(height: 24),
//               Expanded(child: Extended),
//               Row(
//                 children: [
//                   ElevatedButton.icon(
//                       icon: Icon(Icons.edit),
//                       label: Text('Edit'),
//                       onPressed: () {}),
//                   SizedBox(width: 12),
//                   ElevatedButton.icon(
//                       icon: Icon(Icons.delete),
//                       label: Text('Delete'),
//                       style:
//                           ElevatedButton.styleFrom(backgroundColor: Colors.red),
//                       onPressed: () {}),
//                 ],
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }

// }

// Simple model to hold client data
class ClientModel {
  final String businessName;
  final String entityType;
  final String industry;
  final String contactPerson;
  final String primaryEmail;
  final String billingEmail;
  final String phone;
  final String billingAddress;
  final String shippingAddress;
  final String gstin;
  final String pan;
  final String creditTerms;
  final double openingBalance;
  final double balance;
  final String accountNumber;

  ClientModel({
    required this.businessName,
    required this.entityType,
    required this.industry,
    required this.contactPerson,
    required this.primaryEmail,
    required this.billingEmail,
    required this.phone,
    required this.billingAddress,
    required this.shippingAddress,
    required this.gstin,
    required this.pan,
    required this.creditTerms,
    required this.openingBalance,
    required this.balance,
    required this.accountNumber,
  });
}

class ExtendedClientCard extends StatelessWidget {
  final ClientModel client;

  const ExtendedClientCard({super.key, required this.client});

    @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${client.businessName} - Ledger",
            style: AppWidget.boldTextFieldStyle()),
        backgroundColor: const Color.fromARGB(87, 255, 255, 255),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bills')
            .where('clientGstin', isEqualTo: client.gstin)
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final bills = snapshot.data!.docs;

          if (bills.isEmpty) {
            return Center(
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
            );
          }

          double runningBalance = client.openingBalance;

          return Column(
            children: [
              // Client Summary Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Account Summary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSummaryItem('Opening Balance',
                            '₹${client.openingBalance.toStringAsFixed(2)}'),
                        _buildSummaryItem('Current Balance',
                            '₹${client.balance.toStringAsFixed(2)}'),
                        _buildSummaryItem(
                            'Total Bills', bills.length.toString()),
                      ],
                    ),
                  ],
                ),
              ),

              // Transactions List
              Expanded(
                child: ListView.builder(
                  itemCount: bills.length,
                  itemBuilder: (context, index) {
                    final bill = bills[index];
                    final data = bill.data() as Map<String, dynamic>;

                    final billNo = data['billNo'] ?? '';
                    final date = data['date'] ?? 'N/A';
                    final total =
                        double.tryParse(data['grandTotal'] ?? '0') ?? 0.0;

                    // Update running balance (assuming all are debits for simplicity)
                    runningBalance += total;

                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          'Bill #$billNo',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          'Date: $date',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                            Text(
                              'Balance: ₹${runningBalance.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          // Could navigate to bill details
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Bill #$billNo tapped')),
                          );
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

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }


  // void _copyToClipboard(String text, String label) {
  //   // Add clipboard logic here
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     SnackBar(content: Text('$label copied!')),
  //   );
  // }
}

