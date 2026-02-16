// lib/utils/pdf_generator.dart
import 'dart:io';
// import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart' show rootBundle;

// For loading assets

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
    required String voucherType,
    required String parentFolder,
    String? existingBillId,
    Map<String, dynamic>? billData,
  }) async {
    try {
      // ✅ CHECK FOR DUPLICATE BILL NUMBER (only in create mode)
      if (existingBillId == null) {
        final duplicateCheck = await FirebaseFirestore.instance
            .collection('bills')
            .where('billNo', isEqualTo: billNo)
            .limit(1)
            .get();

        if (duplicateCheck.docs.isNotEmpty) {
          throw Exception(
              'Bill #$billNo already exists! Please use a different bill number.');
        }
      }
      // Load the logo image

      final logoData = await rootBundle.load('assets/AksharBill.png');
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
      final PdfPageFormat pageFormat = PdfPageFormat.a4;

      final pdf = pw.Document();

      // If products exceed 12 rows, put items on first page and bottom/terms on a second page
      if (products.length > 12) {
        // First page: header + items only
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
            ],
          ),
        );

        // Second page: bottom block + terms (no repeated header)
        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.all(10),
            header: (context) => pw.Container(),
            build: (context) => [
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
      } else {
        // Single page flow for <=12 products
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
      }

      // ✅ FIXED: Print first, save second

      final bytes = await pdf.save();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/bill_$billNo.pdf');
      await file.writeAsBytes(bytes);

      // 2) 🔥 UPLOAD PDF TO FIREBASE STORAGE
      try {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('bills/$billNo/bill_$billNo.pdf');

        await storageRef.putFile(file);
        final pdfUrl = await storageRef.getDownloadURL();

        // PDF uploaded; continue with creating/updating Firestore document below.
        // ✅ DEFINE billData HERE (THIS WAS MISSING!)
        final Map<String, dynamic> billData = {
          'billNo': billNo,
          'lrNo': lrNo,
          'date': date,
          'clientName': clientName,
          'clientGstin': clientGstin,
          'clientAddress': clientAddress,
          'voucherType': voucherType,
          'parentFolder': parentFolder,
          'products': products,
          'discount': discount,
          'total': total,
          'sgst': sgst,
          'cgst': cgst,
          'igst': igst,
          'roundOff': roundOff,
          'grandTotal': grandTotal,
          'url': pdfUrl,
          'updatedAt': DateTime.now(),
        };

        // ✅ UPDATE OR CREATE
        if (existingBillId != null) {
          // Edit mode: Update existing document
          await FirebaseFirestore.instance
              .collection('bills')
              .doc(existingBillId)
              .update(billData);
          print("✅ Bill updated in Firestore");
        } else {
          // Create mode: Add new document
          billData['createdAt'] = DateTime.now();
          await FirebaseFirestore.instance.collection('bills').add(billData);
          print("✅ Bill created in Firestore");
        }
      } catch (e) {
        print("❌ Firebase error: $e");
        rethrow;
      }
    } catch (e, stackTrace) {
      print("❌ PDF Generation Error: $e");
      print("Stack trace: $stackTrace");
      rethrow;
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
                              fontSize: 12, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(width: 12),
                      pw.Text(clientName,
                          style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    children: [
                      pw.SizedBox(width: 40),
                      pw.Text(
                        clientAddress,
                        style: const pw.TextStyle(fontSize: 12),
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
                            fontSize: 12, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Text(
                        clientGstin,
                        style: const pw.TextStyle(fontSize: 12),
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
              border: pw.Border.all(
            width: 1,
            color: PdfColors.black,
          )),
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
  static pw.Widget _buildTermsAndSign(pw.MemoryImage? logoImage) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      child: pw.Column(
        // ✅ Changed from Row to Column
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
                        fontSize: 11,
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
          // Bottom: Computer generated message
          pw.Center(
            child: pw.Text(
              'This is a Computer Generated Bill and Does Not Require Signature.',
              style: const pw.TextStyle(
                fontSize: 10,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- SMALL HELPERS ----------
  static pw.Widget _headerCell(String text) {
    return pw.Container(
      height: 22,
      margin: pw.EdgeInsets.all(4),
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
