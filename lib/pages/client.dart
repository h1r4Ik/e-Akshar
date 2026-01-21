import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/pages/add_clients.dart';
import 'package:iconsax/iconsax.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:open_file/open_file.dart';
import 'package:url_launcher/url_launcher.dart';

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
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';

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
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 20.0,
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10.0, vertical: 8.0),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8DC6FB), Colors.white],
                            begin: Alignment.bottomRight,
                            end: Alignment.topLeft,
                          ),
                          border: Border.all(
                              color: const Color(0xFF8DC6FB), width: 2.0),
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
                                        borderRadius:
                                            BorderRadius.circular(25.0),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Keep your client's ladger details upto date to manage transactions efficiently.",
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

                      // Search Field
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Search clients...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          onChanged: (value) {
                            setState(() {
                              searchQuery = value.toLowerCase();
                            });
                          },
                        ),
                      ),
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
                              return Container(
                                height: 200,
                                padding: const EdgeInsets.all(40),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Image(
                                          image: AssetImage(
                                            "assets/client_emp.png",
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
                            final allClients = snapshot.data!.docs;

                            // Filter clients based on search query
                            final clients = searchQuery.isEmpty
                                ? allClients
                                : allClients.where((client) {
                                    final data =
                                        client.data() as Map<String, dynamic>;
                                    final displayName =
                                        (data['displayName']?.toString() ?? '')
                                            .toLowerCase();
                                    final gstin =
                                        (data['gstin']?.toString() ?? '')
                                            .toLowerCase();
                                    final contactPerson =
                                        (data['primaryContact']?.toString() ??
                                                '')
                                            .toLowerCase();

                                    return displayName.contains(searchQuery) ||
                                        gstin.contains(searchQuery) ||
                                        contactPerson.contains(searchQuery);
                                  }).toList();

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

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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
    return Column(
      children: [
        // Search Field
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
                          "Keep your client's ladger details upto date to manage transactions efficiently.",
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

        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search clients...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              filled: false,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onChanged: (value) {
              setState(() {
                searchQuery = value.toLowerCase();
              });
            },
          ),
        ),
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
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Container(
                  height: 200,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image(
                            image: AssetImage(
                              "assets/client_emp.png",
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

                final allClients = snapshot.data!.docs;

              // Filter clients based on search query
              final clients = searchQuery.isEmpty
                  ? allClients
                  : allClients.where((client) {
                      final data = client.data() as Map<String, dynamic>;
                      final displayName =
                          (data['displayName']?.toString() ?? '').toLowerCase();
                      final gstin =
                          (data['gstin']?.toString() ?? '').toLowerCase();
                      final contactPerson =
                          (data['primaryContact']?.toString() ?? '')
                              .toLowerCase();

                      return displayName.contains(searchQuery) ||
                          gstin.contains(searchQuery) ||
                          contactPerson.contains(searchQuery);
                    }).toList();

              return ListView.builder(
                itemCount: clients.length,
                itemBuilder: (context, index) {
                  final client = clients[index];
                  final data = client.data() as Map<String, dynamic>;

                  final displayName =
                      data['displayName']?.toString() ?? 'Unnamed Client';
                  final gstin = data['gstin']?.toString() ?? 'No GSTIN';
                  final selected = selectedClientId == client.id;

                  return Container(
                      margin:
                          const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: selected
                            ? Border.all(
                                color: const Color(0xFF8DC6FB),
                                width: 2,
                              )
                            : Border.all(
                                color: const Color.fromARGB(255, 31, 31, 31),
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
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        title: Text(displayName,
                            style: AppWidget.settingsubTextFieldStyle()
                                .copyWith(color: Colors.black, fontSize: 16)),
                        subtitle: Text(gstin,
                            style: AppWidget.settingsubTextFieldStyle()
                                .copyWith(
                                    color: Colors.grey[600], fontSize: 14)),
                        onTap: () {
                          setState(() {
                            selectedClientId = client.id;
                            rightPaneMode = RightPaneMode.details;

                          });
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => _buildRightPaneContent(),
                              ),
                            );
                        },
                      ));
                },
              );
                          

         },
          ),
        ),
      ],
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

         

          double runningBalance = client.openingBalance;
          int PaidBills = 0;
          int pendingBills = 0;

          for (var bill in bills) {
            final data = bill.data() as Map<String, dynamic>;
            if (data['isPaid'] == true) {
              PaidBills++;
            } else {
              pendingBills++;
            }
          }

          return Column(
            children: [
              // Client Summary Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(
                    color:
                        const Color.fromARGB(255, 55, 55, 55).withOpacity(0.6),
                    width: 0.5,
                  ),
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
                        _buildSummaryItem('Paid Bills', PaidBills.toString()),
                        _buildSummaryItem(
                            'Pending Bills', pendingBills.toString()),
                      ],
                    ),
                  ],
                ),
              ),
               if (bills.isEmpty) ...[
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
               ]
            
          
          
                
            
               
               else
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
                    final isPaid = data['isPaid'] ?? false;

                    // Update running balance only for pending bills
                    if (!isPaid) {
                      runningBalance += total;
                    }

                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: const Color.fromARGB(255, 55, 55, 55)
                              .withOpacity(0.6),
                          width: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        title: Text(
                          'Bill #$billNo',
                          style: const TextStyle(
                            fontSize: 16,
                          ),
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
                        subtitle: Text(
                          'Date: $date',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        leading: GestureDetector(
                          onTap: () async {
                            final currentStatus = data['isPaid'] ?? false;
                            await FirebaseFirestore.instance
                                .collection('bills')
                                .doc(bill.id)
                                .update({'isPaid': !currentStatus});

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(currentStatus
                                    ? 'Marked as pending'
                                    : 'Marked as Paid'),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  data['isPaid'] == true
                                      ? Iconsax.tick_circle
                                      : Iconsax.clock,
                                  size: 30,
                                  color: data['isPaid'] == true
                                      ? Colors.green
                                      : Colors.blue),
                            ],
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${total.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: data['isPaid'] == true
                                    ? Colors.green
                                    : Colors.red,
                                decoration: data['isPaid'] == true
                                    ? TextDecoration.lineThrough
                                    : null,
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
