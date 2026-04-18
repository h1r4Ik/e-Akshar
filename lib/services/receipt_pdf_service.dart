import 'dart:typed_data';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart' show rootBundle;

class ReceiptPdfService {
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
                'GSTIN: 24APMPM3119F1Z2',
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
                  width: 300, height: 100), // Adjust width/height as needed
            ],
          ),
          // pw.SizedBox(height: 4),
          // pw.Center(
          //   child: pw.Text(
          //     'Distributor & Wholesaler in All Kind of Hosiery, Children Wear & Night Wear',
          //     style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          //   ),
          // ),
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

  static pw.Widget _buildTermsAndSign(pw.MemoryImage? logoImage) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      child: pw.Column(
        //  Changed from Row to Column
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Terms section
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              // Left: Terms & Conditions
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Terms & Conditions :',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '> All Due payments should be cleared on time.',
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
              pw.SizedBox(width: 20),
              // Right: Logo signature
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'For,',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    if (logoImage != null)
                      pw.Image(logoImage, width: 120, height: 40),
                  ],
                ),
              ),
            ],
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
                'This is a Computer Generated Receipt and Does Not Require Signature.',
                style:
                    pw.TextStyle(fontSize: 13, fontStyle: pw.FontStyle.italic),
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
      String clientCPS,
      String clientGstin,
      String receiptNo,
      String date) {
    return pw.Container(
      height: 100,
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
                      pw.SizedBox(width: 6),
                      pw.Text(clientName,
                          style: pw.TextStyle(
                              fontSize:
                                  FontWidget.getNameSize(clientName, 10, 8),
                              fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 25, bottom: 2),
                    child: pw.Text(
                      clientAddress,
                      maxLines: 1,
                      style: pw.TextStyle(
                          fontSize:
                              FontWidget.getAddressSize(clientAddress, 10, 6)),
                    ),
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),

                  // 3. City (Line 3)
                  pw.Container(
                    height: 12,
                    padding: const pw.EdgeInsets.only(left: 25, bottom: 2),
                    child: pw.Text(
                      clientCPS,
                      maxLines: 1,
                      style: pw.TextStyle(
                          fontSize: FontWidget.getCitySize(clientCPS, 10, 8)),
                    ),
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 6),

                  pw.Row(
                    children: [
                      pw.Text(
                        'GSTIN. : ',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Text(
                        clientGstin,
                        style: const pw.TextStyle(fontSize: 10),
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
                    vertical: 15,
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
                    vertical: 15,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Receipt No.:',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.Text(
                        receiptNo,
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

  static pw.TableRow _taxRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: pw.TextStyle(fontSize: 12)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
                fontSize: FontWidget.getProductDescriptSize(value, 11, 8)),
          ),
        ),
      ],
    );
  }

  static Future<Uint8List> generateReceiptReceipt({
    required String receiptNo,
    required String date,
    required String clientName,
    required String clientGstin,
    required String clientAddress,
    required String clientCPS,
    required String amount,
    required String receiptMode,
    required String remarks,
    required String billRefNo,
    required String billAmount,
    required Timestamp updatedAt,
  }) async {
    final pdf = pw.Document();
    final formattedAmount =
        double.tryParse(amount)?.toStringAsFixed(2) ?? amount;
    final logoData = await rootBundle.load('assets/AksharBill.png');
    final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    final PdfPageFormat pageFormat = PdfPageFormat.a4;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(10),
        header: (context) => context.pageNumber == 1
            ? pw.Column(
                children: [
                  _buildHeader(logoImage),
                  pw.Container(
                    margin: const pw.EdgeInsets.only(top: 4),
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 1, color: PdfColors.black),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'PAYMENT RECEIPT',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.black,
                        ),
                      ),
                    ),
                  ),
                  _buildPartyAndBillBlock(clientName, clientAddress, clientCPS,
                      clientGstin, receiptNo, date),
                ],
              )
            : pw.Container(),
        build: (context) => [
          pw.Table(
            border: pw.TableBorder.all(width: 1, color: PdfColors.black),
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(1),
            },
            children: [
              _taxRow('Amount Received', amount),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 10, horizontal: 5),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Received On',
                            style: pw.TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 10, horizontal: 5),
                    child: pw.Text(
                      DateFormat('dd-MM-yyyy HH:mm:ss')
                          .format(updatedAt.toDate()),
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              _taxRow('Payment Mode', receiptMode),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 10, horizontal: 5),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Against Bill',
                            style: pw.TextStyle(
                              fontSize: 12,
                            )),
                      ],
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 10, horizontal: 5),
                    child: pw.Text(
                      billRefNo,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              if (remarks != "") _taxRow('Remarks', remarks),
            ],
          ),
          pw.SizedBox(height: 8),
          _buildTermsAndSign(logoImage),
        ],
      ),
    );

    return await pdf.save();
  }

  static Future<String> uploadReceiptPdfToFirebase({
    required Uint8List pdfBytes,
    required String receiptNo,
    required String clientName,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = clientName.replaceAll(RegExp(r'[^\w\s-]'), '_');
    final fileName = '${safeName}_${receiptNo}_$timestamp.pdf';
    final ref = FirebaseStorage.instance.ref().child('receipts/$fileName');

    await ref.putData(
        pdfBytes, SettableMetadata(contentType: 'application/pdf'));
    return await ref.getDownloadURL();
  }
}
