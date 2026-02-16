// import 'package:flutter/material.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// import 'package:e_akshar/widget/widget_support.dart';
// import 'package:e_akshar/pages/add_sales.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:open_file/open_file.dart';
// import 'package:url_launcher/url_launcher.dart';

// class BillingOld extends StatefulWidget {
//   const BillingOld({super.key});

//   @override
//   State<BillingOld> createState() => _BillingOldState();
// }

// class _BillingOldState extends State<BillingOld> {
//   final _firestore = FirebaseFirestore.instance;
//   TextEditingController searchController = TextEditingController();
//   String searchQuery = '';
//   bool pressed = false;
//   late double maxWidth;

//   @override
//   void dispose() {
//     searchController.dispose();
//     super.dispose();
//   }

//   Future<void> _confirmDeleteBill(
//     BuildContext context,
//     String billDocId,
//     String billLabel,
//   ) async {
//     final shouldDelete = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Delete bill'),
//         content: Text('Are you sure you want to delete "$billLabel"?'),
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
//           .collection('bills')
//           .doc(billDocId)
//           .delete(); // or update({'isActive': false});
//     }
//   }

//   void _showBillContextMenu(
//     BuildContext context,
//     Offset position,
//     String billId,
//     String billLabel,
//   ) async {
//     final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

//     final selected = await showMenu<String>(
//       context: context,
//       position: RelativeRect.fromLTRB(
//         position.dx,
//         position.dy,
//         overlay.size.width - position.dx,
//         overlay.size.height - position.dy,
//       ),
//       items: const [
//         PopupMenuItem(
//           value: 'delete',
//           child: Text('Delete bill'),
//         ),
//       ],
//     );

//     if (selected == 'delete') {
//       _confirmDeleteBill(context, billId, billLabel);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("BillingOld", style: AppWidget.boldTextFieldStyle()),
//       ),
//       body: LayoutBuilder(builder: (context, constraints) {
//         maxWidth = constraints.maxWidth;
//         if (constraints.maxWidth > 1024) {
//           return Row(
//             children: [
//               SizedBox(
//                 width: constraints.maxWidth * 0.4,
//                 child: SingleChildScrollView(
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
//                                         "Just enter the values like a form! The bill will get generated automatically",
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
//                       Container(
//                         margin: const EdgeInsets.symmetric(horizontal: 20.0),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Saved Bills",
//                                 style: AppWidget.boldTextFieldStyle()),
//                             const SizedBox(height: 12),
//                             Padding(
//                               padding: const EdgeInsets.all(16.0),
//                               child: TextField(
//                                 controller: searchController,
//                                 decoration: InputDecoration(
//                                   hintText: 'Search Bills...',
//                                   prefixIcon: const Icon(Icons.search),
//                                   border: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(30),
//                                     borderSide: BorderSide.none,
//                                   ),
//                                   filled: true,
//                                   fillColor: Colors.white,
//                                   contentPadding: const EdgeInsets.symmetric(
//                                       horizontal: 25, vertical: 15),
//                                 ),
//                                 onChanged: (value) {
//                                   setState(() {
//                                     searchQuery = value.toLowerCase();
//                                   });
//                                 },
//                               ),
//                             ),
//                             SizedBox(
//                               height: 14,
//                             ),
//                             SizedBox(
//                               height: MediaQuery.of(context).size.height,
//                               child: StreamBuilder<QuerySnapshot>(
//                                 stream: _firestore
//                                     .collection('bills')
//                                     .orderBy('createdAt', descending: true)
//                                     // show latest 10 bills
//                                     .snapshots(),
//                                 builder: (context, snapshot) {
//                                   if (snapshot.connectionState ==
//                                       ConnectionState.waiting) {
//                                     return const Center(
//                                       child: JumpingDots(
//                                         color: Colors.grey,
//                                         numberOfDots: 4,
//                                         innerPadding: 4,
//                                       ),
//                                     );
//                                   }

//                                   if (!snapshot.hasData ||
//                                       snapshot.data!.docs.isEmpty) {
//                                     return Container(
//                                       height: 200,
//                                       padding: const EdgeInsets.all(40),
//                                       decoration: BoxDecoration(
//                                         color: Colors.white,
//                                         borderRadius: BorderRadius.circular(15),
//                                       ),
//                                       child: const Column(
//                                         mainAxisAlignment:
//                                             MainAxisAlignment.center,
//                                         children: [
//                                           Row(
//                                             mainAxisAlignment:
//                                                 MainAxisAlignment.center,
//                                             crossAxisAlignment:
//                                                 CrossAxisAlignment.center,
//                                             children: [
//                                               Image(
//                                                 image: AssetImage(
//                                                   "assets/portf_emp.png",
//                                                 ),
//                                                 height: 250.0,
//                                                 width: 250.0,
//                                               ),
//                                             ],
//                                           ),
//                                         ],
//                                       ),
//                                     );
//                                   }

//                                   final docs = snapshot.data!.docs;
//                                   // apply client-side filtering using searchQuery
//                                   final filtered = searchQuery.isEmpty
//                                       ? docs
//                                       : docs.where((d) {
//                                           final bill =
//                                               d.data() as Map<String, dynamic>;
//                                           final billNo = (bill['billNo'] ?? '')
//                                               .toString()
//                                               .toLowerCase();
//                                           final clientName =
//                                               (bill['clientName'] ?? '')
//                                                   .toString()
//                                                   .toLowerCase();
//                                           final date = (bill['date'] ?? '')
//                                               .toString()
//                                               .toLowerCase();
//                                           return billNo.contains(searchQuery) ||
//                                               clientName
//                                                   .contains(searchQuery) ||
//                                               date.contains(searchQuery);
//                                         }).toList();
//                                   return ListView.builder(
//                                     itemCount: filtered.length,
//                                     itemBuilder: (context, index) {
//                                       final bill = filtered[index].data()
//                                           as Map<String, dynamic>;
//                                       final billNo = bill['billNo'] ?? 'N/A';
//                                       final clientName =
//                                           bill['clientName'] ?? 'Unknown';
//                                       final date = bill['date'] ?? 'N/A';
//                                       final grandTotal =
//                                           bill['grandTotal'] ?? '0';
//                                       return Container(
//                                         margin:
//                                             const EdgeInsets.only(bottom: 8),
//                                         decoration: BoxDecoration(
//                                           color: Colors.white,
//                                           borderRadius:
//                                               BorderRadius.circular(15),
//                                           border: Border.all(
//                                             color: const Color(0xFF8DC6FB),
//                                             width: 1.5,
//                                           ),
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
//                                               const EdgeInsets.all(16),
//                                           title: Text(
//                                             "Bill #$billNo",
//                                             style: AppWidget
//                                                 .headerTextFieldStyle(),
//                                           ),
//                                           subtitle: Column(
//                                             crossAxisAlignment:
//                                                 CrossAxisAlignment.start,
//                                             children: [
//                                               Text(
//                                                 "$clientName",
//                                                 style: AppWidget
//                                                     .lightTextFieldStyle(),
//                                               ),
//                                               Text("$date"),
//                                             ],
//                                           ),
//                                           trailing: Text(
//                                             "₹ $grandTotal",
//                                             style: AppWidget
//                                                 .headerTextFieldStyle(),
//                                           ),
//                                           onTap: () async {
//                                             final pdfUrl = bill['pdfUrl'] ?? '';
//                                             if (pdfUrl.isEmpty) {
//                                               ScaffoldMessenger.of(
//                                                 context,
//                                               ).showSnackBar(
//                                                 const SnackBar(
//                                                   content:
//                                                       Text("PDF not available"),
//                                                 ),
//                                               );
//                                               return;
//                                             }

//                                             // Open PDF from Firebase Storage
//                                             await OpenFile.open(pdfUrl);
//                                             await launchUrl(Uri.parse(pdfUrl));
//                                           },
//                                           onLongPress: () {
//                                             // Long press delete on desktop also, if you want
//                                             _confirmDeleteBill(
//                                                 context,
//                                                 filtered[index].id,
//                                                 'Bill #$billNo');
//                                           },
//                                         ),
//                                       );
//                                     },
//                                   );
//                                 },
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//               Expanded(
//                 child: Expanded(
//                   child: AnimatedSwitcher(
//                     duration: const Duration(milliseconds: 300),
//                     transitionBuilder:
//                         (Widget child, Animation<double> animation) {
//                       return SlideTransition(
//                         position: Tween<Offset>(
//                           begin: const Offset(1.0, 0.0),
//                           end: Offset.zero,
//                         ).animate(animation),
//                         child: child,
//                       );
//                     },
//                     child: AddBills(),
//                   ),
//                 ),
//                 // Divider
//               )
//             ],

//             // bottom spacin
//           );
//         } else {
//           // MOBILE: Full list + FAB
//           return _mobileListView();
//         }
//       }),
//       floatingActionButton: Padding(
//         padding: EdgeInsetsGeometry.only(bottom: 20, right: 10),
//         child: FloatingActionButton(
//           onPressed: () {
//             if (maxWidth <= 1024) {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => AddBills()),
//               );
//             }
//           },

//           backgroundColor: Color(0xFF1A2D90),
//           shape: const CircleBorder(
//             side: BorderSide.none, // Optional: no border
//           ),
//           child: const Icon(Icons.add_outlined,
//               color: Colors.white, size: 37), // Matches your screenshot
//         ),
//       ),
//     );
//   }

//   Widget _mobileListView() {
//     return Scaffold(
//       body: SingleChildScrollView(
//         child: Container(
//           color: const Color(0xFFf9fdff),
//           child: Column(
//             children: [
//               Container(
//                 margin: const EdgeInsets.symmetric(
//                   horizontal: 20.0,
//                   vertical: 20.0,
//                 ),
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     colors: [Color(0xFF8DC6FB), Colors.white],
//                     begin: Alignment.bottomRight,
//                     end: Alignment.topLeft,
//                   ),
//                   border:
//                       Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
//                   borderRadius: BorderRadius.circular(30.0),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.grey.withAlpha(51),
//                       spreadRadius: 3.0,
//                       blurRadius: 8.0,
//                     ),
//                   ],
//                 ),
//                 child: Column(
//                   children: [
//                     // First Row
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.start,
//                       children: [
//                         // 3. The icon and text, now without their own Material background
//                         Column(
//                           children: [
//                             Container(
//                               margin: const EdgeInsets.symmetric(
//                                 horizontal: 0.0,
//                                 vertical: 0.0,
//                               ),
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 10.0,
//                                 vertical: 6.0,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: Colors.white,
//                                 border: Border.all(
//                                   color: const Color(0xFF1A2D90),
//                                   width: 1.0,
//                                 ),
//                                 borderRadius: BorderRadius.circular(25.0),
//                                 boxShadow: [
//                                   BoxShadow(
//                                     color: Colors.grey.withAlpha(51),
//                                     spreadRadius: 3.0,
//                                     blurRadius: 8.0,
//                                   ),
//                                 ],
//                               ),
//                               child: const Column(
//                                 children: [
//                                   Icon(
//                                     FontAwesomeIcons.lightbulb,
//                                     color: Color(0xFF1A2D90),
//                                     size: 20.0,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(width: 12.0),

//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 "Just enter the values like a form! The bill will get generated automatically",
//                                 style: AppWidget.subTextFieldStyle(),
//                                 softWrap: true,
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),

//               Container(
//                 margin: const EdgeInsets.symmetric(horizontal: 20.0),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text("Saved Bills", style: AppWidget.boldTextFieldStyle()),
//                     const SizedBox(height: 12),
//                     Padding(
//                       padding: const EdgeInsets.all(16.0),
//                       child: TextField(
//                         controller: searchController,
//                         decoration: InputDecoration(
//                           hintText: 'Search Bills...',
//                           prefixIcon: const Icon(Icons.search),
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(30),
//                             borderSide: BorderSide.none,
//                           ),
//                           filled: false,
//                           fillColor: Colors.white,
//                           contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 16, vertical: 12),
//                         ),
//                         onChanged: (value) {
//                           setState(() {
//                             searchQuery = value.toLowerCase();
//                           });
//                         },
//                       ),
//                     ),
//                     SizedBox(
//                       height: 14,
//                     ),
//                     SizedBox(
//                       height: MediaQuery.of(context).size.height,
//                       child: StreamBuilder<QuerySnapshot>(
//                         stream: _firestore
//                             .collection('bills')
//                             .orderBy('createdAt', descending: true)
//                             .limit(10) // show latest 10 bills
//                             .snapshots(),
//                         builder: (context, snapshot) {
//                           if (snapshot.connectionState ==
//                               ConnectionState.waiting) {
//                             return const Center(
//                               child: JumpingDots(
//                                 color: Colors.grey,
//                                 numberOfDots: 4,
//                                 innerPadding: 4,
//                               ),
//                             );
//                           }

//                           if (!snapshot.hasData ||
//                               snapshot.data!.docs.isEmpty) {
//                             return Container(
//                               height: 200,
//                               padding: const EdgeInsets.all(40),
//                               decoration: BoxDecoration(
//                                 color: Colors.white,
//                                 borderRadius: BorderRadius.circular(15),
//                               ),
//                               child: const Column(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     crossAxisAlignment:
//                                         CrossAxisAlignment.center,
//                                     children: [
//                                       Image(
//                                         image: AssetImage(
//                                           "assets/portf_emp.png",
//                                         ),
//                                         height: 250.0,
//                                         width: 250.0,
//                                       ),
//                                     ],
//                                   ),
//                                 ],
//                               ),
//                             );
//                           }

//                           final docs = snapshot.data!.docs;
//                           final filtered = searchQuery.isEmpty
//                               ? docs
//                               : docs.where((d) {
//                                   final bill = d.data() as Map<String, dynamic>;
//                                   final billNo = (bill['billNo'] ?? '')
//                                       .toString()
//                                       .toLowerCase();
//                                   final clientName = (bill['clientName'] ?? '')
//                                       .toString()
//                                       .toLowerCase();
//                                   final date = (bill['date'] ?? '')
//                                       .toString()
//                                       .toLowerCase();
//                                   return billNo.contains(searchQuery) ||
//                                       clientName.contains(searchQuery) ||
//                                       date.contains(searchQuery);
//                                 }).toList();
//                           return ListView.builder(
//                             itemCount: filtered.length,
//                             itemBuilder: (context, index) {
//                               final bill = filtered[index].data()
//                                   as Map<String, dynamic>;
//                               final billNo = bill['billNo'] ?? 'N/A';
//                               final clientName =
//                                   bill['clientName'] ?? 'Unknown';
//                               final date = bill['date'] ?? 'N/A';
//                               final grandTotal = bill['grandTotal'] ?? '0';
//                               return GestureDetector(
//                                 behavior: HitTestBehavior.opaque,
//                                 onTap: () async {
//                                   final pdfUrl = bill['pdfUrl'] ?? '';
//                                   if (pdfUrl.isEmpty) {
//                                     ScaffoldMessenger.of(
//                                       context,
//                                     ).showSnackBar(
//                                       const SnackBar(
//                                         content: Text("PDF not available"),
//                                       ),
//                                     );
//                                     return;
//                                   }

//                                   // Open PDF from Firebase Storage
//                                   await OpenFile.open(pdfUrl);
//                                   await launchUrl(Uri.parse(pdfUrl));
//                                 },
//                                 onSecondaryTapDown: (details) {
//                                   _showBillContextMenu(context, Offset.zero,
//                                       filtered[index].id, 'Bill #$billNo');
//                                 },
//                                 child: Container(
//                                   margin: const EdgeInsets.only(bottom: 8),
//                                   decoration: BoxDecoration(
//                                     color: Colors.white,
//                                     borderRadius: BorderRadius.circular(15),
//                                     border: Border.all(
//                                       color: const Color(0xFF8DC6FB),
//                                       width: 1.5,
//                                     ),
//                                     boxShadow: [
//                                       BoxShadow(
//                                         color: Colors.grey.withAlpha(30),
//                                         blurRadius: 8,
//                                         spreadRadius: 5,
//                                       ),
//                                     ],
//                                   ),
//                                   child: ListTile(
//                                     contentPadding: const EdgeInsets.all(16),
//                                     title: Text(
//                                       "Bill #$billNo",
//                                       style: AppWidget.headerTextFieldStyle(),
//                                     ),
//                                     subtitle: Column(
//                                       crossAxisAlignment:
//                                           CrossAxisAlignment.start,
//                                       children: [
//                                         Text(
//                                           "$clientName",
//                                           style:
//                                               AppWidget.lightTextFieldStyle(),
//                                         ),
//                                         Text("$date"),
//                                       ],
//                                     ),
//                                     trailing: Text(
//                                       "₹ $grandTotal",
//                                       style: AppWidget.headerTextFieldStyle(),
//                                     ),
//                                   ),
//                                 ),
//                               );
//                             },
//                           );
//                         },
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               // bottom spacin
//             ],
//           ),
//         ),
//       ),
//       floatingActionButton: Padding(
//         padding: EdgeInsetsGeometry.only(bottom: 20, right: 10),
//         child: FloatingActionButton(
//           onPressed: () {
//             pressed = true;
//           },

//           backgroundColor: Color(0xFF1A2D90),
//           shape: const CircleBorder(
//             side: BorderSide.none, // Optional: no border
//           ),
//           child: const Icon(Icons.add_outlined,
//               color: Colors.white, size: 37), // Matches your screenshot
//         ),
//       ),
//     );
//   }
// }
