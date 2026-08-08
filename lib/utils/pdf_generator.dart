// lib/utils/pdf_generator.dart
import 'dart:io';
import 'dart:math' as math;

// import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

class PdfGenerator {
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

  static Map<String, dynamic> _resolvedBranding(
      Map<String, dynamic> accountBranding) {
    final Map<String, dynamic> resolved = {};
    _defaultBranding.forEach((key, defaultValue) {
      final value = accountBranding[key];
      resolved[key] = (value != null && value.toString().trim().isNotEmpty)
          ? value.toString().trim()
          : defaultValue;
    });
    accountBranding.forEach((key, value) {
      if (!resolved.containsKey(key)) {
        resolved[key] = value;
      }
    });
    return resolved;
  }

  static Future<Uint8List?> _loadBrandingLogoBytes(
      Map<String, dynamic> branding) async {
    final logoData = branding['logoData'];
    if (logoData is Uint8List && logoData.isNotEmpty) {
      return logoData;
    }

    try {
      final data = await rootBundle.load('assets/AksharBill.png');
      return data.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error loading fallback logo asset: $e');
      return null;
    }
  }

  static Future<void> generateAndOpenPdf({
    required String billNo,
    required String lrNo,
    required String date,
    required String party,
    required String clientName,
    required String clientCPS,
    required String clientAddress,
    required String clientCity,
    required String clientPin,
    required String clientState,
    required int billFormat,
    required String clientGstin,
    required String discount,
    required String discountAmount,
    required String total,
    required String taxableAmount,
    required String sgstAmount,
    required String cgstAmount,
    required String igstAmount,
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
    required Map<String, dynamic> accountBranding,
    required String receiptStatus,
    required BuildContext context, //  ADD CONTEXT
  }) async {
    try {
      final accountId =
          Provider.of<AccountProvider>(context, listen: false).activeAccountId;
      final billsCollection = FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .collection('bills');

      //  CHECK FOR DUPLICATE BILL NUMBER (only in create mode)
      if (existingBillId == null) {
        final duplicateCheck = await billsCollection
            .where('billNo', isEqualTo: billNo)
            .limit(1)
            .get();

        if (duplicateCheck.docs.isNotEmpty) {
          throw Exception(
              'Bill #$billNo already exists! Please use a different bill number.');
        }
      }

      final branding = _resolvedBranding(accountBranding);
      final logoBytes = await _loadBrandingLogoBytes(branding);
      final logoImage = logoBytes == null ? null : pw.MemoryImage(logoBytes);
      final PdfPageFormat pageFormat = PdfPageFormat.a4;

      final pdf = pw.Document();

      const itemsPerPage = 38;
      const double maxGridHeight = 300;

      //product pages
      // Calculate total quantity across ALL products (not just this page)
      final double totalQtyAllPages = products.where((p) {
        final qty = double.tryParse(p['qty'] ?? '') ?? 0.0;
        return qty > 0;
      }).fold(
        0.0,
        (sum, p) => sum + (double.tryParse(p['qty'] ?? '') ?? 0.0),
      );

      final paginatedProducts = _paginateProducts(products, itemsPerPage);
      const int pageSize = 38;
      final int remainder = products.length % pageSize;
      debugPrint('remainder= $remainder');
      final bool forceExtraSummaryPage = remainder >= 26 || remainder == 0;
      debugPrint('forceExtraSummaryPage = $forceExtraSummaryPage');
      final int totalPages =
          paginatedProducts.length + (forceExtraSummaryPage ? 1 : 0);
      debugPrint('totalPages = $totalPages');
      //all pages
      for (int pageNum = 0; pageNum < totalPages; pageNum++) {
        final bool isForcedLastPage =
            forceExtraSummaryPage && pageNum == totalPages - 1;
        debugPrint('forceLastPage = $isForcedLastPage');
        final bool isLastPage = pageNum == totalPages - 1;
        debugPrint('LastPage = $isLastPage');
        final int pageNumber = pageNum + 1;
        final int startingIndex = pageNum * itemsPerPage;

        final List<Map<String, String>> pageProducts = isForcedLastPage
            ? <Map<String, String>>[]
            : paginatedProducts[pageNum];

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.all(15),
            header: (context) => pw.Column(
              children: [
                _buildHeader(logoImage, branding),
                _buildPartyAndBillBlock(
                  clientName,
                  clientAddress,
                  clientCPS,
                  clientGstin,
                  billNo,
                  lrNo,
                  party,
                  date,
                ),
              ],
            ),
            build: (context) => [
              _buildItemsGrid(
                products: pageProducts,
                billFormat: billFormat,
                startingIndex:
                    isForcedLastPage ? products.length : startingIndex,
                minHeight: 380,
                totalQtyAllPages: totalQtyAllPages,
              ),
              if (!isLastPage)
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 4),
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    'Continued on page ${pageNumber + 1}...',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontStyle: pw.FontStyle.italic,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              if (isLastPage)
                pw.Column(
                  children: [
                    _buildBottomBlock(
                      discount: discount,
                      discountAmount: discountAmount,
                      billFormat: billFormat,
                      total: total,
                      sgst: sgst,
                      cgst: cgst,
                      taxableAmount: taxableAmount,
                      sgstAmount: sgstAmount,
                      cgstAmount: cgstAmount,
                      igst: igst,
                      igstAmount: igstAmount,
                      roundOff: roundOff,
                      grandTotal: grandTotal,
                      branding: branding,
                    ),
                    _buildTermsAndSign(logoImage, branding),
                    _buildAutoGenNote(),
                  ],
                )
              else
                _buildAutoGenNote(),
            ],
          ),
        );
      }

      //  SAVE PDF AND UPLOAD
      final Uint8List bytes = await pdf.save();
      final safeClientName =
          clientName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final fileName = 'Voucher_${safeClientName}_$billNo.pdf';

      File? savedFile;
      String savedPath = '';

      //  MOBILE / DESKTOP FILE SAVE
      if (Platform.isAndroid || Platform.isIOS) {
        //  MOBILE: Save to Downloads
        Directory? dir;
        if (Platform.isAndroid) {
          dir = await getDownloadsDirectory();
          dir ??= await getExternalStorageDirectory();
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        savedFile =
            File('${(dir ?? await getTemporaryDirectory()).path}/$fileName');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        //  DESKTOP: Save to custom folder
        final billsFolder =
            Directory(r'D:\OneDrive\Desktop\AksharDepo\Bills\' + clientName);
        await billsFolder.create(recursive: true);
        savedFile =
            File('${billsFolder.path}/Voucher_${clientName}_$billNo.pdf');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      }

      //  UPLOAD PDF TO FIREBASE STORAGE
      String? pdfUrl;

      try {
        if (savedFile != null) {
          if (savedFile.existsSync()) {
            FirebaseStorage.instance
                .ref()
                .child('accounts/$accountId/bills/$fileName')
                .delete()
                .catchError((e) {
              debugPrint('No existing file to delete or error deleting: $e');
            });
          }
          final ref = FirebaseStorage.instance
              .ref()
              .child('accounts/$accountId/bills/$fileName');
          await ref.putFile(savedFile);
          pdfUrl = await ref.getDownloadURL();
          debugPrint(" PDF uploaded to Firebase Storage");
        }
      } catch (e) {
        debugPrint("⚠️ Firebase Storage error (non-critical): $e");
        // Don't rethrow - continue even if upload fails
      }

      //  SAVE TO FIRESTORE
      try {
        final Map<String, dynamic> billDataToSave = {
          'billNo': billNo,
          'lrNo': lrNo,
          'date': date,
          'party': party,
          'clientName': clientName,
          'clientGstin': clientGstin,
          'clientAddress': clientAddress,
          'clientCity': clientCity,
          'clientPin': clientPin,
          'clientState': clientState,
          'billFormat': billFormat,
          'clientCPS': clientCPS,
          'voucherType': voucherType,
          'parentFolder': parentFolder,
          'products': products,
          'discount': discount,
          'discountAmount': discountAmount,
          'taxableAmount': taxableAmount,
          'total': total,
          'sgst': sgst,
          'cgst': cgst,
          'igst': igst,
          'sgstAmount': sgstAmount,
          'cgstAmount': cgstAmount,
          'igstAmount': igstAmount,
          'roundOff': roundOff,
          'grandTotal': grandTotal,
          'receiptStatus': receiptStatus,
          'updatedAt': DateTime.now(),
          if (pdfUrl != null) 'url': pdfUrl, //  Only add if upload succeeded
        };

        if (existingBillId != null) {
          //  EDIT MODE: Update existing
          await billsCollection.doc(existingBillId).update(billDataToSave);
          debugPrint("Voucher updated in Firestore");
          await AppNotificationService.instance.record(
              kind: AppNotificationKind.updated,
              title:
                  'Bill ${billDataToSave['billNo'] ?? existingBillId} updated',
              body:
                  'Bill ${billDataToSave['billNo'] ?? existingBillId} was updated successfully.',
              source: 'Sales Voucher',
              payload: {
                'module': 'voucher',
                'entityType': 'Sales voucher',
                'entityName':
                    billDataToSave['billNo']?.toString() ?? existingBillId,
                'identifier':
                    billDataToSave['billNo']?.toString() ?? existingBillId,
                'partyName': billDataToSave['clientName']?.toString() ??
                    billDataToSave['party']?.toString(),
                'primaryDetail':
                    '₹${billDataToSave['grandTotal']?.toString() ?? ''}',
                'secondaryDetail': billDataToSave['date']?.toString() ?? '',
                'collection': 'bills',
                'voucherType': 'Sales',
                'voucherId': existingBillId,
                'notification': {
                  'compactTitle':
                      'Bill ${billDataToSave['billNo'] ?? existingBillId} updated',
                  'compactBody':
                      'Sales voucher • ₹${billDataToSave['grandTotal']?.toString() ?? ''}',
                  'details': {
                    'billNo':
                        billDataToSave['billNo']?.toString() ?? existingBillId,
                    'partyName': billDataToSave['clientName']?.toString() ??
                        billDataToSave['party']?.toString(),
                    'date': billDataToSave['date']?.toString() ?? '',
                    'items': products.length.toString(),
                    'taxableAmount':
                        billDataToSave['taxableAmount']?.toString() ?? '0',
                    'discountAmount':
                        billDataToSave['discountAmount']?.toString() ?? '0',
                    'sgstAmount':
                        billDataToSave['sgstAmount']?.toString() ?? '0',
                    'cgstAmount':
                        billDataToSave['cgstAmount']?.toString() ?? '0',
                    'igstAmount':
                        billDataToSave['igstAmount']?.toString() ?? '0',
                    'roundOff': billDataToSave['roundOff']?.toString() ?? '0',
                    'grandTotal':
                        billDataToSave['grandTotal']?.toString() ?? '0',
                  },
                  'products': products,
                },
              },
            );
          
        } else {
          //  CREATE MODE: Add new
          billDataToSave['createdAt'] = DateTime.now();
          final docRef = await billsCollection.add(billDataToSave);
          debugPrint("Voucher created in Firestore");
          if (!kDebugMode) {
            await AppNotificationService.instance.record(
              kind: AppNotificationKind.created,
              title: 'Bill ${billDataToSave['billNo'] ?? ''} created',
              body:
                  'Bill ${billDataToSave['billNo'] ?? ''} was created successfully.',
              source: 'Sales Voucher',
              payload: {
                'module': 'voucher',
                'entityType': 'Sales voucher',
                'entityName': billDataToSave['billNo']?.toString(),
                'identifier': billDataToSave['billNo']?.toString(),
                'partyName': billDataToSave['clientName']?.toString() ??
                    billDataToSave['party']?.toString(),
                'primaryDetail':
                    '₹${billDataToSave['grandTotal']?.toString() ?? ''}',
                'secondaryDetail': billDataToSave['date']?.toString() ?? '',
                'collection': 'bills',
                'voucherType': 'Sales',
                'voucherId': docRef.id,
                'notification': {
                  'compactTitle':
                      'Bill ${billDataToSave['billNo'] ?? ''} created',
                  'compactBody':
                      'Sales voucher • ₹${billDataToSave['grandTotal']?.toString() ?? ''}',
                  'details': {
                    'billNo': billDataToSave['billNo']?.toString() ?? '',
                    'partyName': billDataToSave['clientName']?.toString() ??
                        billDataToSave['party']?.toString(),
                    'date': billDataToSave['date']?.toString() ?? '',
                    'items': products.length.toString(),
                    'taxableAmount':
                        billDataToSave['taxableAmount']?.toString() ?? '0',
                    'discountAmount':
                        billDataToSave['discountAmount']?.toString() ?? '0',
                    'sgstAmount':
                        billDataToSave['sgstAmount']?.toString() ?? '0',
                    'cgstAmount':
                        billDataToSave['cgstAmount']?.toString() ?? '0',
                    'igstAmount':
                        billDataToSave['igstAmount']?.toString() ?? '0',
                    'roundOff': billDataToSave['roundOff']?.toString() ?? '0',
                    'grandTotal':
                        billDataToSave['grandTotal']?.toString() ?? '0',
                  },
                  'products': products,
                },
              },
            );
          }
        }
      } catch (e) {
        debugPrint(" Firestore error: $e");
        if (context.mounted) {
          CustomSnackBar.show(
            context,
            message: 'Error saving bill: $e',
            type: SnackBarType.error,
          );
        }
        rethrow;
      }
    } catch (e, stackTrace) {
      debugPrint(" PDF Generation Error: $e");
      debugPrint("Stack trace: $stackTrace");

      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  //  Helper: Paginate products into chunks
  static List<List<Map<String, String>>> _paginateProducts(
      List<Map<String, String>> products, int itemsPerPage) {
    final pages = <List<Map<String, String>>>[];
    for (int i = 0; i < products.length; i += itemsPerPage) {
      final end = (i + itemsPerPage < products.length)
          ? i + itemsPerPage
          : products.length;
      pages.add(products.sublist(i, end));
    }
    return pages;
  }

  // ---------- HEADER (TOP STRIP) ----------
  static pw.Widget _buildHeader(
      pw.MemoryImage? logoImage, Map<String, dynamic> branding) {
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
                'GSTIN: ${branding['gstin']}',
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
          ],
          pw.SizedBox(height: 10),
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
                branding['address'].toString(),
                style:
                    pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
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
      String billNo,
      String lrNo,
      String party,
      String date) {
    return pw.Container(
      height: 78,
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
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  // 1. M/s. Name (Line 1)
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

                  // 2. Street Address (Line 2) - ONLY ONCE!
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

                  // 3. City (Line 3)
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

                  // 4. GSTIN (Line 4)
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
          // Right: Bill no / Date / LR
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
                        'Bill No. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(billNo, style: const pw.TextStyle(fontSize: 9)),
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
                      pw.Text('Date :', style: const pw.TextStyle(fontSize: 9)),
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
                        'L.R. No. :',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        lrNo,
                        style: pw.TextStyle(
                            fontSize: FontWidget.getLRSize(lrNo, 10, 8)),
                      ),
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
                        'Party : ',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(party, style: const pw.TextStyle(fontSize: 9)),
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
    required int billFormat,
    required double totalQtyAllPages,
    int startingIndex = 0,
    double minHeight = 380,
  }) {
    // 1️⃣ Decide how many rows this page can show

    final int pageSize = 38;

// how many items are in current page
    final remainder = products.length % pageSize;

// how many empty rows needed to fill the page
    final int emptyCount = remainder <= 26 ? 0 : pageSize - remainder;
    final lastRealIndex = products.isEmpty? -1 : products.length - 1; // last index of real products
    final String totalQtyDisplay = totalQtyAllPages % 1 == 0
        ? totalQtyAllPages.toInt().toString() // shows "120"  (no .0)
        : totalQtyAllPages.toStringAsFixed(2); // shows "12.50"

    String _formatQty(String? qty) {
      final double val = double.tryParse(qty ?? '') ?? 0.0;
      return val.toInt().toString(); // 12.0 → "12", 5.5 → "5" (truncates)
    }

    // FIX: When emptyCount == 0, the totalQty widget is injected after the last product row
    // but NO other column has a matching extra row — causing the Qty column to overflow.
    // Force at least 1 empty row so every column stays in sync with the totalQty slot.
    final int safeEmptyCount = (emptyCount == 0 && products.isNotEmpty) ? 1 : emptyCount;

    final displayProducts = [
      ...products,
      ...List.generate(
        safeEmptyCount,
        (_) => <String, String>{},
      ),
    ];

    return pw.SizedBox(
      height: math.max(
          minHeight, displayProducts.length * 15 + 30), // header + rows
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 40,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.black),
            ),
            child: pw.Column(
              children: [
                _headerCell('No.'),
                ...displayProducts.asMap().entries.map((entry) {
                  final product = entry.value;
                  int index = startingIndex + entry.key + 1;
                  final bool isBlank = product.isEmpty;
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
          ), // Products column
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
                    final bool isBlank = product.isEmpty;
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
          // HSN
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
          // Qty
          pw.Container(
          width: 40,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 1, color: PdfColors.black),
          ),
          child: pw.Column(
            children: [
              _headerCell('Qty.'),
              ...displayProducts.asMap().entries.expand((entry) {
                final product = entry.value;
                final bool isBlank = product.isEmpty;

                final row = <pw.Widget>[
                  pw.Container(
                    height: 15,
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      product['qty'] ?? '',
                      style: pw.TextStyle(
                        fontSize: FontWidget.getQtySize(product['qty'] ?? '', 9, 8),
                      ),
                    ),
                  ),
                   ];

                if (entry.key == lastRealIndex) {
                  row.add(
                    pw.Container(
                      margin: const pw.EdgeInsets.symmetric(horizontal: 4,vertical: 4),
                      height: 15,
                      alignment: pw.Alignment.center,
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(
                          top: pw.BorderSide(width: 1, color: PdfColors.black),
                        ),
                      ),
                      child: pw.Text(
                        totalQtyDisplay,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }

                if (isBlank) {
                  return <pw.Widget>[
                    pw.Container(height: 15),
                  ];
                     }

                return row;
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
          if (billFormat == 2)
            pw.Container(
              width: 60,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1, color: PdfColors.black),
              ),
              child: pw.Column(
                children: [
                  _headerDiscCell('Disc.(%)'),
                  ...displayProducts.map((product) {
                    return pw.Container(
                      height: 15,
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        (product['discountInt'] ?? '').toString(),
                        style: pw.TextStyle(
                            fontSize: FontWidget.getRateSize(
                                (product['discountInt'] ?? '').toString(),
                                9,
                                8)),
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

  // ---------- BOTTOM BLOCK (BANK + TAX TABLE) ----------
  static pw.Widget _buildBottomBlock({
    required String discount,
    required String discountAmount,
    required int billFormat,
    required String total,
    required String taxableAmount,
    required String sgst,
    required String sgstAmount,
    required String cgstAmount,
    required String igstAmount,
    required String cgst,
    required String igst,
    required String roundOff,
    required String grandTotal,
    required Map<String, dynamic> branding,
  }) {
    return pw.Container(
      height: billFormat == 2 ? 130 : 148,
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
              margin: const pw.EdgeInsets.only(top: 4, right: 4, bottom: 4),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1, color: PdfColors.black),
              ),
              padding: const pw.EdgeInsets.all(6),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    branding['bank'].toString(),
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'A/C No. : ${branding['bankAc']}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'IFSC Code : ${branding['ifsc']}',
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
                            style:
                                const pw.TextStyle(fontSize: 9, lineSpacing: 2),
                          ),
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
                  if (billFormat != 2)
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
  static pw.Widget _buildTermsAndSign(
      pw.MemoryImage? logoImage, Map<String, dynamic> branding) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
              // Right: Logo signature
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
                      pw.Image(logoImage, width: 100, height: 33)
                    else
                      pw.Text(
                        branding['name'].toString(),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          // Bottom: Computer generated message
        ],
      ),
    );
  }

  // ---------- TERMS & SIGNATURE ----------
  static pw.Widget _buildAutoGenNote() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(left: 6, right: 6, bottom: 8, top: 4),

      child: pw.Center(
        child: pw.Text(
          'This is a computer generated invoice and does not require a physical signature.',
          style: pw.TextStyle(
            fontSize: 10,
            fontStyle: pw.FontStyle.italic,
            color: PdfColors.grey700,
          ),
        ),
      ),
      // Bottom: Computer generated message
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

  static pw.Widget _headerDiscCell(String text) {
    return pw.Container(
      height: 18,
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
        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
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
    String percentController, // _discountController
    String value,
    // _discountedAmountController
  ) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text('$percentController%',
                  style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(3),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style:
                pw.TextStyle(fontSize: FontWidget.getFooterSize(value, 10, 7)),
          ),
        ),
      ],
    );
  }
}
