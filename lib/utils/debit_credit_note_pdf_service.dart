import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';

enum NoteType { debitNote, creditNote }

class DebitCreditNotePdfService {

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

  // ---------- NUMBER TO WORDS CONVERSION ----------
  static String _numberToWords(int number) {
    if (number == 0) return 'Zero';

    const units = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'
    ];
    const teens = [
      'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen'
    ];
    const tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'
    ];

    String result = '';

    if (number >= 10000000) {
      result += '${_numberToWords(number ~/ 10000000)} Crore ';
      number %= 10000000;
    }
    if (number >= 100000) {
      result += '${_numberToWords(number ~/ 100000)} Lakh ';
      number %= 100000;
    }
    if (number >= 1000) {
      result += '${_numberToWords(number ~/ 1000)} Thousand ';
      number %= 1000;
    }
    if (number >= 100) {
      result += '${_numberToWords(number ~/ 100)} Hundred ';
      number %= 100;
    }
    if (number > 0) {
      if (number < 10) {
        result += units[number];
      } else if (number < 20) {
        result += teens[number - 10];
      } else {
        result += tens[number ~/ 10];
        if (number % 10 > 0) {
          result += ' ${units[number % 10]}';
        }
      }
    }
    return result.trim();
  }

  static String convertToWords(num number) {
    final int integerPart = number.toInt();
    final int fractionalPart = ((number - integerPart) * 100).round();

    String words = _numberToWords(integerPart);
    if (words.isEmpty) {
      words = 'Zero';
    }

    if (fractionalPart > 0) {
      words += ' and ${_numberToWords(fractionalPart)} Paise';
    }
    words += ' Only';
    return words;
  }

  // ---------- GENERATOR ----------
  static Future<void> generateAndSaveNote({
    required NoteType noteType,
    String? crNoteNo,
    String? dbNoteNo,
    required String party,
    required String date,
    required String billRef,
    List<String>? billRefs,
    required String reason,
    required String clientName,
    required String parentFolder,
    required String clientGstin,
    required String clientAddress,
    required String clientCPS,
    required String partyName,
    required String partyGstin,
    required String partyAddress,
    required String partyCPS,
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
    required Map<String, dynamic> accountBranding,
    required String accountId,
    String? existingNoteId,
  }) async {
    try {

         final accountId = Provider.of<AccountProvider>(context, listen: false).activeAccountId;
      final DebitCrCollection = FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .collection('debit_notes');

      //  CHECK FOR DUPLICATE BILL NUMBER (only in create mode)
     
     
   final branding = _resolvedBranding(accountBranding);
      final logoBytes = await _loadBrandingLogoBytes(branding);
      final logoImage = logoBytes == null ? null : pw.MemoryImage(logoBytes);

      final pdf = pw.Document();
      const itemsPerPage = 15;
      final paginatedProducts = _paginateProducts(products, itemsPerPage);
      final int totalPages = paginatedProducts.length;
      final noteTypeStr = noteType == NoteType.debitNote ? 'Debit Note' : 'Credit Note';

      for (int pageNum = 0; pageNum < totalPages; pageNum++) {
        final isLastPage = pageNum == totalPages - 1;
        final List<Map<String, String>> pageProducts = paginatedProducts[pageNum];

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(12),
            build: (context) {
              return pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(width: 1, color: PdfColors.black),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    // 1. TOP TITLE
                    pw.Center(
                      child: pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 4),
                        child: pw.Text(
                          noteTypeStr.toUpperCase(),
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ),
                    
                    // 2. HEADER GRID
                    pw.Table(
                      border: const pw.TableBorder(
                        top: pw.BorderSide(width: 1),
                        bottom: pw.BorderSide(width: 1),
                        verticalInside: pw.BorderSide(width: 1),
                        horizontalInside: pw.BorderSide(width: 1),
                      ),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(1),
                        1: const pw.FlexColumnWidth(1),
                      },
                      children: [
                        pw.TableRow(
                          children: [
                            // Top Left: Company Info
                            pw.Container(
                              padding: const pw.EdgeInsets.all(6),
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    branding['name'] ?? '',
                                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                                  ),
                                  pw.SizedBox(height: 2),
                                  pw.Text(
                                    branding['address'] ?? 'F-135, Sumel-11, Opp. Namaskar Circle, Shahibaug, Ahmedabad-380004.',
                                    style: const pw.TextStyle(fontSize: 9),
                                  ),
                                  pw.SizedBox(height: 2),
                                  pw.Text(
                                    'Pranav - 9879929270 | Aakash - 9408890989',
                                    style: const pw.TextStyle(fontSize: 9),
                                  ),
                                  pw.SizedBox(height: 4),
                                  pw.Text(
                                    'GSTIN: ${branding['gstin'] ?? '24APMPM3119F1Z2'}',
                                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                                  ),
                                ]
                              )
                            ),
                            // Top Right: Note details table
                            pw.Table(
                              border: const pw.TableBorder(
                                horizontalInside: pw.BorderSide(width: 1),
                                verticalInside: pw.BorderSide(width: 1),
                                bottom: pw.BorderSide(width: 1),
                                top: pw.BorderSide(width: 1),
                              ),
                              children: [
                                pw.TableRow(
                                  children: [
                                    pw.Container(
                                      padding: const pw.EdgeInsets.all(4),
                                      child: pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text('Note No.', style: const pw.TextStyle(fontSize: 8)),
                                          pw.Text(dbNoteNo ?? crNoteNo?? '', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                                        ]
                                      )
                                    ),
                                    pw.Container(
                                      padding: const pw.EdgeInsets.all(4),
                                      child: pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text('Dated', style: const pw.TextStyle(fontSize: 8)),
                                          pw.Text(date, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                                        ]
                                      )
                                    ),
                                  ]
                                ),
                                pw.TableRow(
                               
                                  
                                  children: [
                                    pw.Container(
                                      padding: const pw.EdgeInsets.all(4),
                                      child: pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text('Original Bill Ref.', style: const pw.TextStyle(fontSize: 8)),
                                          pw.Text(billRef.isNotEmpty ? '$billRef ($party)' : clientName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                                        ]
                                      )
                                    ),
                                    pw.Container(
                                      padding: const pw.EdgeInsets.all(4),
                                      child: pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text('Reason', style: const pw.TextStyle(fontSize: 8)),
                                          pw.Text(reason, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                                        ]
                                      )
                                    ),
                                  ]
                                ),
                              ]
                            )
                          ]
                        ),
                        // Middle Row: Buyer details
                        pw.TableRow(
                            decoration:pw.BoxDecoration(
                                      border: const pw.TableBorder(
                                horizontalInside: pw.BorderSide(width: 1),
                                verticalInside: pw.BorderSide(width: 1),
                              ),),
                          children: [
                            // Middle Left: Buyer
                            pw.Container(
                              padding: const pw.EdgeInsets.all(6),
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(noteType == NoteType.debitNote ? 'Supplier (Bill to)' : 'Buyer (Bill to)', style: const pw.TextStyle(fontSize: 8)),
                                  pw.Text(noteType == NoteType.debitNote ? partyName : clientName, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                                  pw.SizedBox(height: 2),
                                  pw.Text(noteType == NoteType.debitNote ? partyAddress : clientAddress, style: const pw.TextStyle(fontSize: 9)),
                                  pw.Text(noteType == NoteType.debitNote ? partyCPS : clientCPS, style: const pw.TextStyle(fontSize: 9)),
                                  pw.SizedBox(height: 4),
                                  pw.Text('GSTIN/UIN: $clientGstin', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                ]
                              )
                            ),
                            // Middle Right: Party Details
                            pw.Container(
                              padding: const pw.EdgeInsets.all(6),
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text('Party Details', style: const pw.TextStyle(fontSize: 8)),
                                  pw.Text(partyName, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                                  pw.SizedBox(height: 2),
                                  pw.Text(partyAddress, style: const pw.TextStyle(fontSize: 9)),
                                  pw.Text(partyCPS, style: const pw.TextStyle(fontSize: 9)),
                                  pw.SizedBox(height: 4),
                                  pw.Text('GSTIN/UIN: $partyGstin', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                ]
                              )
                            )
                          ]
                        )
                      ]
                    ),

                    // 3. ITEMS GRID
                    pw.Expanded(
                      child: _buildTallyItemsTable(
                        pageProducts,
                        pageNum * itemsPerPage,
                        isLastPage,
                        discountAmount: discountAmount,
                        sgstAmount: sgstAmount,
                        cgstAmount: cgstAmount,
                        igstAmount: igstAmount,
                        roundOff: roundOff,
                        grandTotal: grandTotal,
                      ),
                    ),

                    // 4. AMOUNT IN WORDS
                    if (isLastPage)
                      pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            top: pw.BorderSide(width: 1),
                            bottom: pw.BorderSide(width: 1),
                          )
                        ),
                        child: pw.Row(
                          children: [
                            pw.Text('Amount(in words)', style: const pw.TextStyle(fontSize: 9)),
                            pw.SizedBox(width: 10),
                            pw.Text('INR ${convertToWords(double.tryParse(grandTotal) ?? 0)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                          ]
                        )
                      ),

                    // 5. FOOTER
                    if (isLastPage)
                      pw.Table(
                        columnWidths: {
                          0: const pw.FlexColumnWidth(2),
                          1: const pw.FlexColumnWidth(1),
                        },
                        children: [
                          pw.TableRow(
                            children: [
                              pw.Container(
                                padding: const pw.EdgeInsets.all(6),
                                decoration: const pw.BoxDecoration(
                                  border: pw.Border(right: pw.BorderSide(width: 1))
                                ),
                                child: pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text("Company's Bank Details", style: const pw.TextStyle(fontSize: 8)),
                                    pw.Text("Bank Name : KOTAK MAHINDRA BANK", style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                    pw.Text("A/c No.   : 9150233955", style: const pw.TextStyle(fontSize: 9)),
                                    pw.Text("IFSC Code : KKBK0000827", style: const pw.TextStyle(fontSize: 9)),
                                    pw.SizedBox(height: 8),
                                    pw.Text("Declaration", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                                    pw.Text("We declare that this invoice shows the actual price of the goods described and that all particulars are true and correct.", style: const pw.TextStyle(fontSize: 8)),
                                  ]
                                )
                              ),
                              pw.Container(
                                padding: const pw.EdgeInsets.all(6),
                                child: pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                  children: [
                                    pw.Text("for AKSHAR DEPO", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                                    pw.SizedBox(height: 30),
                                    pw.Image(logoImage!, height: 25), // Signature / Logo
                                    pw.Text("Authorised Signatory", style: const pw.TextStyle(fontSize: 9)),
                                  ]
                                )
                              )
                            ]
                          )
                        ]
                      ),
                   pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            top: pw.BorderSide(width: 1),
                            bottom: pw.BorderSide(width: 1),
                          )
                        ),
                        child: pw.Row(
                          children: [
                            pw.Text('This is a computer generated credit note and does not require a physical signature.', style: const pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center),
                          ]
                        )
                      ),
                  ],
                ),
              );
            },
          ),
        );
      }

      final Uint8List bytes = await pdf.save();

      File? savedFile;
      String savedPath = '';
      final noteNo = crNoteNo ?? dbNoteNo ?? '';

      if (Platform.isAndroid || Platform.isIOS) {
        Directory? dir;
        if (Platform.isAndroid) {
          dir = await getDownloadsDirectory();
          dir ??= await getExternalStorageDirectory();
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        final safeClientName = clientName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
        final noteTypeStr = noteType == NoteType.debitNote ? 'DN' : 'CN';
        final fileName = '${noteTypeStr}_${safeClientName}_$noteNo.pdf';
        savedFile = File('${(dir ?? await getTemporaryDirectory()).path}/$fileName');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final billsFolder = Directory(r'D:\OneDrive\Desktop\AksharDepo\Bills\' + clientName);
        await billsFolder.create(recursive: true);
        final noteTypeStr = noteType == NoteType.debitNote ? 'DN' : 'CN';
        savedFile = File('${billsFolder.path}/${noteTypeStr}_${clientName}_$noteNo.pdf');
        await savedFile.writeAsBytes(bytes);
        savedPath = savedFile.path;
      }

      String? pdfUrl;
      try {
        if (savedFile != null) {
          final collectionName = noteType == NoteType.debitNote ? 'debit_notes' : 'credit_notes';
          if (savedFile.existsSync()) {
            FirebaseStorage.instance.ref().child('accounts/$accountId/$collectionName/$noteNo.pdf').delete().catchError((e) {
              debugPrint('No existing file to delete or error deleting: $e');
            });
          }
          final storageRef = FirebaseStorage.instance.ref().child('accounts/$accountId/$collectionName/$noteNo.pdf');
          await storageRef.putFile(savedFile);
          pdfUrl = await storageRef.getDownloadURL();
        }
      } catch (e) {
        debugPrint("Firebase Storage error (non-critical): $e");
      }

      final collectionName = noteType == NoteType.debitNote ? 'debit_notes' : 'credit_notes';
      final noteData = {
        'dbNoteNo': dbNoteNo,
        'crNoteNo': crNoteNo,
        'date': date,
        'billRef': billRef,
        'billRefs': billRefs ??
            billRef
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(),
        'reason': reason,
        'clientName': clientName,
        'clientGstin': clientGstin,
        'clientAddress': clientAddress,
        'clientCPS': clientCPS,
        'parentFolder': parentFolder,
        'party': party,
        'partyName': partyName,
        'partyGstin': partyGstin,
        'partyAddress': partyAddress,
        'partyCPS': partyCPS,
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
        'voucherType': noteType == NoteType.debitNote ? 'Debit Note' : 'Credit Note',
        if (pdfUrl != null) 'pdfUrl': pdfUrl,
        if (pdfUrl != null) 'url': pdfUrl,
      };

      final notesCollection = FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .collection(collectionName);

      String docId;
      if (existingNoteId != null) {
        await notesCollection.doc(existingNoteId).update(noteData);
        docId = existingNoteId;
      } else {
        noteData['createdAt'] = FieldValue.serverTimestamp();
        final docRef = await notesCollection.add(noteData);
        docId = docRef.id;
      }

      final activeAccountName = branding['name'] ?? 'Akshar Depo';
      final appNotificationKind = existingNoteId != null ? AppNotificationKind.updated : AppNotificationKind.created;

      if(!kDebugMode){ await AppNotificationService.instance.record(
        kind: appNotificationKind,
        title: '$noteTypeStr $noteNo ${existingNoteId != null ? 'updated' : 'created'}',
        body: '$noteTypeStr $noteNo was ${existingNoteId != null ? 'updated' : 'created'} successfully.',
        source: noteTypeStr,
        payload: {
          'module': 'voucher',
          'entityType': noteTypeStr,
          'entityName': noteNo,
          'identifier': noteNo,
          'partyName': clientName,
          'primaryDetail': '₹$grandTotal',
          'secondaryDetail': date,
          'collection': collectionName,
          'voucherType': noteTypeStr,
          'voucherId': docId,
        },
        accountName: activeAccountName,
      );}

      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: '${noteType == NoteType.debitNote ? 'Debit' : 'Credit'} note ${existingNoteId != null ? 'updated' : 'created'} successfully!',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      debugPrint('Error generating note: $e');
      if (context.mounted) {
        CustomSnackBar.show(context, message: 'Error: $e', type: SnackBarType.error);
      }
      rethrow;
    }
  }

  static pw.Widget _buildTallyItemsTable(
    List<Map<String, String>> pageProducts,
    int startingIndex,
    bool isLastPage, {
    required String discountAmount,
    required String sgstAmount,
    required String cgstAmount,
    required String igstAmount,
    required String roundOff,
    required String grandTotal,
  }) {
    final totalQty = pageProducts.fold(0.0, (sum, p) => sum + (double.tryParse(p['qty'] ?? '') ?? 0.0));
    final totalQtyDisplay = totalQty % 1 == 0 ? totalQty.toInt().toString() : totalQty.toStringAsFixed(2);

    // Helper for table columns
    pw.Widget _col(pw.Widget child, {double? width, int flex = 1, bool isLast = false}) {
      return width != null 
        ? pw.Container(
            width: width, 
            decoration: isLast ? null : const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(width: 1))),
            child: child,
          )
        : pw.Expanded(
            flex: flex,
            child: pw.Container(
              decoration: isLast ? null : const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(width: 1))),
              child: child,
            ),
          );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // Header
        pw.Container(
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 1))),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('No.', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), width: 30),
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('Description of Goods', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), flex: 4),
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('HSN/SAC', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), width: 60),
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('Quantity', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), width: 50),
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('Rate', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), width: 60),
              _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: pw.Text('Amount', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), width: 70, isLast: true),
            ]
          )
        ),
        // Data (Expanded)
        pw.Expanded(
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _col(_buildDataColumn(pageProducts.asMap().entries.map((e) => pw.Text('${startingIndex + e.key + 1}', style: const pw.TextStyle(fontSize: 9))).toList(), alignment: pw.Alignment.topCenter), width: 30),
              _col(_buildDataColumn([
                ...pageProducts.map((p) => pw.Text(p['description'] ?? '', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
                if (isLastPage) ..._buildTaxLabels(discountAmount, sgstAmount, cgstAmount, igstAmount, roundOff),
              ], alignment: pw.Alignment.topLeft), flex: 4),
              _col(_buildDataColumn(pageProducts.map((p) => pw.Text(p['hsn'] ?? '', style: const pw.TextStyle(fontSize: 9))).toList(), alignment: pw.Alignment.topCenter), width: 60),
              _col(_buildDataColumn(pageProducts.map((p) => pw.Text(_formatQty(p['qty']), style: const pw.TextStyle(fontSize: 9))).toList(), alignment: pw.Alignment.topRight), width: 50),
              _col(_buildDataColumn(pageProducts.map((p) => pw.Text(p['rate'] ?? '', style: const pw.TextStyle(fontSize: 9))).toList(), alignment: pw.Alignment.topRight), width: 60),
              _col(_buildDataColumn([
                ...pageProducts.map((p) => pw.Text(p['amount'] ?? '', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
                if (isLastPage) ..._buildTaxValues(discountAmount, sgstAmount, cgstAmount, igstAmount, roundOff),
              ], alignment: pw.Alignment.topRight), width: 70, isLast: true),
            ]
          )
        ),
        // Totals
        if (isLastPage)
          pw.Container(
            decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: 1))),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _col(pw.Text(''), width: 30),
                _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.centerRight, child: pw.Text('Total', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))), flex: 4),
                _col(pw.Text(''), width: 60),
                _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.centerRight, child: pw.Text(totalQtyDisplay, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))), width: 50),
                _col(pw.Text(''), width: 60),
                _col(pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.centerRight, child: pw.Text('$grandTotal', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))), width: 70, isLast: true),
              ]
            )
          )
      ]
    );
  }

  static pw.Widget _buildDataColumn(List<pw.Widget> children, {required pw.Alignment alignment}) {
    // This wrapper ensures the column children don't overflow the fixed height items.
    return pw.Container(
      padding: const pw.EdgeInsets.all(4),
      alignment: alignment,
      child: pw.Column(
        crossAxisAlignment: alignment == pw.Alignment.topCenter ? pw.CrossAxisAlignment.center :
                           alignment == pw.Alignment.topRight ? pw.CrossAxisAlignment.end :
                           pw.CrossAxisAlignment.start,
        children: children.map((w) => pw.Container(
          height: 16,
          alignment: alignment,
          child: w,
        )).toList(),
      )
    );
  }

  static List<pw.Widget> _buildTaxLabels(String discount, String sgst, String cgst, String igst, String roundOff) {
    List<pw.Widget> labels = [];
    labels.add(pw.SizedBox(height: 10)); // Gap
    if (discount != '0.00' && discount != '0') labels.add(pw.Text('Less: Discount', style: const pw.TextStyle(fontSize: 9)));
    if (sgst != '0.00' && sgst != '0') labels.add(pw.Text('Output SGST (2.5%)', style: const pw.TextStyle(fontSize: 9)));
    if (cgst != '0.00' && cgst != '0') labels.add(pw.Text('Output CGST (2.5%)', style: const pw.TextStyle(fontSize: 9)));
    if (igst != '0.00' && igst != '0') labels.add(pw.Text('Output IGST', style: const pw.TextStyle(fontSize: 9)));
    if (roundOff != '0.00' && roundOff != '0') labels.add(pw.Text('Round Off', style: const pw.TextStyle(fontSize: 9)));
    return labels;
  }

  static List<pw.Widget> _buildTaxValues(String discount, String sgst, String cgst, String igst, String roundOff) {
    List<pw.Widget> values = [];
    values.add(pw.SizedBox(height: 10)); // Gap
    if (discount != '0.00' && discount != '0') values.add(pw.Text('(-) $discount', style: const pw.TextStyle(fontSize: 9)));
    if (sgst != '0.00' && sgst != '0') values.add(pw.Text(sgst, style: const pw.TextStyle(fontSize: 9)));
    if (cgst != '0.00' && cgst != '0') values.add(pw.Text(cgst, style: const pw.TextStyle(fontSize: 9)));
    if (igst != '0.00' && igst != '0') values.add(pw.Text(igst, style: const pw.TextStyle(fontSize: 9)));
    if (roundOff != '0.00' && roundOff != '0') values.add(pw.Text(roundOff, style: const pw.TextStyle(fontSize: 9)));
    return values;
  }

  static String _formatQty(String? qty) {
    final double val = double.tryParse(qty ?? '') ?? 0.0;
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(2);
  }

  static List<List<Map<String, String>>> _paginateProducts(List<Map<String, String>> products, int itemsPerPage) {
    final pages = <List<Map<String, String>>>[];
    for (int i = 0; i < products.length; i += itemsPerPage) {
      final end = (i + itemsPerPage < products.length) ? i + itemsPerPage : products.length;
      pages.add(products.sublist(i, end));
    }
    if (pages.isEmpty) {
      pages.add([]);
    }
    return pages;
  }
}
