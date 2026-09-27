import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

class GstrJsonService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const Map<String, String> stateCodes = {
    'Jammu & Kashmir': '01',
    'Himachal Pradesh': '02',
    'Punjab': '03',
    'Chandigarh': '04',
    'Uttarakhand': '05',
    'Haryana': '06',
    'Delhi': '07',
    'Rajasthan': '08',
    'Uttar Pradesh': '09',
    'Bihar': '10',
    'Sikkim': '11',
    'Arunachal Pradesh': '12',
    'Nagaland': '13',
    'Manipur': '14',
    'Mizoram': '15',
    'Tripura': '16',
    'Meghalaya': '17',
    'Assam': '18',
    'West Bengal': '19',
    'Jharkhand': '20',
    'Odisha': '21',
    'Chhattisgarh': '22',
    'Madhya Pradesh': '23',
    'Gujarat': '24',
    'Daman & Diu/Dadra & Nagar Haveli': '25',
    'Dadra & Nagar Haveli': '26',
    'Maharashtra': '27',
    'Andhra Pradesh(Old)': '28',
    'Karnataka': '29',
    'Goa': '30',
    'Lakshadweep': '31',
    'Kerala': '32',
    'Tamil Nadu': '33',
    'Puducherry': '34',
    'Andaman & Nicobar': '35',
    'Telangana': '36',
    'Andhra Pradesh': '37',
    'Ladakh': '38',
    'Foreign Country': '96',
    'Other Territory': '97',
  };

  double _parseAmt(dynamic val) {
    if (val == null) return 0.0;
    if (val is double) return val;
    if (val is int) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  double _rd(double val) {
    return double.parse(val.toStringAsFixed(2));
  }

  String _formatDateForGst(String dateStr) {
    return dateStr.replaceAll('/', '-');
  }

  String _getStateCode(String? state, String? gstin) {
    if (gstin != null && gstin.length >= 2) {
      return gstin.substring(0, 2);
    }
    if (state != null) {
      for (var entry in stateCodes.entries) {
        if (state.toLowerCase().contains(entry.key.toLowerCase())) {
          return entry.value;
        }
      }
    }
    return '';
  }

  bool _isDateInPeriod(String? dateStr, int month, int year) {
    if (dateStr == null || dateStr.isEmpty) return false;
    try {
      List<String> parts = dateStr.split(RegExp(r'[/|-]'));
      if (parts.length >= 3) {
        int m = int.parse(parts[1]);
        int y = int.parse(parts[2]);
        if (month > 100) {
          int q = month - 100;
          if (q == 1) return y == year && m >= 4 && m <= 6;
          if (q == 2) return y == year && m >= 7 && m <= 9;
          if (q == 3) return y == year && m >= 10 && m <= 12;
          if (q == 4) return y == year && m >= 1 && m <= 3;
        }
        return m == month && y == year;
      }
    } catch (e) {}
    return false;
  }

  bool _isDateInFinancialYear(String? dateStr, int startYear, int endYear) {
    if (dateStr == null || dateStr.isEmpty) return false;
    try {
      List<String> parts = dateStr.split(RegExp(r'[/|-]'));
      if (parts.length >= 3) {
        int m = int.parse(parts[1]);
        int y = int.parse(parts[2]);
        if (y == startYear && m >= 4) return true;
        if (y == endYear && m <= 3) return true;
      }
    } catch (e) {}
    return false;
  }

  Future<Map<String, String>> _saveAndUploadReport(
      String accountId, String fileName, Map<String, dynamic> jsonData,
      {String? existingDocId}) async {
    final String jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);
    
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final File file = File(filePath);
    await file.writeAsString(jsonString);

    final Reference storageRef = _storage.ref().child('accounts/$accountId/gstr_reports/$fileName');
    await storageRef.putFile(file);
    final String downloadUrl = await storageRef.getDownloadURL();

    if (existingDocId != null && existingDocId.isNotEmpty) {
      await _firestore.collection('accounts').doc(accountId).collection('gstr_reports').doc(existingDocId).update({
        'jsonUrl': downloadUrl,
        'jsonFileName': fileName,
        'jsonUpdatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await _firestore.collection('accounts').doc(accountId).collection('gstr_reports').add({
        'fileName': fileName,
        'jsonUrl': downloadUrl,
        'excelUrl': null,
        'jsonFileName': fileName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return {'filePath': filePath, 'downloadUrl': downloadUrl};
  }

  Future<Map<String, String>> generateGSTR1(String accountId, String accountGstin, int month, int year, {String? existingDocId}) async {
    final String fp = '${month.toString().padLeft(2, '0')}$year';
    
    final QuerySnapshot billsSnapshot = await _firestore
        .collection('accounts')
        .doc(accountId)
        .collection('bills')
        .get();

    final QuerySnapshot creditNotesSnapshot = await _firestore
        .collection('accounts')
        .doc(accountId)
        .collection('credit_notes')
        .get();

    Map<String, List<Map<String, dynamic>>> b2bInvoices = {};
    List<Map<String, dynamic>> b2csInvoices = [];
    Map<String, List<Map<String, dynamic>>> cdnrNotes = {};

    for (var doc in billsSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final String date = data['date'] ?? '';
      if (!_isDateInPeriod(date, month, year)) continue;

      final String gstin = data['clientGstin'] ?? '';
      final String pos = _getStateCode(data['clientState'], gstin);
      final double taxable = _parseAmt(data['taxableAmount']);
      final double sgst = _parseAmt(data['sgstAmount']);
      final double cgst = _parseAmt(data['cgstAmount']);
      final double igst = _parseAmt(data['igstAmount']);
      final double rate = _parseAmt(data['igst']) > 0 
          ? _parseAmt(data['igst']) 
          : (_parseAmt(data['sgst']) + _parseAmt(data['cgst']));
      
      if (gstin.isNotEmpty && gstin.length >= 15) {
        // B2B
        if (!b2bInvoices.containsKey(gstin)) {
          b2bInvoices[gstin] = [];
        }
        b2bInvoices[gstin]!.add({
          "inum": data['billNo'] ?? '',
          "idt": _formatDateForGst(date),
          "val": _rd(_parseAmt(data['grandTotal'])),
          "pos": pos,
          "rchrg": "N",
          "inv_typ": "R",
          "itms": [
            {
              "num": 1,
              "itm_det": {
                "txval": _rd(taxable),
                "rt": _rd(rate),
                "iamt": _rd(igst),
                "camt": _rd(cgst),
                "samt": _rd(sgst),
                "csamt": 0
              }
            }
          ]
        });
      } else {
        // B2CS
        b2csInvoices.add({
          "pos": pos,
          "typ": "OE",
          "txval": _rd(taxable),
          "rt": _rd(rate),
          "iamt": _rd(igst),
          "camt": _rd(cgst),
          "samt": _rd(sgst),
          "csamt": 0
        });
      }
    }

    for (var doc in creditNotesSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final String date = data['date'] ?? '';
      if (!_isDateInPeriod(date, month, year)) continue;

      final String gstin = (data['clientGstin'] ?? data['partyGstin']) ?? '';
      if (gstin.isNotEmpty && gstin.length >= 15) {
        final String pos = _getStateCode(data['clientState'] ?? data['partyCPS'], gstin);
        final double taxable = _parseAmt(data['taxableAmount']);
        final double sgst = _parseAmt(data['sgstAmount']);
        final double cgst = _parseAmt(data['cgstAmount']);
        final double igst = _parseAmt(data['igstAmount']);
        final double rate = _parseAmt(data['igst']) > 0 
            ? _parseAmt(data['igst']) 
            : (_parseAmt(data['sgst']) + _parseAmt(data['cgst']));

        if (!cdnrNotes.containsKey(gstin)) {
          cdnrNotes[gstin] = [];
        }
        cdnrNotes[gstin]!.add({
          "ntty": "C",
          "nt_num": data['crNoteNo'] ?? '',
          "nt_dt": _formatDateForGst(date),
          "val": _rd(_parseAmt(data['grandTotal'])),
          "pos": pos,
          "itms": [
            {
              "num": 1,
              "itm_det": {
                "txval": _rd(taxable),
                "rt": _rd(rate),
                "iamt": _rd(igst),
                "camt": _rd(cgst),
                "samt": _rd(sgst),
                "csamt": 0
              }
            }
          ]
        });
      }
    }

    List<Map<String, dynamic>> b2bList = [];
    b2bInvoices.forEach((gstin, invs) {
      b2bList.add({
        "ctin": gstin,
        "inv": invs
      });
    });

    List<Map<String, dynamic>> cdnrList = [];
    cdnrNotes.forEach((gstin, nts) {
      cdnrList.add({
        "ctin": gstin,
        "nt": nts
      });
    });

    Map<String, dynamic> gstr1Json = {
      "gstin": accountGstin,
      "fp": fp,
      "b2b": b2bList,
      "b2cs": b2csInvoices,
      "cdnr": cdnrList
    };

    final String fileName = 'GSTR1_${accountGstin}_$fp.json';
    return await _saveAndUploadReport(accountId, fileName, gstr1Json, existingDocId: existingDocId);
  }

  Future<Map<String, String>> generateGSTR2B(String accountId, String accountGstin, int month, int year, {String? existingDocId}) async {
    final String rtnprd = '${month.toString().padLeft(2, '0')}$year';
    
    final QuerySnapshot purchasesSnapshot = await _firestore
        .collection('accounts')
        .doc(accountId)
        .collection('purchases')
        .get();

    final QuerySnapshot debitNotesSnapshot = await _firestore
        .collection('accounts')
        .doc(accountId)
        .collection('debit_notes')
        .get();

    Map<String, List<Map<String, dynamic>>> b2bPurchases = {};
    Map<String, List<Map<String, dynamic>>> cdnrNotes = {};

    for (var doc in purchasesSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final String date = data['date'] ?? '';
      if (!_isDateInPeriod(date, month, year)) continue;

      final double grandTotal = _parseAmt(data['grandTotal'] ?? data['amount']);
      
      // Purchases don't save GST fields in this model
      final String gstin = "UNKNOWN_GSTIN"; // Placeholder as we don't have supplier GSTIN in purchase
      if (!b2bPurchases.containsKey(gstin)) {
        b2bPurchases[gstin] = [];
      }
      b2bPurchases[gstin]!.add({
        "inum": data['purchaseNo'] ?? '',
        "idt": _formatDateForGst(date),
        "val": _rd(grandTotal),
        "pos": "",
        "typ": "R",
        "itms": [
          {
            "num": 1,
            "itm_det": {
              "txval": _rd(grandTotal),
              "rt": 0,
              "iamt": 0,
              "camt": 0,
              "samt": 0,
              "csamt": 0
            },
            "itc": {
              "iamt": 0,
              "camt": 0,
              "samt": 0,
              "csamt": 0
            }
          }
        ]
      });
    }

    for (var doc in debitNotesSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final String date = data['date'] ?? '';
      if (!_isDateInPeriod(date, month, year)) continue;

      final String gstin = (data['partyGstin'] ?? data['clientGstin']) ?? '';
      if (gstin.isNotEmpty) {
        final String pos = _getStateCode(data['partyCPS'] ?? data['clientState'], gstin);
        final double taxable = _parseAmt(data['taxableAmount']);
        final double sgst = _parseAmt(data['sgstAmount']);
        final double cgst = _parseAmt(data['cgstAmount']);
        final double igst = _parseAmt(data['igstAmount']);
        final double rate = _parseAmt(data['igst']) > 0 
            ? _parseAmt(data['igst']) 
            : (_parseAmt(data['sgst']) + _parseAmt(data['cgst']));

        if (!cdnrNotes.containsKey(gstin)) {
          cdnrNotes[gstin] = [];
        }
        cdnrNotes[gstin]!.add({
          "ntty": "D",
          "nt_num": data['dbNoteNo'] ?? '',
          "nt_dt": _formatDateForGst(date),
          "val": _rd(_parseAmt(data['grandTotal'])),
          "pos": pos,
          "itms": [
            {
              "num": 1,
              "itm_det": {
                "txval": _rd(taxable),
                "rt": _rd(rate),
                "iamt": _rd(igst),
                "camt": _rd(cgst),
                "samt": _rd(sgst),
                "csamt": 0
              },
              "itc": {
                "iamt": _rd(igst),
                "camt": _rd(cgst),
                "samt": _rd(sgst),
                "csamt": 0
              }
            }
          ]
        });
      }
    }

    List<Map<String, dynamic>> b2bList = [];
    b2bPurchases.forEach((gstin, invs) {
      b2bList.add({
        "ctin": gstin,
        "trdnm": "Supplier", 
        "inv": invs
      });
    });

    List<Map<String, dynamic>> cdnrList = [];
    cdnrNotes.forEach((gstin, nts) {
      cdnrList.add({
        "ctin": gstin,
        "nt": nts
      });
    });

    Map<String, dynamic> gstr2bJson = {
      "gstin": accountGstin,
      "rtnprd": rtnprd,
      "docdata": {
        "b2b": b2bList,
        "cdnr": cdnrList
      }
    };

    final String fileName = 'GSTR2B_${accountGstin}_$rtnprd.json';
    return await _saveAndUploadReport(accountId, fileName, gstr2bJson, existingDocId: existingDocId);
  }

  Future<Map<String, String>> generateGSTR3B(String accountId, String accountGstin, int month, int year, {String? existingDocId}) async {
    final String retPeriod = '${month.toString().padLeft(2, '0')}$year';
    
    // Aggregate outward supplies from bills minus credit notes
    double outTxval = 0, outIamt = 0, outCamt = 0, outSamt = 0;
    
    final billsSnap = await _firestore.collection('accounts').doc(accountId).collection('bills').get();
    for (var doc in billsSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      outTxval += _parseAmt(data['taxableAmount']);
      outIamt += _parseAmt(data['igstAmount']);
      outCamt += _parseAmt(data['cgstAmount']);
      outSamt += _parseAmt(data['sgstAmount']);
    }
    
    final creditSnap = await _firestore.collection('accounts').doc(accountId).collection('credit_notes').get();
    for (var doc in creditSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      outTxval -= _parseAmt(data['taxableAmount']);
      outIamt -= _parseAmt(data['igstAmount']);
      outCamt -= _parseAmt(data['cgstAmount']);
      outSamt -= _parseAmt(data['sgstAmount']);
    }

    // Aggregate ITC from purchases and debit notes
    double itcIamt = 0, itcCamt = 0, itcSamt = 0;
    final purchaseSnap = await _firestore.collection('accounts').doc(accountId).collection('purchases').get();
    for (var doc in purchaseSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      itcIamt += _parseAmt(data['igstAmount']);
      itcCamt += _parseAmt(data['cgstAmount']);
      itcSamt += _parseAmt(data['sgstAmount']);
    }
    
    final debitSnap = await _firestore.collection('accounts').doc(accountId).collection('debit_notes').get();
    for (var doc in debitSnap.docs) {
      final data = doc.data();
      if (!_isDateInPeriod(data['date']?.toString(), month, year)) continue;
      itcIamt += _parseAmt(data['igstAmount']);
      itcCamt += _parseAmt(data['cgstAmount']);
      itcSamt += _parseAmt(data['sgstAmount']);
    }

    Map<String, dynamic> gstr3bJson = {
      "gstin": accountGstin,
      "ret_period": retPeriod,
      "sup_details": {
        "osup_det": {"txval": _rd(outTxval), "iamt": _rd(outIamt), "camt": _rd(outCamt), "samt": _rd(outSamt), "csamt": 0},
        "osup_zero": {"txval": 0, "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
        "osup_nil_exmp": {"txval": 0},
        "isup_rev": {"txval": 0, "iamt": 0, "camt": 0, "samt": 0, "csamt": 0}
      },
      "itc_elg": {
        "itc_avl": [
          {"ty": "IMPG", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "IMPS", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "ISRC", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "ISD", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "OTH", "iamt": _rd(itcIamt), "camt": _rd(itcCamt), "samt": _rd(itcSamt), "csamt": 0}
        ],
        "itc_rev": [
          {"ty": "RUL", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "OTH", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0}
        ],
        "itc_net": {"iamt": _rd(itcIamt), "camt": _rd(itcCamt), "samt": _rd(itcSamt), "csamt": 0},
        "itc_inelg": [
          {"ty": "RUL", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0},
          {"ty": "OTH", "iamt": 0, "camt": 0, "samt": 0, "csamt": 0}
        ]
      },
      "intr_ltfee": {
        "intr_details": {"iamt": 0, "camt": 0, "samt": 0, "csamt": 0}
      }
    };

    final String fileName = 'GSTR3B_${accountGstin}_$retPeriod.json';
    return await _saveAndUploadReport(accountId, fileName, gstr3bJson, existingDocId: existingDocId);
  }

  Future<Map<String, String>> generateGSTR9(String accountId, String accountGstin, int startYear, int endYear, {String? existingDocId}) async {
    final String fp = '$startYear-$endYear';
    
    // Table 4 - Outward supplies
    double b2bTxval = 0, b2bIamt = 0, b2bCamt = 0, b2bSamt = 0;
    double b2cTxval = 0, b2cIamt = 0, b2cCamt = 0, b2cSamt = 0;
    double cdnrTxval = 0, cdnrIamt = 0, cdnrCamt = 0, cdnrSamt = 0;

    final billsSnap = await _firestore.collection('accounts').doc(accountId).collection('bills').get();
    for (var doc in billsSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      final gstin = data['clientGstin']?.toString().trim() ?? '';
      final txval = _parseAmt(data['taxableAmount']);
      final igst = _parseAmt(data['igstAmount']);
      final cgst = _parseAmt(data['cgstAmount']);
      final sgst = _parseAmt(data['sgstAmount']);
      if (gstin.isNotEmpty && gstin.length >= 15) {
        b2bTxval += txval; b2bIamt += igst; b2bCamt += cgst; b2bSamt += sgst;
      } else {
        b2cTxval += txval; b2cIamt += igst; b2cCamt += cgst; b2cSamt += sgst;
      }
    }

    final creditSnap = await _firestore.collection('accounts').doc(accountId).collection('credit_notes').get();
    for (var doc in creditSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      cdnrTxval += _parseAmt(data['taxableAmount']);
      cdnrIamt += _parseAmt(data['igstAmount']);
      cdnrCamt += _parseAmt(data['cgstAmount']);
      cdnrSamt += _parseAmt(data['sgstAmount']);
    }

    // Table 6 - ITC
    double itcIamt = 0, itcCamt = 0, itcSamt = 0;
    final purchaseSnap = await _firestore.collection('accounts').doc(accountId).collection('purchases').get();
    for (var doc in purchaseSnap.docs) {
      final data = doc.data();
      if (!_isDateInFinancialYear(data['date']?.toString(), startYear, endYear)) continue;
      itcIamt += _parseAmt(data['igstAmount']);
      itcCamt += _parseAmt(data['cgstAmount']);
      itcSamt += _parseAmt(data['sgstAmount']);
    }

    // Table 9 - Tax payable
    final totalIamt = b2bIamt + b2cIamt - cdnrIamt;
    final totalCamt = b2bCamt + b2cCamt - cdnrCamt;
    final totalSamt = b2bSamt + b2cSamt - cdnrSamt;

    Map<String, dynamic> gstr9Json = {
      "gstin": accountGstin,
      "fp": fp,
      "table4": {
        "b2b": {"txval": _rd(b2bTxval), "iamt": _rd(b2bIamt), "camt": _rd(b2bCamt), "samt": _rd(b2bSamt), "csamt": 0},
        "b2c": {"txval": _rd(b2cTxval), "iamt": _rd(b2cIamt), "camt": _rd(b2cCamt), "samt": _rd(b2cSamt), "csamt": 0},
        "cdnr": {"txval": _rd(cdnrTxval), "iamt": _rd(cdnrIamt), "camt": _rd(cdnrCamt), "samt": _rd(cdnrSamt), "csamt": 0},
        "cdnur": {"txval": 0, "iamt": 0, "camt": 0, "samt": 0, "csamt": 0}
      },
      "table5": {
        "nil_rated": {"inter": 0, "intra": 0},
        "exempted": {"inter": 0, "intra": 0},
        "non_gst": {"inter": 0, "intra": 0}
      },
      "table6": {
        "itc_avl": {"iamt": _rd(itcIamt), "camt": _rd(itcCamt), "samt": _rd(itcSamt), "csamt": 0}
      },
      "table9": {
        "tax_pay": {"iamt": _rd(totalIamt), "camt": _rd(totalCamt), "samt": _rd(totalSamt), "csamt": 0}
      }
    };

    final String fileName = 'GSTR9_${accountGstin}_$fp.json';
    return await _saveAndUploadReport(accountId, fileName, gstr9Json, existingDocId: existingDocId);
  }
}
