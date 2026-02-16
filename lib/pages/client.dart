// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:e_akshar/widget/widget_support.dart';
// import 'package:e_akshar/pages/add_clients.dart';
// import 'package:iconsax/iconsax.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// import 'package:intl/intl.dart';
// import 'package:e_akshar/widget/snakebar.dart';

// enum PaymentFilter { all, due, completed }

// class Clients extends StatefulWidget {
//   const Clients({super.key});

//   @override
//   State<Clients> createState() => _ClientsState();
// }

// enum RightPaneMode {
//   empty,
//   details,
//   add,
// }

// class _ClientsState extends State<Clients> {
//   String? selectedClientId;
//   RightPaneMode rightPaneMode = RightPaneMode.empty;
//   TextEditingController searchController = TextEditingController();
//   String searchQuery = '';
//   PaymentFilter _selectedFilter = PaymentFilter.all;

//   Widget _buildRightPaneContent() {
//     switch (rightPaneMode) {
//       case RightPaneMode.empty:
//         return _premiumEmptyState();
//       case RightPaneMode.add:
//         return Container(
//           color: const Color(0xFFF8FAFF),
//           child:
//               // 🔥 FORM (scrollable)

//               const AddClientsBody(),
//         );

//       case RightPaneMode.details:
//         if (selectedClientId == null) return _premiumEmptyState();

//         // 🔥 REAL CLIENT DATA FROM FIRESTORE
//         return StreamBuilder<DocumentSnapshot>(
//           stream: FirebaseFirestore.instance
//               .collection('clients')
//               .doc(selectedClientId!)
//               .snapshots(),
//           builder: (context, snapshot) {
//             if (!snapshot.hasData) {
//               return const Center(child:  JumpingDots(
//                             color: Colors.grey,
// numberOfDots : 4,
//  innerPadding : 4,
//                               ));
//             }

//             final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

//             // Map Firestore data to ClientModel
//             return ExtendedClientCard(
//               client: ClientModel(
//                 businessName:
//                     data['displayName'] ?? data['legalName'] ?? 'Unnamed',
//                 entityType: data['entityType'] ?? 'Unknown',
//                 industry: data['industry'] ?? 'N/A',
//                 contactPerson:
//                     data['primaryContact'] ?? data['contactPerson'] ?? 'N/A',
//                 primaryEmail: data['primaryEmail'] ?? '',
//                 billingEmail: data['billingEmail'] ?? '',
//                 phone: data['phone'] ?? '',
//                 billingAddress: data['billingAddress'] ?? '',
//                 shippingAddress: data['shippingAddress'] ?? '',
//                 gstin: data['gstin'] ?? '',
//                 pan: data['pan'] ?? '',
//                 creditTerms: data['creditTerms'] ?? 'Net 30',
//                 openingBalance: (data['openingBalance'] ?? 0).toDouble(),
//                 balance: (data['balance'] ?? 0).toDouble(),
//                 accountNumber: data['accountNo'] ?? data['accountNumber'] ?? '',
//               ),
//             );
//           },
//         );
//     }
//   }

//   Future<void> _confirmDeleteClient(
//       BuildContext context, String clientId, String displayName) async {
//     final shouldDelete = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Delete client'),
//         content: Text('Are you sure you want to delete "$displayName"?'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(context, true),
//             child: const Text('Delete', style: TextStyle(color: Colors.red)),
//           ),
//         ],
//       ),
//     );

//     if (shouldDelete == true) {
//       await FirebaseFirestore.instance
//           .collection('clients')
//           .doc(clientId)
//           .delete(); // or update({'isActive': false});
//     }
//   }

//   void _showClientContextMenu(
//     BuildContext context,
//     Offset position,
//     String clientId,
//     String displayName,
//   ) async {
//     final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

//     await showMenu<String>(
//       context: context,
//       position: RelativeRect.fromLTRB(
//         position.dx,
//         position.dy,
//         overlay.size.width - position.dx,
//         overlay.size.height - position.dy,
//       ),
//       items: [
//         const PopupMenuItem(
//           value: 'delete',
//           child: Text('Delete client'),
//         ),
//       ],
//     ).then((selected) {
//       if (selected == 'delete') {
//         _confirmDeleteClient(context, clientId, displayName);
//       }
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("Manage Clients", style: AppWidget.boldTextFieldStyle()),
//       ),
//       body: LayoutBuilder(
//         builder: (context, constraints) {
//           if (constraints.maxWidth > 1024) {
//             // DESKTOP: Split view (left list, right details)
//             return Row(
//               children: [
//                 // LEFT: Clients List (40% width)
//                 Container(
//                   width: constraints.maxWidth * 0.4,
//                   decoration: BoxDecoration(
//                     color: Color(0xFFF5F7FA),
//                     border: Border(
//                       right: BorderSide(
//                         color: Color(0xFF8DC6FB),
//                         width: 2,
//                       ),
//                     ),
//                   ),
//                   child: Column(
//                     children: [
//                       Container(
//                         margin: const EdgeInsets.symmetric(
//                           horizontal: 20.0,
//                           vertical: 20.0,
//                         ),
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 10.0, vertical: 8.0),
//                         decoration: BoxDecoration(
//                           gradient: const LinearGradient(
//                             colors: [Color(0xFF8DC6FB), Colors.white],
//                             begin: Alignment.bottomRight,
//                             end: Alignment.topLeft,
//                           ),
//                           border: Border.all(
//                               color: const Color(0xFF8DC6FB), width: 2.0),
//                           borderRadius: BorderRadius.circular(30.0),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.grey.withAlpha(51),
//                               spreadRadius: 3.0,
//                               blurRadius: 8.0,
//                             ),
//                           ],
//                         ),
//                         child: Column(
//                           children: [
//                             // First Row
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.start,
//                               children: [
//                                 // 3. The icon and text, now without their own Material background
//                                 Column(
//                                   children: [
//                                     Container(
//                                       margin: const EdgeInsets.symmetric(
//                                         horizontal: 0.0,
//                                         vertical: 0.0,
//                                       ),
//                                       padding: const EdgeInsets.symmetric(
//                                         horizontal: 10.0,
//                                         vertical: 6.0,
//                                       ),
//                                       decoration: BoxDecoration(
//                                         color: Colors.white,
//                                         border: Border.all(
//                                           color: const Color(0xFF1A2D90),
//                                           width: 1.0,
//                                         ),
//                                         borderRadius:
//                                             BorderRadius.circular(25.0),
//                                         boxShadow: [
//                                           BoxShadow(
//                                             color: Colors.grey.withAlpha(51),
//                                             spreadRadius: 3.0,
//                                             blurRadius: 8.0,
//                                           ),
//                                         ],
//                                       ),
//                                       child: const Column(
//                                         children: [
//                                           Icon(
//                                             FontAwesomeIcons.lightbulb,
//                                             color: Color(0xFF1A2D90),
//                                             size: 20.0,
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                                 const SizedBox(width: 12.0),
//                                 Expanded(
//                                   child: Column(
//                                     crossAxisAlignment:
//                                         CrossAxisAlignment.start,
//                                     children: [
//                                       Text(
//                                         "Keep your client's ladger details upto date to manage transactions efficiently.",
//                                         style: AppWidget.subTextFieldStyle(),
//                                         softWrap: true,
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                       ),

//                       // Search Field
//                       Padding(
//                         padding: const EdgeInsets.all(16.0),
//                         child: TextField(
//                           controller: searchController,
//                           decoration: InputDecoration(
//                             hintText: 'Search clients...',
//                             prefixIcon: const Icon(Icons.search),
//                             border: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide.none,
//                             ),
//                             filled: true,
//                             fillColor: Colors.white,
//                             contentPadding: const EdgeInsets.symmetric(
//                                 horizontal: 16, vertical: 12),
//                           ),
//                           onChanged: (value) {
//                             setState(() {
//                               searchQuery = value.toLowerCase();
//                             });
//                           },
//                         ),
//                       ),
//                       // Filter Buttons
//                       Container(
//                         margin: const EdgeInsets.symmetric(
//                             horizontal: 16.0, vertical: 8.0),
//                         child: Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             ElevatedButton(
//                               onPressed: () => setState(
//                                   () => _selectedFilter = PaymentFilter.all),
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor:
//                                     _selectedFilter == PaymentFilter.all
//                                         ? const Color.fromARGB(255, 187, 187, 187)
//                                         : const Color.fromARGB(255, 255, 255, 255),
                                
//                               ),
//                               child: const Text('All'),
//                             ),
//                             const SizedBox(width: 10),
//                             ElevatedButton(
//                               onPressed: () => setState(
//                                   () => _selectedFilter = PaymentFilter.due),
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor:
//                                     _selectedFilter == PaymentFilter.due
//                                        ? const Color.fromARGB(255, 175, 175, 175)
//                                     : const Color.fromARGB(255, 255, 255, 255),
//                               ),
//                               child: const Text('Due Payments'),
//                             ),
//                             const SizedBox(width: 10),
//                             ElevatedButton(
//                               onPressed: () => setState(() =>
//                                   _selectedFilter = PaymentFilter.completed),
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor:
//                                     _selectedFilter == PaymentFilter.completed
//                                        ? const Color.fromARGB(255, 173, 173, 173)
//                                     : const Color.fromARGB(255, 255, 255, 255),
//                               ),
//                               child: const Text('Completed'),
//                             ),
//                           ],
//                         ),
//                       ),
//                       Expanded(
//                         child: StreamBuilder<QuerySnapshot>(
//                           stream: FirebaseFirestore.instance
//                               .collection('clients')
//                               .where('isActive', isEqualTo: true)
//                               .orderBy('displayName')
//                               .snapshots(),
//                           builder: (context, snapshot) {
//                             if (snapshot.hasError) {
//                               return Text('Error: ${snapshot.error}');
//                             }
//                             if (!snapshot.hasData ||
//                                 snapshot.data!.docs.isEmpty) {
//                               return Container(
//                                 height: 200,
//                                 padding: const EdgeInsets.all(40),
//                                 decoration: BoxDecoration(
//                                   color: Colors.white,
//                                   borderRadius: BorderRadius.circular(15),
//                                 ),
//                                 child: const Column(
//                                   mainAxisAlignment: MainAxisAlignment.center,
//                                   children: [
//                                     Row(
//                                       mainAxisAlignment:
//                                           MainAxisAlignment.center,
//                                       crossAxisAlignment:
//                                           CrossAxisAlignment.center,
//                                       children: [
//                                         Image(
//                                           image: AssetImage(
//                                             "assets/client_emp.png",
//                                           ),
//                                           height: 250.0,
//                                           width: 250.0,
//                                         ),
//                                       ],
//                                     ),
//                                   ],
//                                 ),
//                               );
//                             }
//                             final allClients = snapshot.data!.docs;

//                             // Filter clients based on search query
//                             var clients = searchQuery.isEmpty
//                                 ? allClients
//                                 : allClients.where((client) {
//                                     final data =
//                                         client.data() as Map<String, dynamic>;
//                                     final displayName =
//                                         (data['displayName']?.toString() ?? '')
//                                             .toLowerCase();
//                                     final gstin =
//                                         (data['gstin']?.toString() ?? '')
//                                             .toLowerCase();
//                                     final contactPerson =
//                                         (data['primaryContact']?.toString() ??
//                                                 '')
//                                             .toLowerCase();

//                                     return displayName.contains(searchQuery) ||
//                                         gstin.contains(searchQuery) ||
//                                         contactPerson.contains(searchQuery);
//                                   }).toList();

//                             // Filter based on payment status
//                             if (_selectedFilter != PaymentFilter.all) {
//                               clients = clients.where((client) {
//                                 final data =
//                                     client.data() as Map<String, dynamic>;
//                                 final balance =
//                                     (data['balance'] ?? 0).toDouble();
//                                 return _selectedFilter == PaymentFilter.due
//                                     ? balance > 0
//                                     : balance <= 0;
//                               }).toList();
//                             }

//                             return ListView.builder(
//                               itemCount: clients.length,
//                               itemBuilder: (context, index) {
//                                 final client = clients[index];
//                                 final data =
//                                     client.data() as Map<String, dynamic>;

//                                 final displayName =
//                                     data['displayName']?.toString() ??
//                                         'Unnamed Client';
//                                 final gstin =
//                                     data['gstin']?.toString() ?? 'No GSTIN';
//                                 final balance =
//                                     (data['balance'] ?? 0).toDouble();
//                                 final selected = selectedClientId == client.id;
//                                 return GestureDetector(
//                                     behavior: HitTestBehavior.opaque,
//                                     onTap: () {
//                                       setState(() {
//                                         selectedClientId = client.id;
//                                         rightPaneMode = RightPaneMode.details;
//                                       });
//                                     },
//                                     onSecondaryTapDown: (details) {
//                                       // Right click: select this client
//                                       setState(() {
//                                         selectedClientId = client.id;
//                                         rightPaneMode = RightPaneMode.details;
//                                       });

//                                       // Optional: show a small context menu near cursor
//                                       _showClientContextMenu(
//                                           context,
//                                           details.globalPosition,
//                                           client.id,
//                                           displayName);
//                                     },
//                                     child: Container(
//                                         margin: const EdgeInsets.only(
//                                             left: 16, right: 16, bottom: 8),
//                                         decoration: BoxDecoration(
//                                           color: Colors.white,
//                                           borderRadius:
//                                               BorderRadius.circular(15),
//                                           border: selected
//                                               ? Border.all(
//                                                   color:
//                                                       const Color(0xFF8DC6FB),
//                                                   width: 2,
//                                                 )
//                                               : Border.all(
//                                                   color: const Color.fromARGB(
//                                                       255, 31, 31, 31),
//                                                   width: 0.5,
//                                                 ),
//                                           boxShadow: [
//                                             BoxShadow(
//                                               color: Colors.grey.withAlpha(30),
//                                               blurRadius: 8,
//                                               spreadRadius: 5,
//                                             ),
//                                           ],
//                                         ),
//                                         child: ListTile(
//                                           contentPadding:
//                                               const EdgeInsets.symmetric(
//                                                   horizontal: 16, vertical: 8),
//                                           title: Text(displayName,
//                                               style: AppWidget
//                                                       .settingsubTextFieldStyle()
//                                                   .copyWith(
//                                                       color: Colors.black,
//                                                       fontSize: 16)),
//                                           subtitle: Column(
//                                             crossAxisAlignment:
//                                                 CrossAxisAlignment.start,
//                                             children: [
//                                               Text(gstin,
//                                                   style: AppWidget
//                                                           .settingsubTextFieldStyle()
//                                                       .copyWith(
//                                                           color:
//                                                               Colors.grey[600],
//                                                           fontSize: 14)),
//                                                 if (balance > 0)
//                                               Text(
//                                                   'Balance: ₹${balance.toStringAsFixed(2)}',
//                                                   style: TextStyle(
//                                                       color: Colors.red,
//                                                       fontSize: 12)),
//                                             ],
//                                           ),
//                                         )));
//                               },
//                             );
//                           },
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),

//                 Expanded(
//                   child: AnimatedSwitcher(
//                     duration: const Duration(milliseconds: 300),
//                     child: _buildRightPaneContent(),
//                   ),
//                 ),
//                 // Divider
//                 VerticalDivider(width: 1, color: Colors.grey),
//               ],
//             );
//           } else {
//             // MOBILE: Full list + FAB
//             return _mobileListView();
//           }
//         },
//       ),
//       floatingActionButton: Padding(
//         padding: const EdgeInsets.only(bottom: 20, right: 10),
//         child: FloatingActionButton(
//           onPressed: () {
//             if (MediaQuery.of(context).size.width > 1024) {
//               // DESKTOP: Show in right pane
//               setState(() {
//                 rightPaneMode = RightPaneMode.add;
//                 selectedClientId = null;
//               });
//             } else {
//               // MOBILE: Navigate to full screen (your existing code)
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const AddClientsPage()),
//               );
//             }
//           },
//           backgroundColor: const Color(0xFF1A2D90),
//           shape: const CircleBorder(),
//           child: const Icon(Icons.add_outlined, color: Colors.white, size: 37),
//         ),
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     searchController.dispose();
//     super.dispose();
//   }

//   Widget _emptyState() {
//     return Container(
//       padding: EdgeInsets.all(40),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Iconsax.profile_2user, size: 80, color: Colors.grey),
//           SizedBox(height: 16),
//           Text("No client selected",
//               style: TextStyle(fontSize: 20, color: Colors.grey)),
//           SizedBox(height: 8),
//           Text("Select a client from the list or add new one",
//               style: TextStyle(color: Colors.grey[600])),
//         ],
//       ),
//     );
//   }

//   Widget _premiumEmptyState() {
//     return Container(
//       padding: EdgeInsets.all(40),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [Colors.white, Color(0xFFF8FAFF)],
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//         ),
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Container(
//             padding: EdgeInsets.all(32),
//             child: Column(
//               children: [
//                 Icon(Iconsax.profile_2user, size: 80, color: Colors.grey),
//                 SizedBox(height: 16),
//                 Text("No client selected",
//                     style: TextStyle(fontSize: 20, color: Colors.grey)),
//                 SizedBox(height: 8),
//                 Text("Select a client from the list or add new one",
//                     style: TextStyle(color: Colors.grey[600])),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _detailItem(String label, String value) {
//     return Container(
//       padding: EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.grey[50],
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.grey[200]!),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Text(label,
//               style: TextStyle(
//                   fontSize: 12,
//                   color: Colors.grey[600],
//                   fontWeight: FontWeight.w500)),
//           SizedBox(height: 4),
//           Text(value,
//               style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//         ],
//       ),
//     );
//   }

//   // Widget _detailItem(String label, String value) {
//   //   return Container(
//   //     padding: EdgeInsets.all(16),
//   //     decoration: BoxDecoration(
//   //       color: Colors.grey[50],
//   //       borderRadius: BorderRadius.circular(12),
//   //       border: Border.all(color: Colors.grey[200]!),
//   //     ),
//   //     child: Column(
//   //       crossAxisAlignment: CrossAxisAlignment.start,
//   //       mainAxisAlignment: MainAxisAlignment.center,
//   //       children: [
//   //         Text(label,
//   //             style: TextStyle(
//   //                 fontSize: 12,
//   //                 color: Colors.grey[600],
//   //                 fontWeight: FontWeight.w500)),
//   //         SizedBox(height: 4),
//   //         Text(value,
//   //             style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//   //       ],
//   //     ),
//   //   );
//   // }

//   Widget _mobileListView() {
//     return Column(
//       children: [
//         // Search Field
//         Container(
//           margin: const EdgeInsets.symmetric(
//             horizontal: 20.0,
//             vertical: 20.0,
//           ),
//           padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
//           decoration: BoxDecoration(
//             gradient: const LinearGradient(
//               colors: [Color(0xFF8DC6FB), Colors.white],
//               begin: Alignment.bottomRight,
//               end: Alignment.topLeft,
//             ),
//             border: Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
//             borderRadius: BorderRadius.circular(30.0),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.grey.withAlpha(51),
//                 spreadRadius: 3.0,
//                 blurRadius: 8.0,
//               ),
//             ],
//           ),
//           child: Column(
//             children: [
//               // First Row
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.start,
//                 children: [
//                   // 3. The icon and text, now without their own Material background
//                   Column(
//                     children: [
//                       Container(
//                         margin: const EdgeInsets.symmetric(
//                           horizontal: 0.0,
//                           vertical: 0.0,
//                         ),
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 10.0,
//                           vertical: 6.0,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           border: Border.all(
//                             color: const Color(0xFF1A2D90),
//                             width: 1.0,
//                           ),
//                           borderRadius: BorderRadius.circular(25.0),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.grey.withAlpha(51),
//                               spreadRadius: 3.0,
//                               blurRadius: 8.0,
//                             ),
//                           ],
//                         ),
//                         child: const Column(
//                           children: [
//                             Icon(
//                               FontAwesomeIcons.lightbulb,
//                               color: Color(0xFF1A2D90),
//                               size: 20.0,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(width: 12.0),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           "Keep your client's ladger details upto date to manage transactions efficiently.",
//                           style: AppWidget.subTextFieldStyle(),
//                           softWrap: true,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),

//         Padding(
//           padding: const EdgeInsets.all(16.0),
//           child: TextField(
//             controller: searchController,
//             decoration: InputDecoration(
//               hintText: 'Search clients...',
//               prefixIcon: const Icon(Icons.search),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(30),
//                 borderSide: BorderSide.none,
//               ),
//               filled: false,
//               fillColor: Colors.white,
//               contentPadding:
//                   const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             ),
//             onChanged: (value) {
//               setState(() {
//                 searchQuery = value.toLowerCase();
//               });
//             },
//           ),
//         ),
//         Expanded(
//           child: StreamBuilder<QuerySnapshot>(
//             stream: FirebaseFirestore.instance
//                 .collection('clients')
//                 .where('isActive', isEqualTo: true)
//                 .orderBy('displayName')
//                 .snapshots(),
//             builder: (context, snapshot) {
//               if (snapshot.hasError) {
//                 return Text('Error: ${snapshot.error}');
//               }
//               if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                 return Container(
//                   height: 200,
//                   padding: const EdgeInsets.all(40),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(15),
//                   ),
//                   child: const Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         crossAxisAlignment: CrossAxisAlignment.center,
//                         children: [
//                           Image(
//                             image: AssetImage(
//                               "assets/client_emp.png",
//                             ),
//                             height: 250.0,
//                             width: 250.0,
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 );
//               }

//               final allClients = snapshot.data!.docs;

//               // Filter clients based on search query
//               final clients = searchQuery.isEmpty
//                   ? allClients
//                   : allClients.where((client) {
//                       final data = client.data() as Map<String, dynamic>;
//                       final displayName =
//                           (data['displayName']?.toString() ?? '').toLowerCase();
//                       final gstin =
//                           (data['gstin']?.toString() ?? '').toLowerCase();
//                       final contactPerson =
//                           (data['primaryContact']?.toString() ?? '')
//                               .toLowerCase();

//                       return displayName.contains(searchQuery) ||
//                           gstin.contains(searchQuery) ||
//                           contactPerson.contains(searchQuery);
//                     }).toList();

//               return ListView.builder(
//                 itemCount: clients.length,
//                 itemBuilder: (context, index) {
//                   final client = clients[index];
//                   final data = client.data() as Map<String, dynamic>;

//                   final displayName =
//                       data['displayName']?.toString() ?? 'Unnamed Client';
//                   final gstin = data['gstin']?.toString() ?? 'No GSTIN';
//                   final selected = selectedClientId == client.id;

//                   return Container(
//                       margin:
//                           const EdgeInsets.only(left: 16, right: 16, bottom: 8),
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(15),
//                         border: selected
//                             ? Border.all(
//                                 color: const Color(0xFF8DC6FB),
//                                 width: 2,
//                               )
//                             : Border.all(
//                                 color: const Color.fromARGB(255, 31, 31, 31),
//                                 width: 0.5,
//                               ),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.grey.withAlpha(30),
//                             blurRadius: 8,
//                             spreadRadius: 5,
//                           ),
//                         ],
//                       ),
//                       child: ListTile(
//                         contentPadding: const EdgeInsets.symmetric(
//                             horizontal: 16, vertical: 8),
//                         title: Text(displayName,
//                             style: AppWidget.settingsubTextFieldStyle()
//                                 .copyWith(color: Colors.black, fontSize: 16)),
//                         subtitle: Text(gstin,
//                             style: AppWidget.settingsubTextFieldStyle()
//                                 .copyWith(
//                                     color: Colors.grey[600], fontSize: 14)),
//                         onLongPress: () {
//                           _confirmDeleteClient(context, client.id, displayName);
//                         },
//                         onTap: () {
//                           setState(() {
//                             selectedClientId = client.id;
//                             rightPaneMode = RightPaneMode.details;
//                           });
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) => _buildRightPaneContent(),
//                             ),
//                           );
//                         },
//                       ));
//                 },
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   // void _showAddClientDialog() {
//   //   showDialog(context: context, builder: (context) => AddClientsPage());
//   // }
// }

// // // Right panel for selected client
// // class ClientDetails extends StatelessWidget {
// //   final String clientId;
// //   const ClientDetails({super.key, required this.clientId});

// //   @override
// //   Widget build(BuildContext context) {
// //     return StreamBuilder<DocumentSnapshot>(
// //       stream: FirebaseFirestore.instance
// //           .collection('clients')
// //           .doc(clientId)
// //           .snapshots(),
// //       builder: (context, snapshot) {
// //         if (!snapshot.hasData) {
// //           return Center(child:  JumpingDots(
//                             color: Colors.grey,
// numberOfDots : 4,
//  innerPadding : 4,
//                               ));
// //         }

// //         final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

// //         return Padding(
// //           padding: EdgeInsets.all(24),
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               Row(
// //                 children: [
// //                   CircleAvatar(child: Text(data['displayName']?[0] ?? 'C')),
// //                   SizedBox(width: 16),
// //                   Column(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Text(data['displayName'] ?? '',
// //                           style: TextStyle(
// //                               fontSize: 24, fontWeight: FontWeight.bold)),
// //                       Text(data['gstin'] ?? '',
// //                           style: TextStyle(color: Colors.grey)),
// //                     ],
// //                   ),
// //                 ],
// //               ),
// //               SizedBox(height: 24),
// //               Expanded(child: Extended),
// //               Row(
// //                 children: [
// //                   ElevatedButton.icon(
// //                       icon: Icon(Icons.edit),
// //                       label: Text('Edit'),
// //                       onPressed: () {}),
// //                   SizedBox(width: 12),
// //                   ElevatedButton.icon(
// //                       icon: Icon(Icons.delete),
// //                       label: Text('Delete'),
// //                       style:
// //                           ElevatedButton.styleFrom(backgroundColor: Colors.red),
// //                       onPressed: () {}),
// //                 ],
// //               ),
// //             ],
// //           ),
// //         );
// //       },
// //     );
// //   }

// // }

// // Simple model to hold client data
// class ClientModel {
//   final String businessName;
//   final String entityType;
//   final String industry;
//   final String contactPerson;
//   final String primaryEmail;
//   final String billingEmail;
//   final String phone;
//   final String billingAddress;
//   final String shippingAddress;
//   final String gstin;
//   final String pan;
//   final String creditTerms;
//   final double openingBalance;
//   final double balance;
//   final String accountNumber;

//   ClientModel({
//     required this.businessName,
//     required this.entityType,
//     required this.industry,
//     required this.contactPerson,
//     required this.primaryEmail,
//     required this.billingEmail,
//     required this.phone,
//     required this.billingAddress,
//     required this.shippingAddress,
//     required this.gstin,
//     required this.pan,
//     required this.creditTerms,
//     required this.openingBalance,
//     required this.balance,
//     required this.accountNumber,
//   });
// }

// class ExtendedClientCard extends StatefulWidget {
//   final ClientModel client;

//   const ExtendedClientCard({super.key, required this.client});

//   @override
//   State<ExtendedClientCard> createState() => _ExtendedClientCardState();
// }

// class _ExtendedClientCardState extends State<ExtendedClientCard> {
//   Future<void> _addPayment() async {
//     final amountController = TextEditingController();
//     final descriptionController = TextEditingController();
//     final dateController = TextEditingController();
//     DateTime selectedDate = DateTime.now();

//     await showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Add Payment'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             TextField(
//               controller: amountController,
//               decoration: const InputDecoration(labelText: 'Amount'),
//               keyboardType: TextInputType.number,
//             ),
//             TextField(
//               controller: descriptionController,
//               decoration: const InputDecoration(labelText: 'Description'),
//             ),
//             TextField(
//               controller: dateController,
//               decoration: const InputDecoration(labelText: 'Date'),
//               readOnly: true,
//               onTap: () async {
//                 final picked = await showDatePicker(
//                   context: context,
//                   initialDate: selectedDate,
//                   firstDate: DateTime(2000),
//                   lastDate: DateTime.now(),
//                 );
//                 if (picked != null) {
//                   selectedDate = picked;
//                   dateController.text = picked.toIso8601String().split('T')[0];
//                 }
//               },
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () async {
//               final amount = double.tryParse(amountController.text) ?? 0;
//               if (amount > 0) {
//                 await FirebaseFirestore.instance.collection('payments').add({
//                   'clientGstin': widget.client.gstin,
//                   'amount': amount,
//                   'description': descriptionController.text,
//                   'date': selectedDate,
//                   'createdAt': FieldValue.serverTimestamp(),
//                 });

//                 // Update client's balance
//                 final clientQuery = await FirebaseFirestore.instance
//                     .collection('clients')
//                     .where('gstin', isEqualTo: widget.client.gstin)
//                     .get();
//                 if (clientQuery.docs.isNotEmpty) {
//                   final clientDoc = clientQuery.docs.first;
//                   final currentBalance = (clientDoc['balance'] ?? 0).toDouble();
//                   await clientDoc.reference.update({
//                     'balance': currentBalance - amount,
//                   });
//                 }

//                 Navigator.pop(context);
//                 CustomSnackBar.show(
//         context,
//         message: 'Payment Addded suceessfully',
//         type: SnackBarType.success
//       );
//       return;
    
//               }
//             },
//             child: const Text('Add'),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("${widget.client.businessName} - Ledger",
//             style: AppWidget.boldTextFieldStyle()),
//         backgroundColor: const Color.fromARGB(87, 255, 255, 255),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.add),
//             onPressed: _addPayment,
//             tooltip: 'Add Payment',
//           ),
//         ],
//       ),
//       body: FutureBuilder<List<QuerySnapshot>>(
//         future: Future.wait([
//           FirebaseFirestore.instance
//               .collection('bills')
//               .where('clientGstin', isEqualTo: widget.client.gstin)
//               .orderBy('date', descending: false)
//               .get(),
//           FirebaseFirestore.instance
//               .collection('payments')
//               .where('clientGstin', isEqualTo: widget.client.gstin)
//               .orderBy('date', descending: false)
//               .get(),
//         ]),
//         builder: (context, snapshot) {
//           if (snapshot.hasError) {
//             return Center(child: Text('Error: ${snapshot.error}'));
//           }

//           if (!snapshot.hasData) {
//             return const Center(child:  JumpingDots(
//                             color: Colors.grey,
// numberOfDots : 4,
//  innerPadding : 4,
//                               ));
//           }

//           final billsSnapshot = snapshot.data![0];
//           final paymentsSnapshot = snapshot.data![1];

//           final transactions = <Map<String, dynamic>>[];

//           for (var doc in billsSnapshot.docs) {
//             final data = doc.data() as Map<String, dynamic>;
//             DateTime date;
//             try {
//               date = DateFormat('dd/MM/yyyy').parse(data['date'] ?? '');
//             } catch (e) {
//               date = DateTime.now();
//             }
//             transactions.add({
//               'id': doc.id,
//               'type': 'Bill',
//               'date': date,
//               'debit': double.tryParse(data['grandTotal'] ?? '0') ?? 0.0,
//               'credit': 0.0,
//               'description': 'Bill #${data['billNo'] ?? ''}',
//               'doc': doc,
//             });
//           }

//           for (var doc in paymentsSnapshot.docs) {
//             final data = doc.data() as Map<String, dynamic>;
//             DateTime date;
//             if (data['date'] is Timestamp) {
//               date = (data['date'] as Timestamp).toDate();
//             } else if (data['date'] is String) {
//               try {
//                 date = DateFormat('dd/MM/yyyy').parse(data['date']);
//               } catch (e) {
//                 date = DateTime.now();
//               }
//             } else {
//               date = DateTime.now();
//             }
//             transactions.add({
//               'id': doc.id,
//               'type': 'Payment',
//               'date': date,
//               'debit': 0.0,
//               'credit': data['amount'] ?? 0.0,
//               'description': data['description'] ?? 'Payment',
//               'doc': doc,
//             });
//           }

//           transactions.sort((a, b) =>
//               (a['date'] as DateTime).compareTo(b['date'] as DateTime));

//           double runningBalance = widget.client.openingBalance;
//           double currentBalance = widget.client.openingBalance;

//           for (var transaction in transactions) {
//             currentBalance += transaction['debit'] - transaction['credit'];
//           }

//           return Column(
//             children: [
//               // Client Summary Card
//               Container(
//                 margin: const EdgeInsets.all(16),
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   border: Border.all(
//                     color:
//                         const Color.fromARGB(255, 55, 55, 55).withOpacity(0.6),
//                     width: 0.5,
//                   ),
//                   borderRadius: BorderRadius.circular(12),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.grey.withOpacity(0.1),
//                       spreadRadius: 1,
//                       blurRadius: 5,
//                     ),
//                   ],
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Account Summary',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.grey[800],
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         _buildSummaryItem('Opening Balance',
//                             '₹${widget.client.openingBalance.toStringAsFixed(2)}'),
//                         _buildSummaryItem('Current Balance',
//                             '₹${currentBalance.toStringAsFixed(2)}'),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//               if (transactions.isEmpty) ...[
//                 Expanded(
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(Icons.receipt_long, size: 64, color: Colors.grey),
//                       const SizedBox(height: 16),
//                       Text(
//                         'No transactions found',
//                         style: TextStyle(color: Colors.grey[600], fontSize: 16),
//                       ),
//                     ],
//                   ),
//                 ),
//               ] else
//                 // Transactions Table
//                 Expanded(
//                   child: SingleChildScrollView(
//                     scrollDirection: Axis.horizontal,
//                     child: DataTable(
//                       columns: const [
//                         DataColumn(label: Text('Date')),
//                         DataColumn(label: Text('Type')),
//                         DataColumn(label: Text('Description')),
//                         DataColumn(label: Text('Debit')),
//                         DataColumn(label: Text('Credit')),
//                         DataColumn(label: Text('Balance')),
//                       ],
//                       rows: transactions.map((transaction) {
//                         runningBalance +=
//                             transaction['debit'] - transaction['credit'];
//                         return DataRow(
//                           cells: [
//                             DataCell(Text(DateFormat('dd/MM/yyyy')
//                                 .format(transaction['date']))),
//                             DataCell(Text(transaction['type'])),
//                             DataCell(Text(transaction['description'])),
//                             DataCell(Text(
//                               transaction['debit'] > 0
//                                   ? '₹${transaction['debit'].toStringAsFixed(2)}'
//                                   : '',
//                               style: TextStyle(color: Colors.red),
//                             )),
//                             DataCell(Text(
//                               transaction['credit'] > 0
//                                   ? '₹${transaction['credit'].toStringAsFixed(2)}'
//                                   : '',
//                               style: TextStyle(color: const Color(0xFF1A2D90)),
//                             )),
//                             DataCell(
//                                 Text('₹${runningBalance.toStringAsFixed(2)}')),
//                           ],
//                         );
//                       }).toList(),
//                     ),
//                   ),
//                 ),
//             ],
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildSummaryItem(String label, String value) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: TextStyle(
//             color: Colors.grey[600],
//             fontSize: 12,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           value,
//           style: const TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       ],
//     );
//   }

//   // void _copyToClipboard(String text, String label) {
//   //   // Add clipboard logic here
//   //   ScaffoldMessenger.of(context).showSnackBar(
//   //     SnackBar(content: Text('$label copied!')),
//   //   );
//   // }
// }
