// import 'package:e_akshar/pages/add_inventory.dart';
// import 'package:flutter/material.dart';
// import 'package:e_akshar/widget/widget_support.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// // import 'package:cloud_firestore/cloud_firestore.dart';

// class Inventory extends StatefulWidget {
//   const Inventory({super.key});

//   @override
//   State<Inventory> createState() => _Inventorytate();
// }

// class _InventoryState extends State<Inventory> {
//   final _firestore = FirebaseFirestore.instance;

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("Inventory", style: AppWidget.boldTextFieldStyle()),
//       ),
//       body: StreamBuilder<QuerySnapshot>(
//         stream: _firestore.collection('Inventory').snapshots(),
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.waiting) {
//             return const Center(
//                 child: JumpingDots(
//               color: Colors.grey,
//               numberOfDots: 4,
//               innerPadding: 4,
//             ));
//           }
//           if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//             return Container(
//               margin: const EdgeInsets.symmetric(
//                 horizontal: 20.0,
//                 vertical: 120.0,
//               ),
//               padding:
//                   const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
//               child: const Column(
//                 children: [
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     crossAxisAlignment: CrossAxisAlignment.center,
//                     children: [
//                       Image(
//                         image: AssetImage("assets/portf_emp.png"),
//                         height: 250.0,
//                         width: 250.0,
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             );
//           }

//           final docs = snapshot.data!.docs;
//           return ListView.builder(
//             itemCount: docs.length,
//             itemBuilder: (context, index) {
//               final product = docs[index].data() as Map<String, dynamic>;
//               final name = product['Name'] ?? 'N/A';
//               final quantity = product['Quantity'] ?? 'N/A';
//               final imageUrl = product['Image'] ?? '';

//               return Card(
//                 margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 child: ListTile(
//                   leading: imageUrl.isNotEmpty
//                       ? Image.network(
//                           imageUrl,
//                           width: 60,
//                           height: 60,
//                           fit: BoxFit.cover,
//                         )
//                       : const Icon(Icons.image),
//                   title: Text(name),
//                   subtitle: Text("Quantity: $quantity"),
//                   trailing: TextButton(
//                     onPressed: () {
//                       // Handle edit/delete
//                     },
//                     child: const Text("Edit"),
//                   ),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }

// class _Inventorytate extends State<Inventory> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("Manage Inventory", style: AppWidget.boldTextFieldStyle()),
//       ),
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
//                                 "Stock Management made easy now with Inventory",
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
//                 margin: const EdgeInsets.symmetric(
//                   horizontal: 20.0,
//                   vertical: 120.0,
//                 ),
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
//                 child: const Column(
//                   children: [
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       crossAxisAlignment: CrossAxisAlignment.center,
//                       children: [
//                         Image(
//                           image: AssetImage("assets/portf_emp.png"),
//                           height: 250.0,
//                           width: 250.0,
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//               Container(
//                 margin: const EdgeInsets.symmetric(
//                   horizontal: 20.0,
//                   vertical: 50.0,
//                 ),
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
//                 child: Column(
//                   children: [
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.end,
//                       crossAxisAlignment: CrossAxisAlignment.end,
//                       children: [
//                         GestureDetector(
//                           onTap: () {
//                             Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (context) => const AddInventory(),
//                               ),
//                             );
//                           },
//                           child: const Column(
//                             children: [
//                               Icon(
//                                 Icons.add_circle_rounded,
//                                 color: Color(0xFF1A2D90),
//                                 size: 60.0,
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
