import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';

class GstrReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _accountCollection(
      String accountId, String collectionName) {
    return _firestore
        .collection('accounts')
        .doc(accountId)
        .collection(collectionName);
  }

  double _parseAmt(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '';
    try {
      final parts = dateStr.toString().split('/');
      if (parts.length == 3) {
        return '${parts[0]}-${parts[1]}-${parts[2]}';
      }
    } catch (_) {}
    return dateStr.toString();
  }

  /// Extract state name from combined CPS (City, Pin, State) string.
  /// The CPS format is typically "City, Pin, State" or just "State".
  String _extractStateFromCPS(String? cps) {
    if (cps == null || cps.isEmpty) return '';
    final parts = cps.split(',');
    if (parts.length >= 3) {
      return parts.last.trim(); // Last part is the state
    } else if (parts.length == 1) {
      return cps.trim();
    }
    return parts.last.trim();
  }

  /// Get Place of Supply. Tries clientState/partyState first, 
  /// then falls back to extracting from CPS, then GSTIN state code.
  String _getPos(Map<String, dynamic> data,
      {String stateKey = 'clientState', String cpsKey = 'clientCPS', String gstinKey = 'clientGstin'}) {
    final directState = data[stateKey]?.toString().trim() ?? '';
    if (directState.isNotEmpty) return directState;

    final fromCPS = _extractStateFromCPS(data[cpsKey]?.toString());
    if (fromCPS.isNotEmpty) return fromCPS;

    final gstin = data[gstinKey]?.toString().trim() ?? '';
    if (gstin.length >= 2) return gstin.substring(0, 2);

    return '';
  }

  double _getGstRate(Map<String, dynamic> data) {
    final sgst = _parseAmt(data['sgst']);
    final cgst = _parseAmt(data['cgst']);
    final igst = _parseAmt(data['igst']);
    return sgst + cgst + igst;
  }

  /// Get note number from credit/debit note data.
  /// Credit notes use 'crNoteNo', debit notes use 'dbNoteNo'.
  String _getNoteNo(Map<String, dynamic> data) {
    return data['crNoteNo']?.toString() ??
        data['dbNoteNo']?.toString() ??
        data['noteNo']?.toString() ??
        '';
  }

  // ─── GSTR-1 ────────────────────────────────────────────────────────
  Future<String> generateGstr1(String accountId, int month, int year) async {
    final excel = Excel.createExcel();

    final b2bSheet = excel['b2b'];
    b2bSheet.appendRow([
      TextCellValue('GSTIN/UIN of Recipient'),
      TextCellValue('Receiver Name'),
      TextCellValue('Invoice Number'),
      TextCellValue('Invoice date'),
      TextCellValue('Invoice Value'),
      TextCellValue('Place Of Supply'),
      TextCellValue('Reverse Charge'),
      TextCellValue('Applicable % of Tax Rate'),
      TextCellValue('Invoice Type'),
      TextCellValue('E-Commerce GSTIN'),
      TextCellValue('Rate'),
      TextCellValue('Taxable Value'),
      TextCellValue('Cess Amount'),
    ]);

    final b2csSheet = excel['b2cs'];
    b2csSheet.appendRow([
      TextCellValue('Type'),
      TextCellValue('Place Of Supply'),
      TextCellValue('Applicable % of Tax Rate'),
      TextCellValue('Rate'),
      TextCellValue('Taxable Value'),
      TextCellValue('Cess Amount'),
      TextCellValue('E-Commerce GSTIN'),
    ]);

    final cdnrSheet = excel['cdnr'];
    cdnrSheet.appendRow([
      TextCellValue('GSTIN/UIN of Recipient'),
      TextCellValue('Receiver Name'),
      TextCellValue('Note/Refund Voucher Number'),
      TextCellValue('Note/Refund Voucher date'),
      TextCellValue('Document Type'),
      TextCellValue('Place Of Supply'),
      TextCellValue('Note/Refund Voucher Value'),
      TextCellValue('Applicable % of Tax Rate'),
      TextCellValue('Rate'),
      TextCellValue('Taxable Value'),
      TextCellValue('Cess Amount'),
    ]);

    // Fetch Bills (Sales)
    final billsSnap = await _accountCollection(accountId, 'bills').get();
    for (var doc in billsSnap.docs) {
      final data = doc.data();
      final dateStr = data['date']?.toString() ?? '';
      if (!_isDateInPeriod(dateStr, month, year)) continue;

      final gstin = data['clientGstin']?.toString().trim() ?? '';
      final rate = _getGstRate(data);
      final taxable = _parseAmt(data['taxableAmount']);
      final invValue = _parseAmt(data['grandTotal']);
      final pos = _getPos(data);

      if (gstin.isNotEmpty && gstin.length >= 15) {
        b2bSheet.appendRow([
          TextCellValue(gstin),
          TextCellValue(data['clientName']?.toString() ?? ''),
          TextCellValue(data['billNo']?.toString() ?? ''),
          TextCellValue(_formatDate(dateStr)),
          DoubleCellValue(invValue),
          TextCellValue(pos),
          TextCellValue('N'),
          TextCellValue(''),
          TextCellValue('Regular'),
          TextCellValue(''),
          DoubleCellValue(rate),
          DoubleCellValue(taxable),
          DoubleCellValue(0),
        ]);
      } else {
        b2csSheet.appendRow([
          TextCellValue('OE'),
          TextCellValue(pos),
          TextCellValue(''),
          DoubleCellValue(rate),
          DoubleCellValue(taxable),
          DoubleCellValue(0),
          TextCellValue(''),
        ]);
      }
    }

    // Fetch Credit Notes (Outward)
    final creditNotesSnap =
        await _accountCollection(accountId, 'credit_notes').get();
    for (var doc in creditNotesSnap.docs) {
      final data = doc.data();
      final dateStr = data['date']?.toString() ?? '';
      if (!_isDateInPeriod(dateStr, month, year)) continue;

      final partyGstin = data['partyGstin']?.toString().trim() ??
          data['clientGstin']?.toString().trim() ??
          '';
      if (partyGstin.isNotEmpty && partyGstin.length >= 15) {
        final rate = _getGstRate(data);
        final taxable = _parseAmt(data['taxableAmount']);
        final val = _parseAmt(data['grandTotal']);
        final pos = _getPos(data,
            stateKey: 'partyState',
            cpsKey: 'partyCPS',
            gstinKey: 'partyGstin');

        cdnrSheet.appendRow([
          TextCellValue(partyGstin),
          TextCellValue(data['partyName']?.toString() ??
              data['clientName']?.toString() ??
              ''),
          TextCellValue(_getNoteNo(data)),
          TextCellValue(_formatDate(dateStr)),
          TextCellValue('C'),
          TextCellValue(pos),
          DoubleCellValue(val),
          TextCellValue(''),
          DoubleCellValue(rate),
          DoubleCellValue(taxable),
          DoubleCellValue(0),
        ]);
      }
    }

    final fileName = 'GSTR-1_${month}_$year.xlsx';
    _cleanupAndFormat(excel);
    return await _saveUploadAndRecord(
      excel: excel,
      fileName: fileName,
      accountId: accountId,
      reportType: 'GSTR-1',
      month: month,
      year: year,
    );
  }

  // ─── GSTR-2B ───────────────────────────────────────────────────────
  Future<String> generateGstr2B(String accountId, int month, int year) async {
    final excel = Excel.createExcel();

    final b2bSheet = excel['b2b'];
    b2bSheet.appendRow([
      TextCellValue('GSTIN of Supplier'),
      TextCellValue('Trade/Legal Name'),
      TextCellValue('Invoice Number'),
      TextCellValue('Invoice date'),
      TextCellValue('Invoice Value'),
      TextCellValue('Place Of Supply'),
      TextCellValue('Reverse Charge'),
      TextCellValue('Invoice Type'),
      TextCellValue('Rate'),
      TextCellValue('Taxable Value'),
      TextCellValue('Integrated Tax Paid'),
      TextCellValue('Central Tax Paid'),
      TextCellValue('State/UT Tax Paid'),
      TextCellValue('Cess Paid'),
      TextCellValue('Eligibility For ITC'),
      TextCellValue('Availed ITC Integrated Tax'),
      TextCellValue('Availed ITC Central Tax'),
      TextCellValue('Availed ITC State/UT Tax'),
      TextCellValue('Availed ITC Cess'),
    ]);

    final cdnrSheet = excel['cdnr'];
    cdnrSheet.appendRow([
      TextCellValue('GSTIN of Supplier'),
      TextCellValue('Note/Refund Voucher Number'),
      TextCellValue('Note/Refund Voucher date'),
      TextCellValue('Document Type'),
      TextCellValue('Place Of Supply'),
      TextCellValue('Note/Refund Voucher Value'),
      TextCellValue('Rate'),
      TextCellValue('Taxable Value'),
      TextCellValue('Integrated Tax Paid'),
      TextCellValue('Central Tax Paid'),
      TextCellValue('State/UT Tax Paid'),
      TextCellValue('Cess Paid'),
      TextCellValue('Eligibility For ITC'),
      TextCellValue('Availed ITC Integrated Tax'),
      TextCellValue('Availed ITC Central Tax'),
      TextCellValue('Availed ITC State/UT Tax'),
      TextCellValue('Availed ITC Cess'),
    ]);

    // Fetch Purchases
    // NOTE: Purchases in this app do not save GST breakdown fields.
    // We use grandTotal as the invoice value and taxable value.
    final purchasesSnap =
        await _accountCollection(accountId, 'purchases').get();
    for (var doc in purchasesSnap.docs) {
      final data = doc.data();
      final dateStr = data['date']?.toString() ?? '';
      if (!_isDateInPeriod(dateStr, month, year)) continue;

      // Purchases don't have a dedicated GSTIN field - skip if no way to identify supplier
      final supplierName =
          data['party']?.toString() ?? data['clientName']?.toString() ?? '';
      final invValue = _parseAmt(data['grandTotal']);

      b2bSheet.appendRow([
        TextCellValue(''), // No supplier GSTIN available
        TextCellValue(supplierName),
        TextCellValue(
            data['purchaseNo']?.toString() ?? ''),
        TextCellValue(_formatDate(dateStr)),
        DoubleCellValue(invValue),
        TextCellValue(''), // No POS available
        TextCellValue('N'),
        TextCellValue('Regular'),
        DoubleCellValue(0), // No rate info
        DoubleCellValue(invValue), // Use grandTotal as taxable
        DoubleCellValue(0), // No IGST breakdown
        DoubleCellValue(0),
        DoubleCellValue(0),
        DoubleCellValue(0),
        TextCellValue('Inputs'),
        DoubleCellValue(0),
        DoubleCellValue(0),
        DoubleCellValue(0),
        DoubleCellValue(0),
      ]);
    }

    // Fetch Debit Notes (Inward)
    final debitNotesSnap =
        await _accountCollection(accountId, 'debit_notes').get();
    for (var doc in debitNotesSnap.docs) {
      final data = doc.data();
      final dateStr = data['date']?.toString() ?? '';
      if (!_isDateInPeriod(dateStr, month, year)) continue;

      final partyGstin = data['partyGstin']?.toString().trim() ??
          data['clientGstin']?.toString().trim() ??
          '';
      if (partyGstin.isNotEmpty && partyGstin.length >= 15) {
        final rate = _getGstRate(data);
        final taxable = _parseAmt(data['taxableAmount']);
        final val = _parseAmt(data['grandTotal']);
        final pos = _getPos(data,
            stateKey: 'partyState',
            cpsKey: 'partyCPS',
            gstinKey: 'partyGstin');

        final igstAmount = _parseAmt(data['igstAmount']);
        final cgstAmount = _parseAmt(data['cgstAmount']);
        final sgstAmount = _parseAmt(data['sgstAmount']);

        cdnrSheet.appendRow([
          TextCellValue(partyGstin),
          TextCellValue(_getNoteNo(data)),
          TextCellValue(_formatDate(dateStr)),
          TextCellValue('D'),
          TextCellValue(pos),
          DoubleCellValue(val),
          DoubleCellValue(rate),
          DoubleCellValue(taxable),
          DoubleCellValue(igstAmount),
          DoubleCellValue(cgstAmount),
          DoubleCellValue(sgstAmount),
          DoubleCellValue(0),
          TextCellValue('Inputs'),
          DoubleCellValue(igstAmount),
          DoubleCellValue(cgstAmount),
          DoubleCellValue(sgstAmount),
          DoubleCellValue(0),
        ]);
      }
    }

    final fileName = 'GSTR-2B_${month}_$year.xlsx';
    _cleanupAndFormat(excel);
    return await _saveUploadAndRecord(
      excel: excel,
      fileName: fileName,
      accountId: accountId,
      reportType: 'GSTR-2B',
      month: month,
      year: year,
    );
  }

  // ─── GSTR-3B ───────────────────────────────────────────────────────
  Future<String> generateGstr3B(String accountId, int month, int year) async {
    final excel = Excel.createExcel();
    final sheet = excel['GSTR-3B Summary'];

    sheet.appendRow([TextCellValue('GSTR-3B Summary for $month/$year')]);
    sheet.appendRow([TextCellValue('')]);

    // Section 3.1 - Outward Supplies
    double outTaxable = 0, outIgst = 0, outCgst = 0, outSgst = 0;

    final billsSnap = await _accountCollection(accountId, 'bills').get();
    for (var doc in billsSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      outTaxable += _parseAmt(data['taxableAmount']);
      outIgst += _parseAmt(data['igstAmount']);
      outCgst += _parseAmt(data['cgstAmount']);
      outSgst += _parseAmt(data['sgstAmount']);
    }
    final creditNotesSnap =
        await _accountCollection(accountId, 'credit_notes').get();
    for (var doc in creditNotesSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      outTaxable -= _parseAmt(data['taxableAmount']);
      outIgst -= _parseAmt(data['igstAmount']);
      outCgst -= _parseAmt(data['cgstAmount']);
      outSgst -= _parseAmt(data['sgstAmount']);
    }

    sheet.appendRow([TextCellValue('3.1 Details of Outward Supplies')]);
    sheet.appendRow([
      TextCellValue('Nature of Supplies'),
      TextCellValue('Total Taxable Value'),
      TextCellValue('Integrated Tax'),
      TextCellValue('Central Tax'),
      TextCellValue('State/UT Tax'),
    ]);
    sheet.appendRow([
      TextCellValue('(a) Outward taxable supplies'),
      DoubleCellValue(outTaxable),
      DoubleCellValue(outIgst),
      DoubleCellValue(outCgst),
      DoubleCellValue(outSgst),
    ]);
    sheet.appendRow([TextCellValue('')]);

    // Section 4 - Eligible ITC
    double inIgst = 0, inCgst = 0, inSgst = 0;
    final purchasesSnap =
        await _accountCollection(accountId, 'purchases').get();
    for (var doc in purchasesSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      inIgst += _parseAmt(data['igstAmount']);
      inCgst += _parseAmt(data['cgstAmount']);
      inSgst += _parseAmt(data['sgstAmount']);
    }
    final debitNotesSnap =
        await _accountCollection(accountId, 'debit_notes').get();
    for (var doc in debitNotesSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      inIgst -= _parseAmt(data['igstAmount']);
      inCgst -= _parseAmt(data['cgstAmount']);
      inSgst -= _parseAmt(data['sgstAmount']);
    }

    sheet.appendRow([TextCellValue('4. Eligible ITC')]);
    sheet.appendRow([
      TextCellValue('Details'),
      TextCellValue('Integrated Tax'),
      TextCellValue('Central Tax'),
      TextCellValue('State/UT Tax'),
    ]);
    sheet.appendRow([
      TextCellValue(
          '(A) ITC Available (whether in full or part) - (5) All other ITC'),
      DoubleCellValue(inIgst),
      DoubleCellValue(inCgst),
      DoubleCellValue(inSgst),
    ]);

    final fileName = 'GSTR-3B_${month}_$year.xlsx';
    _cleanupAndFormat(excel);
    return await _saveUploadAndRecord(
      excel: excel,
      fileName: fileName,
      accountId: accountId,
      reportType: 'GSTR-3B',
      month: month,
      year: year,
    );
  }

  // ─── GSTR-9 (Annual) ──────────────────────────────────────────────
  Future<String> generateGstr9(String accountId, int startYear, int endYear) async {
    final excel = Excel.createExcel();
    final sheet = excel['GSTR-9 Annual'];

    sheet.appendRow([TextCellValue('GSTR-9 Annual Return FY $startYear-$endYear')]);
    sheet.appendRow([TextCellValue('')]);

    // Table 4 - Outward supplies on which tax is payable
    double b2bTxval = 0, b2bIgst = 0, b2bCgst = 0, b2bSgst = 0;
    double b2cTxval = 0, b2cIgst = 0, b2cCgst = 0, b2cSgst = 0;
    double cdnrTxval = 0, cdnrIgst = 0, cdnrCgst = 0, cdnrSgst = 0;

    final billsSnap = await _accountCollection(accountId, 'bills').get();
    for (var doc in billsSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      final gstin = data['clientGstin']?.toString().trim() ?? '';
      final txval = _parseAmt(data['taxableAmount']);
      final igst = _parseAmt(data['igstAmount']);
      final cgst = _parseAmt(data['cgstAmount']);
      final sgst = _parseAmt(data['sgstAmount']);

      if (gstin.isNotEmpty && gstin.length >= 15) {
        b2bTxval += txval; b2bIgst += igst; b2bCgst += cgst; b2bSgst += sgst;
      } else {
        b2cTxval += txval; b2cIgst += igst; b2cCgst += cgst; b2cSgst += sgst;
      }
    }

    final creditNotesSnap = await _accountCollection(accountId, 'credit_notes').get();
    for (var doc in creditNotesSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      cdnrTxval += _parseAmt(data['taxableAmount']);
      cdnrIgst += _parseAmt(data['igstAmount']);
      cdnrCgst += _parseAmt(data['cgstAmount']);
      cdnrSgst += _parseAmt(data['sgstAmount']);
    }

    sheet.appendRow([TextCellValue('Table 4 - Outward Supplies')]);
    sheet.appendRow([
      TextCellValue('Category'), TextCellValue('Taxable Value'),
      TextCellValue('IGST'), TextCellValue('CGST'), TextCellValue('SGST'),
    ]);
    sheet.appendRow([TextCellValue('B2B'), DoubleCellValue(b2bTxval), DoubleCellValue(b2bIgst), DoubleCellValue(b2bCgst), DoubleCellValue(b2bSgst)]);
    sheet.appendRow([TextCellValue('B2C'), DoubleCellValue(b2cTxval), DoubleCellValue(b2cIgst), DoubleCellValue(b2cCgst), DoubleCellValue(b2cSgst)]);
    sheet.appendRow([TextCellValue('Credit/Debit Notes'), DoubleCellValue(cdnrTxval), DoubleCellValue(cdnrIgst), DoubleCellValue(cdnrCgst), DoubleCellValue(cdnrSgst)]);
    sheet.appendRow([TextCellValue('')]);

    // Table 6 - ITC Availed
    double itcIgst = 0, itcCgst = 0, itcSgst = 0;
    final purchasesSnap = await _accountCollection(accountId, 'purchases').get();
    for (var doc in purchasesSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      itcIgst += _parseAmt(data['igstAmount']);
      itcCgst += _parseAmt(data['cgstAmount']);
      itcSgst += _parseAmt(data['sgstAmount']);
    }

    sheet.appendRow([TextCellValue('Table 6 - ITC Availed')]);
    sheet.appendRow([
      TextCellValue('Details'), TextCellValue('IGST'), TextCellValue('CGST'), TextCellValue('SGST'),
    ]);
    sheet.appendRow([TextCellValue('All other ITC'), DoubleCellValue(itcIgst), DoubleCellValue(itcCgst), DoubleCellValue(itcSgst)]);
    sheet.appendRow([TextCellValue('')]);

    // Table 9 - Tax Paid
    final totalIgst = b2bIgst + b2cIgst - cdnrIgst;
    final totalCgst = b2bCgst + b2cCgst - cdnrCgst;
    final totalSgst = b2bSgst + b2cSgst - cdnrSgst;

    sheet.appendRow([TextCellValue('Table 9 - Tax Payable')]);
    sheet.appendRow([TextCellValue('Tax Head'), TextCellValue('Amount')]);
    sheet.appendRow([TextCellValue('IGST'), DoubleCellValue(totalIgst)]);
    sheet.appendRow([TextCellValue('CGST'), DoubleCellValue(totalCgst)]);
    sheet.appendRow([TextCellValue('SGST'), DoubleCellValue(totalSgst)]);

    final fileName = 'GSTR-9_FY${startYear}-${endYear}.xlsx';
    _cleanupAndFormat(excel);
    return await _saveUploadAndRecord(
      excel: excel,
      fileName: fileName,
      accountId: accountId,
      reportType: 'GSTR-9',
      month: 0,
      year: endYear,
      startYear: startYear,
    );
  }

  // ─── HELPERS ───────────────────────────────────────────────────────

  void _cleanupAndFormat(Excel excel) {
    // Set a real sheet as default so we can delete the auto-created one
    final sheetNames = excel.tables.keys.toList();
    final defaultSheet = excel.getDefaultSheet();

    // Find the first non-default sheet to promote
    for (final name in sheetNames) {
      if (name != defaultSheet) {
        excel.setDefaultSheet(name);
        break;
      }
    }

    // Set column widths on all real sheets
    for (var name in sheetNames) {
      if (name != defaultSheet) {
        final sheet = excel.tables[name]!;
        for (int i = 0; i < sheet.maxColumns; i++) {
          sheet.setColumnWidth(i, 25.0);
        }
      }
    }

    // Now delete the original default sheet if it's the auto-created one
    if (defaultSheet != null && sheetNames.length > 1 &&
        (defaultSheet == 'Sheet1' || !sheetNames.any((n) => n != defaultSheet))) {
      try {
        excel.delete(defaultSheet);
      } catch (_) {
        // Silently ignore if delete fails
      }
    }
  }

  bool _isDateInPeriod(String? dateStr, int month, int year) {
    if (dateStr == null || dateStr.isEmpty) return false;
    try {
      final parts = dateStr.split(RegExp(r'[/|-]'));
      if (parts.length >= 3) {
        final dYear = int.parse(parts[2]);
        final dMonth = int.parse(parts[1]);
        if (month > 100) {
          final q = month - 100;
          if (q == 1) return dYear == year && dMonth >= 4 && dMonth <= 6;
          if (q == 2) return dYear == year && dMonth >= 7 && dMonth <= 9;
          if (q == 3) return dYear == year && dMonth >= 10 && dMonth <= 12;
          if (q == 4) return dYear == year && dMonth >= 1 && dMonth <= 3;
        }
        return dYear == year && dMonth == month;
      }
    } catch (_) {}
    return false;
  }

  bool _isDateInFinancialYear(String? dateStr, int startYear, int endYear) {
    if (dateStr == null || dateStr.isEmpty) return false;
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        final dYear = int.parse(parts[2]);
        final dMonth = int.parse(parts[1]);
        // Financial year: April of startYear to March of endYear
        if (dYear == startYear && dMonth >= 4) return true;
        if (dYear == endYear && dMonth <= 3) return true;
      }
    } catch (_) {}
    return false;
  }

  /// Save locally, upload to Firebase Storage, and record metadata in Firestore.
  /// Returns the local file path.
  Future<String> _saveUploadAndRecord({
    required Excel excel,
    required String fileName,
    required String accountId,
    required String reportType,
    required int month,
    required int year,
    int? startYear,
  }) async {
    // 1. Save locally
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    final bytes = excel.save();
    if (bytes == null) throw Exception('Failed to generate Excel bytes');
    await file.writeAsBytes(bytes);

    // 2. Upload to Firebase Storage
    String? downloadUrl;
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('accounts/$accountId/gstr_reports/$fileName');
      await storageRef.putFile(file);
      downloadUrl = await storageRef.getDownloadURL();
    } catch (e) {
      debugPrint('Firebase Storage upload error (non-critical): $e');
    }

    // 3. Save metadata to Firestore
    try {
      await _accountCollection(accountId, 'gstr_reports').add({
        'reportType': reportType,
        'month': month,
        'year': year,
        'startYear': startYear,
        'fileName': fileName,
        'excelUrl': downloadUrl,
        'jsonUrl': null,
        'jsonFileName': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Firestore metadata save error (non-critical): $e');
    }

    return file.path;
  }

  /// Delete a report: remove from Firebase Storage and Firestore.
  Future<void> deleteReport(String accountId, String reportId,
      {String? excelUrl, String? jsonUrl}) async {
    // Delete from Storage
    try {
      if (excelUrl != null && excelUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(excelUrl).delete();
      }
      if (jsonUrl != null && jsonUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(jsonUrl).delete();
      }
    } catch (e) {
      debugPrint('Storage delete error: $e');
    }
    // Delete Firestore metadata
    try {
      await _accountCollection(accountId, 'gstr_reports').doc(reportId).delete();
    } catch (e) {
      debugPrint('Firestore delete error: $e');
    }
  }
}
