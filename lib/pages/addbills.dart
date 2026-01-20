// // lib/utils/pdf_generator.dart
// import 'dart:io';
// // import 'package:flutter/material.dart';
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
// import 'package:printing/printing.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:flutter/services.dart' show rootBundle; // For loading assets

// class PdfGenerator {
//   static Future<void> generateAndOpenPdf({
//     required String billNo,
//     required String lrNo,
//     required String date,
//     required String clientName,
//     required String clientAddress,
//     required String clientGstin,
//     required String hsnCode,
//     required String productDescription,
//     required String qty,
//     required String box,
//     required String rate,
//     required String amount,
//     required String discount,
//     required String total,
//     required String sgst,
//     required String cgst,
//     required String igst,
//     required String roundOff,
//     required String grandTotal,
//   }) async {
//     // Load the logo image
//     final logoData = await rootBundle.load('assets/AksharBill.png');
//     final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

//     final pdf = pw.Document();

//     pdf.addPage(
//       pw.Page(
//         pageFormat: PdfPageFormat.a4,
//         build: (context) {
//           return pw.Container(
//             padding: const pw.EdgeInsets.all(4),
//             child: pw.Column(
//               crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//               children: [
//                 _buildHeader(logoImage),
//                 _buildPartyAndBillBlock(
//                     clientName, clientAddress, clientGstin, billNo, lrNo, date),
//                 _buildItemsGrid(
//                   productDescription: productDescription,
//                   productType: '',
//                   hsnCode: hsnCode,
//                   qty: qty,
//                   box: box,
//                   rate: rate,
//                   amount: amount,
//                 ),
//                 _buildBottomBlock(
//                   discount: discount,
//                   total: total,
//                   sgst: sgst,
//                   cgst: cgst,
//                   igst: igst,
//                   roundOff: roundOff,
//                   grandTotal: grandTotal,
//                 ),
//                 _buildTermsAndSign(),
//               ],
//             ),
//           );
//         },
//       ),
//     );

//     final bytes = await pdf.save();
//     final dir = await getApplicationDocumentsDirectory();
//     final file = File('${dir.path}/bill_$billNo.pdf');
//     await file.writeAsBytes(bytes);
//     await Printing.layoutPdf(onLayout: (_) async => bytes);
//     await Printing.layoutPdf(
//       onLayout: (PdfPageFormat format) async => await pdf.save(),
//     );

//     // 2) 🔥 UPLOAD PDF TO FIREBASE STORAGE
//     try {
//       final storageRef = FirebaseStorage.instance
//           .ref()
//           .child('bills/$billNo/bill_$billNo.pdf');

//       await storageRef.putFile(file);
//       final pdfUrl = await storageRef.getDownloadURL();

//       // 3) SAVE METADATA + PDF URL TO FIRESTORE
//       await FirebaseFirestore.instance.collection('bills').add({
//         'billNo': billNo,
//         'lrNo': lrNo,
//         'date': date,
//         'clientName': clientName,
//         'clientAddress': clientAddress,
//         'clientGstin': clientGstin,
//         'productDescription': productDescription,
//         'grandTotal': grandTotal,
//         'pdfUrl': pdfUrl,
//         'createdAt': FieldValue.serverTimestamp(),
//       });

//       print("✅ Bill saved to Firestore + Storage");
//     } catch (e) {
//       print("❌ Error: $e");
//     }

//     // 4) OPEN PDF LOCALLY
//   }

//   // ---------- HEADER (TOP STRIP) ----------
//   static pw.Widget _buildHeader(pw.MemoryImage logoImage) {
//     return pw.Container(
//       decoration: pw.BoxDecoration(
//         border: pw.Border.all(width: 1, color: PdfColors.black),
//       ),
//       padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
//       child: pw.Column(
//         crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//         children: [
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//             children: [
//               pw.Text(
//                 'GSTIN: 24ASBPM9504C1Z4',
//                 style: pw.TextStyle(
//                   fontSize: 11,
//                   fontWeight: pw.FontWeight.bold,
//                 ),
//               ),
//               pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
//                 pw.Text(
//                   '|| Swami-Shreeji ||',
//                   style: pw.TextStyle(
//                     fontSize: 12,
//                     fontWeight: pw.FontWeight.bold,
//                   ),
//                 ),
//               ]),
//               pw.Column(
//                 crossAxisAlignment: pw.CrossAxisAlignment.end,
//                 children: [
//                   pw.Text(
//                     'Pranav - 9879929270',
//                     style: pw.TextStyle(
//                       fontSize: 11,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                   pw.Text(
//                     'Aakash - 9408890989',
//                     style: pw.TextStyle(
//                       fontSize: 11,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//           pw.SizedBox(height: 4),
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.center,
//             children: [
//               pw.Image(logoImage,
//                   width: 400, height: 133.33), // Adjust width/height as needed
//             ],
//           ),
//           pw.SizedBox(height: 4),
//           pw.Center(
//             child: pw.Text(
//               'Distributor & Wholesaler in All Kind of Hosiery, Children Wear & Night Wear',
//               style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
//             ),
//           ),
//           pw.SizedBox(height: 4),
//           pw.Container(
//             padding: pw.EdgeInsets.only(
//               top: 4,
//             ),
//             decoration: pw.BoxDecoration(
//               border: pw.Border(
//                   top: pw.BorderSide(width: 1, color: PdfColors.black)),
//             ),
//             child: pw.Center(
//               child: pw.Text(
//                 'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
//                 style:
//                     pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- PARTY & BILL BLOCK ----------
//   static pw.Widget _buildPartyAndBillBlock(
//       String clientName,
//       String clientAddress,
//       String clientGstin,
//       String billNo,
//       String lrNo,
//       String date) {
//     return pw.Container(
//       height: 90,
//       padding: const pw.EdgeInsets.only(top: 4, bottom: 4),
//       child: pw.Row(
//         crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//         children: [
//           // Left: M/s & GSTIN (about 2/3 width)
//           pw.Expanded(
//             flex: 2,
//             child: pw.Container(
//               decoration: pw.BoxDecoration(
//                 border: pw.Border.all(width: 1, color: PdfColors.black),
//               ),
//               padding: const pw.EdgeInsets.symmetric(
//                 horizontal: 12,
//                 vertical: 2,
//               ),
//               child: pw.Column(
//                 crossAxisAlignment: pw.CrossAxisAlignment.start,
//                 children: [
//                   pw.Row(
//                     children: [
//                       pw.Text('M/s.',
//                           style: pw.TextStyle(
//                             fontSize: 11,
//                           )),
//                       pw.SizedBox(width: 12),
//                       pw.Text(clientName,
//                           style: const pw.TextStyle(fontSize: 11)),
//                     ],
//                   ),
//                   pw.Container(height: 0.5, color: PdfColors.black),
//                   pw.SizedBox(height: 6),
//                   pw.Row(
//                     children: [
//                       pw.SizedBox(width: 20),
//                       pw.Text(
//                         clientAddress,
//                         style: const pw.TextStyle(fontSize: 11),
//                       ),
//                     ],
//                   ),
//                   pw.Container(height: 0.5, color: PdfColors.black),
//                   pw.SizedBox(height: 6),
//                   pw.Row(
//                     children: [
//                       pw.Text(
//                         'Buyer\'s GSTIN. : ',
//                         style: pw.TextStyle(fontSize: 11),
//                       ),
//                       pw.SizedBox(width: 12),
//                       pw.Text(
//                         clientGstin,
//                         style: const pw.TextStyle(fontSize: 11),
//                       ),
//                     ],
//                   ),
//                   pw.Container(height: 0.5, color: PdfColors.black),
//                 ],
//               ),
//             ),
//           ),
//           // Right: Bill no / Date / LR
//           pw.Expanded(
//             flex: 1,
//             child: pw.Column(
//               crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//               children: [
//                 pw.Container(
//                   padding: const pw.EdgeInsets.symmetric(
//                     horizontal: 8,
//                     vertical: 7,
//                   ),
//                   decoration: pw.BoxDecoration(
//                     border: pw.Border.all(width: 1, color: PdfColors.black),
//                   ),
//                   child: pw.Row(
//                     mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                     children: [
//                       pw.Text(
//                         'Bill No. :',
//                         style: const pw.TextStyle(fontSize: 11),
//                       ),
//                       pw.Text(billNo, style: const pw.TextStyle(fontSize: 11)),
//                     ],
//                   ),
//                 ),
//                 pw.Container(
//                   padding: const pw.EdgeInsets.symmetric(
//                     horizontal: 8,
//                     vertical: 7,
//                   ),
//                   decoration: pw.BoxDecoration(
//                     border: pw.Border.all(width: 1, color: PdfColors.black),
//                   ),
//                   child: pw.Row(
//                     mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                     children: [
//                       pw.Text('Date :',
//                           style: const pw.TextStyle(fontSize: 11)),
//                       pw.Text(date, style: const pw.TextStyle(fontSize: 11)),
//                     ],
//                   ),
//                 ),
//                 pw.Container(
//                   padding: const pw.EdgeInsets.symmetric(
//                     horizontal: 8,
//                     vertical: 7,
//                   ),
//                   decoration: pw.BoxDecoration(
//                     border: pw.Border.all(width: 1, color: PdfColors.black),
//                   ),
//                   child: pw.Row(
//                     mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                     children: [
//                       pw.Text(
//                         'L.R. No. :',
//                         style: const pw.TextStyle(fontSize: 11),
//                       ),
//                       pw.Text(
//                         lrNo,
//                         style: const pw.TextStyle(fontSize: 11),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- ITEMS GRID (MIDDLE BIG TABLE) ----------
//   static pw.Widget _buildItemsGrid({
//     required String productDescription,
//     required String hsnCode,
//     required String productType,
//     required String qty,
//     required String box,
//     required String rate,
//     required String amount,
//   }) {
//     return pw.Container(
//       height: 380,
//       child: pw.Row(
//         crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//         children: [
//           // Left narrow column: No.
//           pw.Container(
//             width: 40,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(children: [_headerCell('No.'), _emptyLinesArea()]),
//           ),
//           // Size column
//           // pw.Container(
//           //   width: 40,
//           //   decoration: const pw.BoxDecoration(
//           //     border: pw.Border(
//           //       right: pw.BorderSide(width: 1, color: PdfColors.black),
//           //     ),
//           //   ),
//           //   child: pw.Column(
//           //     children: [_headerCell('Size'), _emptyLinesArea()],
//           //   ),
//           // ),
//           // // Big Products column
//           pw.Expanded(
//             flex: 3,
//             child: pw.Container(
//               decoration: pw.BoxDecoration(
//                 border: pw.Border.all(width: 1, color: PdfColors.black),
//               ),
//               child: pw.Column(
//                 crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//                 children: [
//                   _headerCell('Products'),
//                   pw.Padding(
//                     padding: const pw.EdgeInsets.all(4),
//                     child: pw.Text(
//                       productDescription,
//                       style: const pw.TextStyle(fontSize: 12),
//                     ),
//                   ),
//                   pw.Expanded(child: pw.SizedBox()),
//                 ],
//               ),
//             ),
//           ),
//           // HSN
//           pw.Container(
//             width: 45,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(
//               children: [
//                 _headerCell('HSN'),
//                 pw.Center(
//                   child: pw.Text(
//                     hsnCode,
//                     style: const pw.TextStyle(fontSize: 12),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           // Qty
//           pw.Container(
//             width: 40,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(
//               children: [
//                 _headerCell('Qty.'),
//                 pw.Center(
//                   child: pw.Text(qty, style: const pw.TextStyle(fontSize: 12)),
//                 ),
//               ],
//             ),
//           ),
//           // Box
//           pw.Container(
//             width: 40,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(
//               children: [
//                 _headerCell('Boxes'),
//                 pw.Center(
//                   child: pw.Text(box, style: const pw.TextStyle(fontSize: 12)),
//                 ),
//               ],
//             ),
//           ),
//           // Rate
//           pw.Container(
//             width: 50,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(
//               children: [
//                 _headerCell('Rate'),
//                 pw.Center(
//                   child: pw.Text(rate, style: const pw.TextStyle(fontSize: 12)),
//                 ),
//               ],
//             ),
//           ),
//           // Amount Rs Ps
//           pw.Container(
//             width: 70,
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(width: 1, color: PdfColors.black),
//             ),
//             child: pw.Column(
//               children: [
//                 _headerCell('Amount\nRs.     Ps.'),
//                 pw.Center(
//                   child: pw.Text(
//                     amount,
//                     style: const pw.TextStyle(fontSize: 12),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- BOTTOM BLOCK (BANK + TAX TABLE) ----------
//   static pw.Widget _buildBottomBlock({
//     required String discount,
//     required String total,
//     required String sgst,
//     required String cgst,
//     required String igst,
//     required String roundOff,
//     required String grandTotal,
//   }) {
//     return pw.Container(
//       height: 120,
//       decoration: const pw.BoxDecoration(
//         border: pw.Border(
//           bottom: pw.BorderSide(width: 1, color: PdfColors.black),
//         ),
//       ),
//       child: pw.Row(
//         crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//         children: [
//           // Left: Bank + Rupees
//           pw.Expanded(
//             flex: 2,
//             child: pw.Container(
//               decoration: pw.BoxDecoration(
//                 border: pw.Border.all(width: 1, color: PdfColors.black),
//               ),
//               padding: const pw.EdgeInsets.all(8),
//               child: pw.Column(
//                 crossAxisAlignment: pw.CrossAxisAlignment.start,
//                 children: [
//                   pw.Text(
//                     'Bank of India',
//                     style: pw.TextStyle(
//                       fontSize: 11,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                   pw.Text(
//                     'A/C No. : 202220110000657',
//                     style: const pw.TextStyle(fontSize: 11),
//                   ),
//                   pw.Text(
//                     'IFSC Code : BKID0002022',
//                     style: const pw.TextStyle(fontSize: 11),
//                   ),
//                   pw.Container(
//                     height: 25,
//                     decoration: pw.BoxDecoration(
//                       border: pw.Border.all(width: 1, color: PdfColors.black),
//                     ),
//                     padding: const pw.EdgeInsets.symmetric(horizontal: 4),
//                     child: pw.Row(
//                       children: [
//                         pw.Text(
//                           'Rupees',
//                           style: const pw.TextStyle(fontSize: 11),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           // Right: Discount / Taxes table
//           pw.Expanded(
//             flex: 1,
//             child: pw.Table(
//               border: pw.TableBorder.all(width: 1, color: PdfColors.black),
//               columnWidths: const {
//                 0: pw.FlexColumnWidth(2),
//                 1: pw.FlexColumnWidth(1),
//               },
//               children: [
//                 _taxRow('Discount', '%', discount),
//                 _taxRow('TOTAL', '', total),
//                 _taxRow('SGST', '2.5%', sgst),
//                 _taxRow('CGST', '2.5%', cgst),
//                 _taxRow('IGST', '5%', igst),
//                 _taxRow('ROUND OFF', '', roundOff),
//                 pw.TableRow(
//                   decoration: const pw.BoxDecoration(color: PdfColors.grey300),
//                   children: [
//                     pw.Padding(
//                       padding: const pw.EdgeInsets.all(4),
//                       child: pw.Text(
//                         'G.Total',
//                         style: pw.TextStyle(
//                           fontSize: 9,
//                           fontWeight: pw.FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                     pw.Padding(
//                       padding: const pw.EdgeInsets.all(4),
//                       child: pw.Text(
//                         grandTotal,
//                         textAlign: pw.TextAlign.right,
//                         style: pw.TextStyle(
//                           fontSize: 9,
//                           fontWeight: pw.FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- TERMS & SIGNATURE ----------
//   static pw.Widget _buildTermsAndSign() {
//     final pdf = pw.Document();
//     return pw.Container(
//       padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
//       child: pw.Row(
//         crossAxisAlignment: pw.CrossAxisAlignment.start,
//         mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//         children: [
//           pw.Expanded(
//             child: pw.Column(
//               crossAxisAlignment: pw.CrossAxisAlignment.start,
//               children: [
//                 pw.Text(
//                   'Terms & Condition :',
//                   style: pw.TextStyle(
//                     fontSize: 11,
//                     fontWeight: pw.FontWeight.bold,
//                   ),
//                 ),
//                 pw.SizedBox(height: 2),
//                 pw.Text(
//                   '> Goods Once Sold Will Not Be Accepted Back.',
//                   style: const pw.TextStyle(fontSize: 10),
//                 ),
//                 pw.Text(
//                   '> To Pay Aangadiya Will Not Be Accepted.',
//                   style: const pw.TextStyle(fontSize: 10),
//                 ),
//                 pw.Text(
//                   '> If Payment Will Be Made After 45 Days, Then 24% Interest Will Be Charged.',
//                   style: const pw.TextStyle(fontSize: 10),
//                 ),
//                 pw.Text(
//                   '> Sunday & All Holiday\'s Are Closed.',
//                   style: const pw.TextStyle(fontSize: 10),
//                 ),
//                 pw.Text(
//                   '> Subject To Ahmedabad Jurisdiction.',
//                   style: const pw.TextStyle(fontSize: 10),
//                 ),
//               ],
//             ),
//           ),
//           pw.SizedBox(width: 6),
//           pw.Column(
//             crossAxisAlignment: pw.CrossAxisAlignment.end,
//             children: [
//               pw.Row(
//                 children: [
//                   pw.Text(
//                     'For, ',
//                     style: pw.TextStyle(
//                       fontSize: 11,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//               pw.SizedBox(height: 20),
//               pw.Text(
//                 'Authorised Sign.',
//                 style: const pw.TextStyle(fontSize: 10),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- SMALL HELPERS ----------
//   static pw.Widget _headerCell(String text) {
//     return pw.Container(
//       height: 22,
//       margin: pw.EdgeInsets.all(4),
//       alignment: pw.Alignment.center,
//       padding: const pw.EdgeInsets.all(4),
//       decoration: pw.BoxDecoration(
//           border: pw.Border(
//         bottom: pw.BorderSide(width: 1, color: PdfColors.black),
//       )),
//       child: pw.Text(
//         text,
//         textAlign: pw.TextAlign.center,
//         style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
//       ),
//     );
//   }

//   static pw.Widget _emptyLinesArea() {
//     return pw.Expanded(child: pw.SizedBox());
//   }

//   static pw.TableRow _taxRow(String label, String rightSmall, String value) {
//     return pw.TableRow(
//       children: [
//         pw.Padding(
//           padding: const pw.EdgeInsets.all(4),
//           child: pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//             children: [
//               pw.Text(label, style: const pw.TextStyle(fontSize: 11)),
//               pw.Text(rightSmall, style: const pw.TextStyle(fontSize: 11)),
//             ],
//           ),
//         ),
//         pw.Padding(
//           padding: const pw.EdgeInsets.all(4),
//           child: pw.Text(
//             value,
//             textAlign: pw.TextAlign.right,
//             style: const pw.TextStyle(fontSize: 11),
//           ),
//         ),
//       ],
//     );
//   }
// }




// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:e_akshar/utils/pdf_generator.dart';
// import 'package:e_akshar/widget/widget_support.dart';

// class AddBills extends StatefulWidget {
//   const AddBills({super.key});

//   @override
//   State<AddBills> createState() => _AddBillsState();
// }

// class MyStyledTextField extends StatelessWidget {
//   final TextEditingController controller;
//   final String label;
//   final bool readOnly;
//   final Widget? suffixIcon;
//   final TextInputType? keyboardType;
//   final String? Function(String?)? validator;
//   final VoidCallback? onTap;

//   const MyStyledTextField({
//     super.key,
//     required this.controller,
//     required this.label,
//     this.readOnly = false,
//     this.suffixIcon,
//     this.keyboardType,
//     this.validator,
//     this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return TextFormField(
//       controller: controller,
//       readOnly: readOnly,
//       keyboardType: keyboardType,
//       validator: validator,
//       onTap: onTap,
//       decoration: InputDecoration(
//         labelText: label,
//         labelStyle: TextStyle(
//           color: Colors.grey[600],
//           fontFamily: 'Poppins',
//           fontWeight: FontWeight.normal,
//           fontSize: 13.0,
//         ),
//         filled: true,
//         fillColor: const Color.fromARGB(255, 239, 239, 239),
//         contentPadding: const EdgeInsets.symmetric(
//           horizontal: 12,
//           vertical: 10,
//         ),
//         suffixIcon: suffixIcon,
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: const BorderSide(
//             color: Color.fromARGB(255, 141, 198, 251),
//             width: 1.5,
//           ),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(15),
//           borderSide: const BorderSide(color: Color(0xFF1A2D90), width: 1.5),
//         ),
//         errorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(8),
//           borderSide: const BorderSide(color: Colors.red),
//         ),
//         focusedErrorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(8),
//           borderSide: const BorderSide(color: Colors.red, width: 1.5),
//         ),
//         focusColor: const Color(0xFF1A2D90),
//       ),
//     );
//   }
// }

// class _AddBillsState extends State<AddBills> {
//   final _formKey = GlobalKey<FormState>();
//   final _billNoController = TextEditingController();
//   final _lrNoController = TextEditingController();
//   final _dateController = TextEditingController();
//   final _clientNameController = TextEditingController();
//   final _clientGstinController = TextEditingController();
//   final _clientAdressController = TextEditingController();
//   final _hsnCodeController = TextEditingController();
//   final _productDescriptionController = TextEditingController();
//   final _productTypeController = TextEditingController();
//   final _qtyController = TextEditingController();
//   final _boxController = TextEditingController();
//   final _rateController = TextEditingController();
//   final _amountController = TextEditingController();
//   final _discountController = TextEditingController();
//   final _totalController = TextEditingController();
//   final _sgstController = TextEditingController();
//   final _cgstController = TextEditingController();
//   final _igstController = TextEditingController();
//   final _roundoffController = TextEditingController();
//   final _grandTotalController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _rateController.addListener(_calculateAmount);
//     _productTypeController.addListener(_calculateAmount);
//     _qtyController.addListener(_calculateAmount);
//     _discountController.addListener(_calculateTotal);
//     _sgstController.addListener(_calculateGrandTotal);
//     _cgstController.addListener(_calculateGrandTotal);
//     _igstController.addListener(_calculateGrandTotal);
//   }

//   @override
//   void dispose() {
//     _billNoController.dispose();
//     _dateController.dispose();
//     _lrNoController.dispose();
//     _clientNameController.dispose();
//     _clientGstinController.dispose();
//     _clientAdressController.dispose();
//     _hsnCodeController.dispose();
//     _productDescriptionController.dispose();
//     _productTypeController.dispose();
//     _qtyController.dispose();
//     _boxController.dispose();
//     _rateController.dispose();
//     _amountController.dispose();
//     _discountController.dispose();
//     _totalController.dispose();
//     _sgstController.dispose();
//     _cgstController.dispose();
//     _igstController.dispose();
//     _roundoffController.dispose();
//     _grandTotalController.dispose();
//     super.dispose();
//   }

//   void _calculateAmount() {
//     final double product = double.tryParse(_productTypeController.text) ?? 0;
//     final double rate = double.tryParse(_rateController.text) ?? 0;
//     final double qty = double.tryParse(_qtyController.text) ?? 0;
//     final double amount = product * rate * qty;
//     _amountController.text = amount.toStringAsFixed(2);
//     _calculateTotal();
//   }

//   void _calculateTotal() {
//     final double amount = double.tryParse(_amountController.text) ?? 0;
//     final double discount = double.tryParse(_discountController.text) ?? 0;
//     final double total = amount - (discount / 100) * amount;
//     _totalController.text = total.toStringAsFixed(2);
//     _calculateGrandTotal();
//   }

//   void _calculateGrandTotal() {
//     final double total = double.tryParse(_totalController.text) ?? 0;
//     final double sgst = double.tryParse(_sgstController.text) ?? 0;
//     final double cgst = double.tryParse(_cgstController.text) ?? 0;
//     final double igst = double.tryParse(_igstController.text) ?? 0;
//     final double grandTotal = total +
//         (sgst / 100) * total +
//         (cgst / 100) * total +
//         (igst / 100) * total;
//     final double roundedGrandTotal = grandTotal.roundToDouble();
//     final double roundOff = roundedGrandTotal - grandTotal;

//     _grandTotalController.text = roundedGrandTotal.toStringAsFixed(2);
//     _roundoffController.text = roundOff.toStringAsFixed(2);
//   }

//   Future<void> _selectDate(BuildContext context) async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime(2000),
//       lastDate: DateTime(2101),
//     );
//     if (picked != null) {
//       setState(() {
//         _dateController.text = DateFormat.yMd().format(picked);
//       });
//     }
//   }

//   void _generateBill() {
//     if (_formKey.currentState!.validate()) {
//       PdfGenerator.generateAndOpenPdf(
//         billNo: _billNoController.text,
//         lrNo: _lrNoController.text,
//         date: _dateController.text,
//         clientName: _clientNameController.text,
//         clientGstin: _clientGstinController.text,
//         clientAddress: _clientAdressController.text,
//         hsnCode: _hsnCodeController.text,
//         productDescription: _productDescriptionController.text,
//         qty: _qtyController.text,
//         box: _boxController.text,
//         rate: _rateController.text,
//         amount: _amountController.text,
//         discount: _discountController.text,
//         total: _totalController.text,
//         sgst: _sgstController.text,
//         cgst: _cgstController.text,
//         igst: _igstController.text,
//         roundOff: _roundoffController.text,
//         grandTotal: _grandTotalController.text,
//       );
//     }
//   }


//   void _demoBill() {
//     {
//       PdfGenerator.generateAndOpenPdf(
//         billNo:'234',
//         lrNo: '423',
//         date:'2/2/2025',
//         clientName: 'Akshar',
//         clientGstin: 'adhdh26354662',
//         clientAddress: 'Ahd',
//         hsnCode: '234',
//         productDescription: '',
//         qty: '4',
//         box:'4',
//         rate: '100',
//         amount:'1600',
//         discount: '200',
//         total: '1400 ',
//         sgst: '20 ',
//         cgst: '20 ',
//         igst: '20 ',
//         roundOff: ' ',
//         grandTotal:' ',
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("New Bill", style: AppWidget.boldTextFieldStyle()),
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
//                 padding: const EdgeInsets.all(16.0),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(12.0),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.grey.withAlpha(51),
//                       spreadRadius: 3,
//                       blurRadius: 8,
//                     ),
//                   ],
//                 ),
//                 child: Form(
//                   key: _formKey,
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.stretch,
//                     children: [
//                       // ✅ FIXED: Bill/LR Row - separate controllers, no SizedBox inside Row
//                       Row(
//                         children: [
//                           Expanded(
//                             child: Padding(
//                               padding: const EdgeInsets.only(right: 8),
//                               child: MyStyledTextField(
//                                 controller: _billNoController,
//                                 label: 'Bill No.',
//                                 validator: (v) => v?.isEmpty ?? true
//                                     ? 'Enter bill no.'
//                                     : null,
//                               ),
//                             ),
//                           ),
//                           Expanded(
//                             child: Padding(
//                               padding: const EdgeInsets.only(left: 8),
//                               child: MyStyledTextField(
//                                 controller: _lrNoController,
//                                 label: 'LR No.',
//                                 validator: (v) =>
//                                     v?.isEmpty ?? true ? 'Enter LR no.' : null,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 16),

//                       Row(
//                         children: [
//                           Expanded(
//                             child: Padding(
//                               padding: const EdgeInsets.only(right: 8),
//                               child: MyStyledTextField(
//                                 controller: _dateController,
//                                 label: 'Date',
//                                 readOnly: true,
//                                 suffixIcon: const Icon(Icons.calendar_today),
//                                 onTap: () => _selectDate(context),
//                                 validator: (v) =>
//                                     v?.isEmpty ?? true ? 'Enter date' : null,
//                               ),
//                             ),
//                           ),
//                           // Expanded(
//                           //   child: Padding(
//                           //     padding: const EdgeInsets.only(left: 8),
//                           //     child: MyStyledTextField(
//                           //       controller: _hsnCodeController,
//                           //       label: 'HSN Code',
//                           //     ),
//                           //   ),
//                           // ),
//                         ],
//                       ),
//                       const SizedBox(height: 16),

//                       MyStyledTextField(
//                         controller: _clientNameController,
//                         label: 'Client Name',
//                         validator: (v) =>
//                             v?.isEmpty ?? true ? 'Enter client name' : null,
//                       ),
//                       const SizedBox(height: 16),

//                       MyStyledTextField(
//                         controller: _clientGstinController,
//                         label: 'Client GSTIN',
//                         validator: (v) =>
//                             v?.isEmpty ?? true ? 'Enter client GSTIN' : null,
//                       ),
//                       const SizedBox(height: 16),
//                       MyStyledTextField(
//                         controller: _clientAdressController,
//                         label: 'Client Address',
//                         validator: (v) =>
//                             v?.isEmpty ?? true ? 'Enter client address' : null,
//                       ),

//                       MyStyledTextField(
//                         controller: _productDescriptionController,
//                         label: 'Product Description',
//                       ),

//                       const SizedBox(height: 16),

//                       Row(
//                         children: [
//                           Expanded(
//                             child: Padding(
//                               padding: const EdgeInsets.only(right: 8),
//                               child: MyStyledTextField(
//                                 controller: _qtyController,
//                                 label: 'Quantity',
//                                 keyboardType: TextInputType.number,
//                               ),
//                             ),
//                           ),
//                           Expanded(
//                             child: Padding(
//                               padding: const EdgeInsets.only(left: 8),
//                               child: MyStyledTextField(
//                                 controller: _boxController,
//                                 label: 'Boxes',
//                                 keyboardType: TextInputType.number,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 16),

//                       MyStyledTextField(
//                         controller: _rateController,
//                         label: 'Rate',
//                         keyboardType: TextInputType.number,
//                       ),
//                       const SizedBox(height: 16),
//                       MyStyledTextField(
//                         controller: _amountController,
//                         label: 'Amount',
//                         readOnly: true,
//                       ),
//                       const SizedBox(height: 16),
//                       MyStyledTextField(
//                         controller: _discountController,
//                         label: 'Discount',
//                         keyboardType: TextInputType.number,
//                       ),
//                       const SizedBox(height: 16),
//                       MyStyledTextField(
//                         controller: _totalController,
//                         label: 'Total',
//                         readOnly: true,
//                       ),
//                       const SizedBox(height: 16),

//                       // ✅ FIXED: Tax fields - Column instead of broken Row
//                       const Text(
//                         'Taxes:',
//                         style: TextStyle(fontWeight: FontWeight.bold),
//                       ),
//                       const SizedBox(height: 8),
//                       MyStyledTextField(
//                         controller: _sgstController,
//                         label: 'SGST',
//                         keyboardType: TextInputType.number,
//                       ),
//                       const SizedBox(height: 8),
//                       MyStyledTextField(
//                         controller: _cgstController,
//                         label: 'CGST',
//                         keyboardType: TextInputType.number,
//                       ),
//                       const SizedBox(height: 8),
//                       MyStyledTextField(
//                         controller:
//                             _igstController, // ✅ FIXED: separate controller
//                         label: 'IGST',
//                         keyboardType: TextInputType.number,
//                       ),
//                       const SizedBox(height: 16),

//                       // ✅ FIXED: Totals Row - removed SizedBox inside
//                       Row(
//                         children: [
//                           Expanded(
//                             child: MyStyledTextField(
//                               controller: _roundoffController,
//                               label: 'Round Off',
//                               readOnly: true,
//                             ),
//                           ),
//                           const SizedBox(width: 12),
//                           Expanded(
//                             child: MyStyledTextField(
//                               controller: _grandTotalController,
//                               label: 'Grand Total',
//                               readOnly: true,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 24),

//                       // Buttons
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         children: [
//                           ElevatedButton(
//                             onPressed: _demoBill,
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: const Color.fromARGB(
//                                 255,
//                                 191,
//                                 224,
//                                 255,
//                               ),
//                               // button color
//                               foregroundColor: Colors.white,

//                               // text/icon color
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 24,
//                                 vertical: 12,
//                               ),

//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(25),
//                               ),

//                               elevation: 3,
//                             ),
//                             child: Text(
//                               'Generate Bill',
//                               style: AppWidget.headerTextFieldStyle(),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }


// lib/utils/pdf_generator.dart
import 'dart:io';
// import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart' show rootBundle; // For loading assets

class PdfGenerator {
  static String _numberToWords(int number) {
    if (number == 0) return 'Zero';

    const units = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine'
    ];
    const teens = [
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen'
    ];
    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety'
    ];

    String words = '';

    if (number >= 10000000) {
      words += '${_numberToWords(number ~/ 10000000)} Crore ';
      number %= 10000000;
    }
    if (number >= 100000) {
      words += '${_numberToWords(number ~/ 100000)} Lakh ';
      number %= 100000;
    }
    if (number >= 1000) {
      words += '${_numberToWords(number ~/ 1000)} Thousand ';
      number %= 1000;
    }
    if (number >= 100) {
      words += '${_numberToWords(number ~/ 100)} Hundred ';
      number %= 100;
    }
    if (number >= 20) {
      words += '${tens[number ~/ 10]} ';
      number %= 10;
    }
    if (number >= 10) {
      words += '${teens[number - 10]} ';
      number = 0;
    }
    if (number > 0) {
      words += '${units[number]} ';
    }

    return words.trim();
  }

  static String convertToWords(String amount) {
    double num = double.tryParse(amount) ?? 0;
    int rupees = num.floor();
    int paise = ((num - rupees) * 100).round();

    String words = '${_numberToWords(rupees)} Rupees';
    if (paise > 0) {
      words += ' and ${_numberToWords(paise)} Paise';
    }
    words += ' Only';
    return words;
  }

  static Future<void> generateAndOpenPdf({
    required String billNo,
    required String lrNo,
    required String date,
    required String clientName,
    required String clientAddress,
    required String clientGstin,
    required String discount,
    required String total,
    required String sgst,
    required String cgst,
    required String igst,
    required String roundOff,
    required String grandTotal,
    required List<Map<String, String>> products,
  }) async {
    // Load the logo image
    final logoData = await rootBundle.load('assets/AksharBill.png');
    final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(10),
        header: (context) => context.pageNumber == 1
            ? pw.Column(
                children: [
                  _buildHeader(logoImage),
                  _buildPartyAndBillBlock(clientName, clientAddress,
                      clientGstin, billNo, lrNo, date),
                ],
              )
            : pw.Container(),
        build: (context) => [
          _buildItemsGrid(products: products),
          _buildBottomBlock(
            discount: discount,
            total: total,
            sgst: sgst,
            cgst: cgst,
            igst: igst,
            roundOff: roundOff,
            grandTotal: grandTotal,
          ),
          _buildTermsAndSign(logoImage),
        ],
      ),
    );

    final bytes = await pdf.save();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/bill_$billNo.pdf');
    await file.writeAsBytes(bytes);

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => await pdf.save(),
    );

    // 2) 🔥 UPLOAD PDF TO FIREBASE STORAGE
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('bills/$billNo/bill_$billNo.pdf');

      await storageRef.putFile(file);
      final pdfUrl = await storageRef.getDownloadURL();

      // 3) SAVE METADATA + PDF URL TO FIRESTORE
      await FirebaseFirestore.instance.collection('bills').add({
        'billNo': billNo,
        'lrNo': lrNo,
        'date': date,
        'clientName': clientName,
        'clientAddress': clientAddress,
        'clientGstin': clientGstin,
        'products': products,
        'grandTotal': grandTotal,
        'pdfUrl': pdfUrl,
        'createdAt': FieldValue.serverTimestamp(),
      }); // 3.5) UPDATE OR CREATE CLIENT LEDGER

      double billAmount = double.tryParse(grandTotal) ?? 0.0;
      QuerySnapshot clientQuery = await FirebaseFirestore.instance
          .collection('clients')
          .where('gstin', isEqualTo: clientGstin)
          .limit(1)
          .get();

      if (clientQuery.docs.isNotEmpty) {
        // Client exists, update balance
        DocumentReference clientRef = clientQuery.docs.first.reference;
        DocumentSnapshot clientDoc = await clientRef.get();
        double currentBalance = (clientDoc['balance'] ?? 0).toDouble();
        await clientRef.update({
          'lastBillDate': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new client
        await FirebaseFirestore.instance.collection('clients').add({
          'lastBillDate': FieldValue.serverTimestamp(),
        });
      }

      print("✅ Bill saved to Firestore + Storage");
    } catch (e) {
      print("❌ Error: $e");
    }

    // 4) OPEN PDF LOCALLY
  }

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader(pw.MemoryImage logoImage) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GSTIN: 24ASBPM9504C1Z4',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                pw.Text(
                  '|| Swami-Shreeji ||',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ]),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Pranav - 9879929270',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Aakash - 9408890989',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Image(logoImage,
                  width: 400, height: 133.33), // Adjust width/height as needed
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Distributor & Wholesaler in All Kind of Hosiery, Children Wear & Night Wear',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: pw.EdgeInsets.only(
              top: 4,
            ),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                  top: pw.BorderSide(width: 1, color: PdfColors.black)),
            ),
            child: pw.Center(
              child: pw.Text(
                'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style:
                    pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- PARTY & BILL BLOCK ----------
  static pw.Widget _buildPartyAndBillBlock(
      String clientName,
      String clientAddress,
      String clientGstin,
      String billNo,
      String lrNo,
      String date) {
    return pw.Container(
      height: 95,
      padding: const pw.EdgeInsets.only(top: 6, bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left: M/s & GSTIN (about 2/3 width)
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1, color: PdfColors.black),
              ),
              margin: const pw.EdgeInsets.only(right: 6),
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 7,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      pw.Text('M/s.',
                          style: pw.TextStyle(
                              fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(width: 12),
                      pw.Text(clientName,
                          style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    children: [
                      pw.SizedBox(width: 20),
                      pw.Text(
                        clientAddress,
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    children: [
                      pw.Text(
                        'Buyer\'s GSTIN. : ',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Text(
                        clientGstin,
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                ],
              ),
            ),
          ),
          // Right: Bill no / Date / LR
          pw.Expanded(
            flex: 1,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Bill No. :',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.Text(billNo, style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Date :',
                          style: const pw.TextStyle(fontSize: 11)),
                      pw.Text(date, style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'L.R. No. :',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.Text(
                        lrNo,
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- ITEMS GRID (MIDDLE BIG TABLE) ----------
  static pw.Widget _buildItemsGrid({
    required List<Map<String, String>> products,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Left narrow column: No.
        pw.Container(
          width: 40,
          decoration: pw.BoxDecoration(
            border: pw.Border(
                bottom: pw.BorderSide(width: 1, color: PdfColors.black)),
          ),
          child: pw.Column(
            children: [
              _headerCell('No.'),
              ...products.asMap().entries.map((entry) {
                int index = entry.key + 1; // 1-based numbering
                return pw.Container(
                  height: 30, // Fixed row height for consistency
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    '$index',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        // Products column
        pw.Expanded(
          flex: 3,
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _headerCell('Products'),
                ...products.map((product) {
                  return pw.Container(
                    height: 30,
                    padding: const pw.EdgeInsets.all(4),
                    alignment: pw.Alignment.centerLeft,
                    child: pw.Text(
                      product['description'] ?? '',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        // HSN
        pw.Container(
          width: 45,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('HSN'),
              ...products.map((product) {
                return pw.Container(
                  height: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    product['hsn'] ?? '',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        // Qty
        pw.Container(
          width: 40,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('Qty.'),
              ...products.map((product) {
                return pw.Container(
                  height: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    product['qty'] ?? '',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        // Box
        pw.Container(
          width: 40,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('Boxes'),
              ...products.map((product) {
                return pw.Container(
                  height: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    product['box'] ?? '',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        // Rate
        pw.Container(
          width: 50,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('Rate'),
              ...products.map((product) {
                return pw.Container(
                  height: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    product['rate'] ?? '',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
        // Amount Rs Ps
        pw.Container(
          width: 70,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('Amount\nRs.     Ps.'),
              ...products.map((product) {
                return pw.Container(
                  height: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    product['amount'] ?? '',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- BOTTOM BLOCK (BANK + TAX TABLE) ----------
  static pw.Widget _buildBottomBlock({
    required String discount,
    required String total,
    required String sgst,
    required String cgst,
    required String igst,
    required String roundOff,
    required String grandTotal,
  }) {
    return pw.Container(
      height: 160,
      // decoration: const pw.BoxDecoration(
      //   border: pw.Border(
      //     bottom: pw.BorderSide(width: 1, color: PdfColors.black),
      //   ),
      // ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left: Bank + Rupees
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              margin: const pw.EdgeInsets.only(top: 6, right: 6, bottom: 6),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1, color: PdfColors.black),
              ),
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Bank of India',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'A/C No. : 202220110000657',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'IFSC Code : BKID0002022',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                  pw.Spacer(),
                  pw.Container(
                    height: 25,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 1, color: PdfColors.black),
                    ),
                    padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                    child: pw.Row(
                      children: [
                        pw.Text(
                          'Rupees',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                        pw.SizedBox(width: 12),
                        pw.Text(
                          convertToWords(grandTotal),
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Right: Discount / Taxes table
          pw.Expanded(
            flex: 1,
            child: pw.Table(
              border: pw.TableBorder.all(width: 1, color: PdfColors.black),
              columnWidths: const {
                0: pw.FlexColumnWidth(2),
                1: pw.FlexColumnWidth(1),
              },
              children: [
                _taxRow('Discount', '%', discount),
                _taxRow('TOTAL', '', total),
                _taxRow('SGST', '2.5%', sgst),
                _taxRow('CGST', '2.5%', cgst),
                _taxRow('IGST', '5%', igst),
                _taxRow('ROUND OFF', '', roundOff),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        'G.Total',
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        grandTotal,
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- TERMS & SIGNATURE ----------
  static pw.Widget _buildTermsAndSign(pw.MemoryImage logoImage) {
    final pdf = pw.Document();
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Terms & Condition :',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '> Goods Once Sold Will Not Be Accepted Back.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  '> To Pay Aangadiya Will Not Be Accepted.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  '> If Payment Will Be Made After 45 Days, Then 24% Interest Will Be Charged.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  '> Sunday & All Holiday\'s Are Closed.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  '> Subject To Ahmedabad Jurisdiction.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 6),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Row(
                children: [
                  pw.Text(
                    'For, ',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(width: 4),
                  pw.Image(logoImage, width: 150, height: 50), // Adjust size
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Authorised Sign.',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- SMALL HELPERS ----------
  static pw.Widget _headerCell(String text) {
    return pw.Container(
      height: 22,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.all(4),
      decoration: pw.BoxDecoration(
          border: pw.Border(
        bottom: pw.BorderSide(width: 1, color: PdfColors.black),
      )),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _emptyLinesArea() {
    return pw.Expanded(child: pw.SizedBox());
  }

  static pw.TableRow _taxRow(String label, String rightSmall, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: const pw.TextStyle(fontSize: 11)),
              pw.Text(rightSmall, style: const pw.TextStyle(fontSize: 11)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 11),
          ),
        ),
      ],
    );
  }
}
