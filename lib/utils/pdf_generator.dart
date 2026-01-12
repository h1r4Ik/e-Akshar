// lib/utils/pdf_generator.dart
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';



class PdfGenerator {
  static Future<void> generateAndOpenPdf({
    required String billNo,
    required String date,
    required String clientName,
    required String hsnCode,
    required String productDescription,
    required String qty,
    required String box,
    required String rate,
    required String amount,
    required String discount,
    required String total,
    required String sgst,
    required String cgst,
    required String igst,
    required String roundOff,
    required String grandTotal,
  }) async {
    final pdf = pw.Document();
  
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(10),
        build: (context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1.2, color: PdfColors.black),
            ),
            padding: const pw.EdgeInsets.all(4),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                _buildPartyAndBillBlock(billNo, date),
                _buildItemsGrid(
                  productDescription: productDescription,
                  hsnCode: hsnCode,
                  qty: qty,
                  box: box,
                  rate: rate,
                  amount: amount,
                ),
                _buildBottomBlock(
                  discount: discount,
                  total: total,
                  sgst: sgst,
                  cgst: cgst,
                  igst: igst,
                  roundOff: roundOff,
                  grandTotal: grandTotal,
                ),
                _buildTermsAndSign(),
              ],
            ),
          );
        },
      ),
    );

    final bytes = await pdf.save();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/bill_$billNo.pdf');
    await file.writeAsBytes(bytes);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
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
        'date': date,
        'clientName': clientName,
        'productDescription': productDescription,
        'grandTotal': grandTotal,
        'pdfUrl': pdfUrl, 
        'createdAt': FieldValue.serverTimestamp(),
      });

      print("✅ Bill saved to Firestore + Storage");
    } catch (e) {
      print("❌ Error: $e");
    }

    // 4) OPEN PDF LOCALLY
  
  }

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader() {
    return pw.Container(
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 1, color: PdfColors.black),
        ),
      ),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GSTIN: 24ASBPM9504C1Z4',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.Center(
                child: pw.Text(
                  '|| स्वामी-श्रीજી ||',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Pranav - 9879929270',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                  pw.Text(
                    'Aakash - 9408890989',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'AKSHAR ENTERPRISE',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Distributor & Wholesaler in All Kind of Hosiery, Children Wear & Night Wear',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
          pw.Container(
            height: 3,
            color: PdfColors.grey300,

            child: pw.Center(
              child: pw.Text(
                'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- PARTY & BILL BLOCK ----------
  static pw.Widget _buildPartyAndBillBlock(String billNo, String date) {
    return pw.Container(
      height: 90,
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 1, color: PdfColors.black),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left: M/s & GSTIN (about 2/3 width)
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  right: pw.BorderSide(width: 1, color: PdfColors.black),
                ),
              ),
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('M/s.', style: const pw.TextStyle(fontSize: 9)),
                  pw.SizedBox(height: 4),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Buyer\'s GSTIN.',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.SizedBox(height: 4),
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
                  height: 30,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(width: 1, color: PdfColors.black),
                    ),
                  ),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Bill No. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(billNo, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
                pw.Container(
                  height: 30,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(width: 1, color: PdfColors.black),
                    ),
                  ),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Date :', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text(date, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
                pw.Container(
                  height: 30,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'L.R. No. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        '__________',
                        style: const pw.TextStyle(fontSize: 9),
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
    required String productDescription,
    required String hsnCode,
    required String qty,
    required String box,
    required String rate,
    required String amount,
  }) {
    return pw.Container(
      height: 340,
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 1, color: PdfColors.black),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left narrow column: No.
          pw.Container(
            width: 30,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(children: [_headerCell('No.'), _emptyLinesArea()]),
          ),
          // Size column
          pw.Container(
            width: 40,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(
              children: [_headerCell('Size'), _emptyLinesArea()],
            ),
          ),
          // Big Products column
          pw.Expanded(
            flex: 3,
            child: pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  right: pw.BorderSide(width: 1, color: PdfColors.black),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _headerCell('Products'),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      productDescription,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
                  pw.Expanded(child: pw.SizedBox()),
                ],
              ),
            ),
          ),
          // HSN
          pw.Container(
            width: 45,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(
              children: [
                _headerCell('HSN'),
                pw.Center(
                  child: pw.Text(
                    hsnCode,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
          // Qty
          pw.Container(
            width: 35,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(
              children: [
                _headerCell('Qty.'),
                pw.Center(
                  child: pw.Text(qty, style: const pw.TextStyle(fontSize: 9)),
                ),
              ],
            ),
          ),
          // Box
          pw.Container(
            width: 35,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(
              children: [
                _headerCell('Box'),
                pw.Center(
                  child: pw.Text(box, style: const pw.TextStyle(fontSize: 9)),
                ),
              ],
            ),
          ),
          // Rate
          pw.Container(
            width: 50,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                right: pw.BorderSide(width: 1, color: PdfColors.black),
              ),
            ),
            child: pw.Column(
              children: [
                _headerCell('Rate'),
                pw.Center(
                  child: pw.Text(rate, style: const pw.TextStyle(fontSize: 9)),
                ),
              ],
            ),
          ),
          // Amount Rs Ps
          pw.Container(
            width: 70,
            child: pw.Column(
              children: [
                _headerCell('Amount\nRs.     Ps.'),
                pw.Center(
                  child: pw.Text(
                    amount,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
      height: 120,
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 1, color: PdfColors.black),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left: Bank + Rupees
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  right: pw.BorderSide(width: 1, color: PdfColors.black),
                ),
              ),
              padding: const pw.EdgeInsets.all(6),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Bank of India',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'A/C No. : 202220110000657',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                  pw.Text(
                    'IFSC Code : BKID0002022',
                    style: const pw.TextStyle(fontSize: 8),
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
                          style: const pw.TextStyle(fontSize: 9),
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
                        'G. Total',
                        style: pw.TextStyle(
                          fontSize: 9,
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
                          fontSize: 9,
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
  static pw.Widget _buildTermsAndSign() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '• Goods Once Sold Will Not Be Accepted Back.',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  '• To Pay Aangadiya Will Not Be Accepted.',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  '• If Payment Will Be Made After 45 Days, Then 24% Interest Will Be Charged.',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  '• Sunday & All Holiday\'s Are Closed.',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  '• Subject To Ahmedabad Jurisdiction.',
                  style: const pw.TextStyle(fontSize: 7),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 6),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'For, AKSHAR ENTERPRISE',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Authorised Sign.',
                style: const pw.TextStyle(fontSize: 7),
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
      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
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
              pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
              pw.Text(rightSmall, style: const pw.TextStyle(fontSize: 7)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 8),
          ),
        ),
      ],
    );
  }
}
