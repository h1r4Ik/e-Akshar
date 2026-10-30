import 'package:e_akshar/widget/widget_support.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';

class ReceiptPdfService {
    static const Map<String, String> _defaultBranding = {
    'name': 'Akshar Depo',
    'gstin': '24APMPM3119F1Z2',
    'contactNo': 'Pranav - 9879929270',
    'phone': 'Aakash - 9408890989',
    'address':
        'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
    'bank': 'KOTAK MAHINDRA BANK',
    'bankAc': '9150233955',
    'ifsc': 'KKBK0000827',
  };

    static Map<String, dynamic> _resolvedBranding(Map<String, dynamic> accountBranding) {
    final Map<String, dynamic> resolved = {};
    _defaultBranding.forEach((key, defaultValue) {
      if (accountBranding.containsKey(key)) {
        resolved[key] = accountBranding[key]?.toString().trim() ?? '';
      } else {
        resolved[key] = defaultValue;
      }
    });
    accountBranding.forEach((key, value) {
      if (!resolved.containsKey(key)) {
        resolved[key] = value;
      }
    });
    return resolved;
  }

  static Future<Uint8List?> _loadBrandingLogoBytes(Map<String, dynamic> branding) async {
    final logoData = branding['logoData'];
    if (logoData is Uint8List && logoData.isNotEmpty) {
      return logoData;
    }
    
    try {
      final data = await rootBundle.load('assets/AksharBill.png');
      return data.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader(pw.MemoryImage? logoImage, Map<String, dynamic> branding) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Stack(
            alignment: pw.Alignment.center,
            children: [
              if ((branding['gstin'] ?? '').toString().trim().isNotEmpty)
                pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Text(
                    'GSTIN: ${branding['gstin']}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              pw.Align(
                alignment: pw.Alignment.center,
                child: pw.Text(
                  '|| Swami-Shreeji ||',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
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
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
               if (logoImage != null) ...[
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Image(logoImage, width: 270, height: 90),
              ],
            ),
          ] else ...[
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                branding['name'].toString(),
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
          ], ],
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
                branding['address'] ?? 'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                style:
                    pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTermsAndSign(pw.MemoryImage? logoImage, Map<String, dynamic> branding) {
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
    required Map<String, dynamic> accountBranding,
    required BuildContext context,
    required  updatedAt,
  }) async {
       final accountId = Provider.of<AccountProvider>(context, listen: false).activeAccountId;
      final receiptCollection = FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .collection('receipts');

 

    final pdf = pw.Document();
    final formattedAmount =
        double.tryParse(amount)?.toStringAsFixed(2) ?? amount;
      final branding = _resolvedBranding(accountBranding);
      final logoBytes = await _loadBrandingLogoBytes(branding);
      final logoImage = logoBytes == null ? null : pw.MemoryImage(logoBytes);

      final PdfPageFormat pageFormat = PdfPageFormat.a4;
;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(10),
        header: (context) => context.pageNumber == 1
            ? pw.Column(
                children: [
                  _buildHeader(logoImage, branding),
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
                      updatedAt is Timestamp
                          ? DateFormat('dd-MM-yyyy HH:mm:ss')
                              .format(updatedAt.toDate())
                          : updatedAt is DateTime
                              ? DateFormat('dd-MM-yyyy HH:mm:ss')
                                  .format(updatedAt)
                              : DateFormat('dd-MM-yyyy HH:mm:ss')
                                  .format(DateTime.now()),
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
          _buildTermsAndSign(logoImage, branding),
        ],
      ),
    );

    return await pdf.save();
  }

  static Future<String> uploadReceiptPdfToFirebase({
    required Uint8List pdfBytes,
    required String receiptNo,
    required String clientName,
    required String accountId,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = clientName.replaceAll(RegExp(r'[^\w\s-]'), '_');

    final fileName = '${safeName}_${receiptNo}.pdf';
    final ref = FirebaseStorage.instance.ref().child('accounts/$accountId/receipts/$fileName');

    try {
      await ref.getDownloadURL();
      await ref.delete();
    } catch (e) {
      // Ignore if file doesn't exist
    }

    await ref.putData(
        pdfBytes, SettableMetadata(contentType: 'application/pdf'));
    return await ref.getDownloadURL();
  }
}
