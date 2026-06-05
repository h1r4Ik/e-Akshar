import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/widget/snackbar.dart';

enum NoteType { debitNote, creditNote }

class DebitCreditNotePdfService {
  // ---------- NUMBER TO WORDS CONVERSION ----------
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

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader(pw.MemoryImage logoImage) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      padding: const pw.EdgeInsets.only(top: 4, bottom: 8, right: 4, left: 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GSTIN: 24APMPM3119F1Z2',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                pw.Text(
                  '|| Swami-Shreeji ||',
                  style: pw.TextStyle(
                    fontSize: 10,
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
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Aakash - 9408890989',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Image(logoImage, width: 270, height: 90),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: pw.EdgeInsets.only(top: 4),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                  top: pw.BorderSide(width: 1, color: PdfColors.black)),
            ),
            child: pw.Center(
              child: pw.Text(
                'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style:
                    pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- PARTY & NOTE BLOCK ----------
  static pw.Widget _buildPartyAndNoteBlock(
    String clientName,
    String clientAddress,
    String clientCPS,
    String clientGstin,
    String noteNo,
    String date,
    String billRef,
    String reason,
    String noteType,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6, bottom: 5),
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
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 2),
                    child: pw.Row(
                      children: [
                        pw.Text('M/s.',
                            style: pw.TextStyle(
                                fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(width: 6),
                        pw.Expanded(
                          child: pw.Text(
                            clientName,
                            maxLines: 1,
                            style: pw.TextStyle(
                                fontSize:
                                    FontWidget.getNameSize(clientName, 10, 8),
                                fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 4),
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 25, bottom: 2),
                    child: pw.Text(
                      clientAddress,
                      maxLines: 1,
                      style: pw.TextStyle(
                          fontSize:
                              FontWidget.getAddressSize(clientAddress, 8, 6)),
                    ),
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 4),
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 25, bottom: 2),
                    child: pw.Text(
                      clientCPS,
                      maxLines: 1,
                      style: pw.TextStyle(
                          fontSize: FontWidget.getCitySize(clientCPS, 9, 8)),
                    ),
                  ),
                  pw.Container(height: 0.5, color: PdfColors.black),
                  pw.SizedBox(height: 5),
                  pw.Row(
                    children: [
                      pw.Text('GSTIN. : ',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(width: 4),
                      pw.Expanded(
                        child: pw.Text(
                          clientGstin,
                          maxLines: 1,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Right: Note info
          pw.Expanded(
            flex: 1,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Note No. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(noteNo, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Date :',
                          style: const pw.TextStyle(fontSize: 9)),
                      pw.Text(date, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Bill Ref. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(billRef, style: const pw.TextStyle(fontSize: 9)),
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

  // ---------- ITEMS GRID ----------
  static pw.Widget _buildItemsGrid({
    required List<Map<String, String>> products,
    int startingIndex = 0,
    double minHeight = 300,
  }) {
    final int pageSize = 25;
    final remainder = products.length % pageSize;
    final int emptyCount = remainder <= 15 ? 0 : pageSize - remainder;

    final displayProducts = [
      ...products,
      ...List.generate(emptyCount, (_) => <String, String>{}),
    ];

    final totalQty = products.fold(
      0.0,
      (sum, p) => sum + (double.tryParse(p['qty'] ?? '') ?? 0.0),
    );
    final totalQtyDisplay = totalQty % 1 == 0
        ? totalQty.toInt().toString()
        : totalQty.toStringAsFixed(2);

    String formatQty(String? qty) {
      final double val = double.tryParse(qty ?? '') ?? 0.0;
      return val.toInt().toString();
    }

    return pw.SizedBox(
      height: minHeight,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // No. column
          pw.Container(
            width: 40,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('No.'),
                ...displayProducts.asMap().entries.map((entry) {
                  int index = startingIndex + entry.key + 1;
                  final bool isBlank = entry.value.isEmpty;
                  return pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: isBlank
                        ? pw.SizedBox()
                        : pw.Text(
                            '$index',
                            style: const pw.TextStyle(fontSize: 10),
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
                  ...displayProducts.map((product) {
                    return pw.Container(
                      height: 15,
                      padding: const pw.EdgeInsets.all(4),
                      alignment: pw.Alignment.centerLeft,
                      child: pw.Text(
                        product['description'] ?? '',
                        style: pw.TextStyle(
                            fontSize: FontWidget.getProductDescriptSize(
                                product['description'] ?? '', 8, 8)),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          // HSN column
          pw.Container(
            width: 65,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('HSN'),
                ...displayProducts.map((product) {
                  return pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      product['hsn'] ?? '',
                      style: pw.TextStyle(
                          fontSize: FontWidget.getHSNSize(
                              product['hsn'] ?? '', 9, 8)),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Qty column
          pw.Container(
            width: 40,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('Qty.'),
                ...displayProducts.map((product) {
                  return pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      formatQty(product['qty']),
                      style: pw.TextStyle(
                          fontSize: FontWidget.getQtySize(
                              formatQty(product['qty']), 9, 8)),
                    ),
                  );
                }),
                pw.SizedBox(height: 4),
                pw.Container(
                  margin: const pw.EdgeInsets.symmetric(horizontal: 4),
                  height: 15,
                  alignment: pw.Alignment.center,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                        top: pw.BorderSide(width: 1, color: PdfColors.black)),
                  ),
                  child: pw.Text(
                    totalQtyDisplay,
                    style: pw.TextStyle(
                        fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          // Rate column
          pw.Container(
            width: 50,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('Rate'),
                ...displayProducts.map((product) {
                  return pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      (product['rate'] ?? '').toString(),
                      style: pw.TextStyle(
                          fontSize: FontWidget.getRateSize(
                              (product['rate'] ?? '').toString(), 9, 8)),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Amount column
          pw.Container(
            width: 70,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('Amount'),
                ...displayProducts.map((product) {
                  return pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      product['amount'] ?? '',
                      style: pw.TextStyle(
                          fontSize: FontWidget.getAmountSize(
                              product['amount'] ?? '', 9, 8)),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- BOTTOM BLOCK (TAX TABLE) ----------
  static pw.Widget _buildBottomBlock({
    required String discount,
    required String discountAmount,
    required String total,
    required String taxableAmount,
    required String sgst,
    required String sgstAmount,
    required String cgst,
    required String cgstAmount,
    required String igst,
    required String igstAmount,
    required String roundOff,
    required String grandTotal,
  }) {
    return pw.Container(
      height: 148,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left: Bank + Rupees
          pw.Expanded(
            flex: 2,
            child: pw.Container(
              margin: const pw.EdgeInsets.only(top: 4, right: 4, bottom: 4),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1, color: PdfColors.black),
              ),
              padding: const pw.EdgeInsets.all(6),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'KOTAK MAHINDRA BANK',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'A/C No. : 9150233955',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'IFSC Code : KKBK0000827',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Spacer(),
                  pw.Container(
                    height: 35,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 1, color: PdfColors.black),
                    ),
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Rupees',
                          style: pw.TextStyle(
                              fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Expanded(
                          child: pw.Text(
                            convertToWords(grandTotal),
                            style: const pw.TextStyle(
                                fontSize: 9, lineSpacing: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Right: Taxes table
          pw.Expanded(
            flex: 1,
            child: pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Table(
                border: pw.TableBorder.all(width: 1, color: PdfColors.black),
                columnWidths: const {
                  0: pw.FlexColumnWidth(2),
                  1: pw.FlexColumnWidth(1),
                },
                children: [
                  _taxRow('TOTAL', '', total),
                  _taxDiscRow('Discount', discount, discountAmount),
                  _taxRow('Taxable Amt.', '', taxableAmount),
                  _taxDiscRow('SGST', sgst, sgstAmount),
                  _taxDiscRow('CGST', cgst, cgstAmount),
                  _taxDiscRow('IGST', igst, igstAmount),
                  _taxRow('ROUND OFF', '', roundOff),
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: pw.Text(
                          'G.Total',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: pw.Text(
                          grandTotal,
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            fontSize:
                                FontWidget.getFooterSize(grandTotal, 10, 7),
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- TERMS & SIGNATURE ----------
  static pw.Widget _buildTermsAndSign(pw.MemoryImage? logoImage) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Terms & Condition :',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '> Goods Once Sold Will Not Be Accepted Back.',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      '> To Pay Aangadiya Will Not Be Accepted.',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      '> If Payment Will Be Made After 45 Days, Then 24% Interest Will Be Charged.',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      '> Subject To Ahmedabad Jurisdiction.',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'For,',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    if (logoImage != null)
                      pw.Image(logoImage, width: 100, height: 33),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'This is a computer generated note and does not require a physical signature.',
              style: pw.TextStyle(
                fontSize: 10,
                fontStyle: pw.FontStyle.italic,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- SMALL HELPERS ----------
  static pw.Widget _headerCell(String text) {
    return pw.Container(
      height: 20,
      margin: pw.EdgeInsets.all(3),
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.all(3),
      decoration: pw.BoxDecoration(
          border: pw.Border(
        bottom: pw.BorderSide(width: 1, color: PdfColors.black),
      )),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.TableRow _taxRow(String label, String rightSmall, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
              pw.Text(rightSmall, style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: FontWidget.getFooterSize(value, 10, 7),
            ),
          ),
        ),
      ],
    );
  }

  static pw.TableRow _taxDiscRow(
    String label,
    String percentValue,
    String amount,
  ) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
              pw.Text('$percentValue%',
                  style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Text(
            amount,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
                fontSize: FontWidget.getFooterSize(amount, 10, 7)),
          ),
        ),
      ],
    );
  }

  // ---------- MAIN PDF GENERATION & SAVE ----------
  static Future<void> generateAndSaveNote({
    required NoteType noteType,
    required String noteNo,
    required String date,
    required String billRef,
    required String reason,
    required String clientName,
    required String clientGstin,
    required String clientAddress,
    required String clientCPS,
    required List<Map<String, String>> products,
    required String discount,
    required String discountAmount,
    required String total,
    required String taxableAmount,
    required String sgst,
    required String sgstAmount,
    required String cgst,
    required String cgstAmount,
    required String igst,
    required String igstAmount,
    required String roundOff,
    required String grandTotal,
    required BuildContext context,
    String? existingNoteId,
  }) async {
    try {
      // Get logo
      final logoData = await rootBundle.load('assets/AksharBill.png');
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

      // Generate PDF
      final pdf = pw.Document();
      const itemsPerPage = 25;

      final paginatedProducts = _paginateProducts(products, itemsPerPage);
      final int totalPages = paginatedProducts.length;

      for (int pageNum = 0; pageNum < totalPages; pageNum++) {
        final isLastPage = pageNum == totalPages - 1;
        final int pageNumber = pageNum + 1;
        final int startingIndex = pageNum * itemsPerPage;
        final List<Map<String, String>> pageProducts =
            paginatedProducts[pageNum];

        final noteTypeStr =
            noteType == NoteType.debitNote ? 'Debit Note' : 'Credit Note';

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.all(8),
            header: (context) => pw.Column(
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
                      noteTypeStr.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                  ),
                ),
                _buildPartyAndNoteBlock(
                  clientName,
                  clientAddress,
                  clientCPS,
                  clientGstin,
                  noteNo,
                  date,
                  billRef,
                  reason,
                  noteTypeStr,
                ),
              ],
            ),
            build: (context) => [
              _buildItemsGrid(
                products: pageProducts,
                startingIndex: startingIndex,
                minHeight: 300,
              ),
              if (isLastPage)
                pw.Column(
                  children: [
                    _buildBottomBlock(
                      discount: discount,
                      discountAmount: discountAmount,
                      total: total,
                      taxableAmount: taxableAmount,
                      sgst: sgst,
                      sgstAmount: sgstAmount,
                      cgst: cgst,
                      cgstAmount: cgstAmount,
                      igst: igst,
                      igstAmount: igstAmount,
                      roundOff: roundOff,
                      grandTotal: grandTotal,
                    ),
                    _buildTermsAndSign(logoImage),
                  ],
                )
            ],
          ),
        );
      }

      final Uint8List bytes = await pdf.save();

      // Save file
      File? savedFile;
      String savedPath = '';

      if (Platform.isAndroid || Platform.isIOS) {
        Directory? dir;
        if (Platform.isAndroid) {
          dir = await getDownloadsDirectory();
          dir ??= await getExternalStorageDirectory();
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        final safeClientName =
            clientName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
        final noteTypeStr =
            noteType == NoteType.debitNote ? 'DN' : 'CN';
        final fileName =
            '${noteTypeStr}_${safeClientName}_$noteNo.pdf';
        savedFile =
            File('${(dir ?? await getTemporaryDirectory()).path}/$fileName');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final billsFolder = Directory(
            r'D:\OneDrive\Desktop\AksharDepo\Bills\' + clientName);
        await billsFolder.create(recursive: true);
        final noteTypeStr =
            noteType == NoteType.debitNote ? 'DN' : 'CN';
        savedFile =
            File('${billsFolder.path}/${noteTypeStr}_${clientName}_$noteNo.pdf');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      }

      // Upload to Firebase
      String? pdfUrl;
      try {
        if (savedFile != null) {
          final collectionName =
              noteType == NoteType.debitNote ? 'debit_notes' : 'credit_notes';
          final storageRef = FirebaseStorage.instance
              .ref()
              .child('$collectionName/$noteNo/note_$noteNo.pdf');
          await storageRef.putFile(savedFile);
          pdfUrl = await storageRef.getDownloadURL();
        }
      } catch (e) {
        debugPrint("Firebase Storage error (non-critical): $e");
      }

      // Save to Firestore
      final collectionName =
          noteType == NoteType.debitNote ? 'Debit_notes' : 'credit_notes';

      final noteData = {
        'noteNo': noteNo,
        'date': date,
        'billRef': billRef,
        'reason': reason,
        'clientName': clientName,
        'clientGstin': clientGstin,
        'clientAddress': clientAddress,
        'clientCPS': clientCPS,
        'products': products,
        'discount': discount,
        'discountAmount': discountAmount,
        'taxableAmount': taxableAmount,
        'total': total,
        'sgstAmount': sgstAmount,
        'cgstAmount': cgstAmount,
        'igstAmount': igstAmount,
        'sgst': sgst,
        'cgst': cgst,
        'igst': igst,
        'roundOff': roundOff,
        'grandTotal': grandTotal,
        'updatedAt': Timestamp.now(),
        if (pdfUrl != null) 'pdfUrl': pdfUrl,
      };

      if (existingNoteId != null) {
        await FirebaseFirestore.instance
            .collection(collectionName)
            .doc(existingNoteId)
            .update(noteData);
      } else {
        noteData['createdAt'] = Timestamp.now();
        await FirebaseFirestore.instance
            .collection(collectionName)
            .add(noteData);
      }

      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message:
              '${noteType == NoteType.debitNote ? 'Debit' : 'Credit'} note created successfully!',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      debugPrint('Error generating note: $e');
      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
      rethrow;
    }
  }

  static List<List<Map<String, String>>> _paginateProducts(
      List<Map<String, String>> products, int itemsPerPage) {
    final pages = <List<Map<String, String>>>[];
    for (int i = 0; i < products.length; i += itemsPerPage) {
      final end = (i + itemsPerPage < products.length)
          ? i + itemsPerPage
          : products.length;
      pages.add(products.sublist(i, end));
    }
    if (pages.isEmpty) {
      pages.add([]);
    }
    return pages;
  }
}
