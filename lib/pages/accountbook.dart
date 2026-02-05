import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:e_akshar/widget/snakebar.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
    import 'package:flutter/services.dart' show rootBundle;

class AccountBook extends StatefulWidget {
   final void Function(
          String pdfUrl, String title, String? docId, String? voucherType)?
      onOpenPdf;
  const AccountBook({super.key, this.onOpenPdf});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

class _AccountBookState extends State<AccountBook> {
  String _selectedLedgerId = '';
  String _selectedLedgerName = '';
  List<Map<String, dynamic>> _ledgers = [];
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;
  double _openingBalance = 0;
  double _closingBalance = 0;
  String _ledgerSearchQuery = ''; // ✅ NEW
  late TextEditingController _ledgerSearchController; // ✅ NEW

  @override
  void initState() {
    super.initState();
    _ledgerSearchController = TextEditingController();
    _loadLedgers();
  }

  @override
  void dispose() {
    _ledgerSearchController.dispose(); // ✅ Dispose
    super.dispose();
  }

  Future<void> _loadLedgers() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('ledgers').get();

      final ledgers = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name']?.toString() ?? 'Unknown',
          'openingBalance': (data['openingBalance'] ?? 0).toDouble(),
          'address': data['address']?.toString() ?? '',
          'gstin': data['salesTaxNo']?.toString() ?? '',
        };
      }).toList();

      setState(() {
        _ledgers = ledgers;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading ledgers: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTransactions() async {
    if (_selectedLedgerId.isEmpty) return;

    try {
      setState(() => _isLoading = true);

      final transactions = <Map<String, dynamic>>[];
      double runningBalance = _openingBalance;

      // Fetch bills (Debit transactions)
      final billsSnapshot = await FirebaseFirestore.instance
          .collection('bills')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .get();

      // Fetch payments (Credit transactions)
      final paymentsSnapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('clientName', isEqualTo: _selectedLedgerName)
          .get();

      final allEntries = <Map<String, dynamic>>[];

      // ✅ FIXED: Bills with null safety
      for (var doc in billsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final pdfUrl = data['url']?.toString() ?? '';
        final isDebit = voucherType == 'Sales' || voucherType == 'Debit Note';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['billNo']?.toString() ?? 'N/A',
          'description':
              _getVoucherDescription(voucherType, data['billNo']?.toString()),
          'voucherType': voucherType,
          'debit': isDebit ? amount : 0.0,
          'credit': isDebit ? 0.0 : amount,
          'docId': doc.id,
          'collection': 'bills',
          'pdfUrl': pdfUrl,
        });
      }

      // ✅ FIXED: Payments with null safety
      for (var doc in paymentsSnapshot.docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Payment';
        final amount = ((data['amount'] as num?)?.toDouble() ?? 0);
        final pdfUrl = data['url']?.toString() ?? '';
        final isCredit = voucherType == 'Payment' || voucherType == 'Receipt';

        allEntries.add({
          'date': data['date']?.toString() ?? '',
          'sortDate': _parseDate(data['date']?.toString() ?? ''),
          'voucherNo': data['voucherNo']?.toString() ?? 'N/A',
          'description': _getVoucherDescription(
              voucherType, data['voucherNo']?.toString()),
          'voucherType': voucherType,
          'debit': isCredit ? 0.0 : amount,
          'credit': isCredit ? amount : 0.0,
          'docId': doc.id,
          'collection': 'payments',
          'pdfUrl': pdfUrl,
        });
      }

      // Sort by date
      allEntries.sort((a, b) =>
          (a['sortDate'] as DateTime).compareTo(b['sortDate'] as DateTime));

      // Calculate running balance
      for (var entry in allEntries) {
        runningBalance +=
            (entry['debit'] as double) - (entry['credit'] as double);
        transactions.add({
          ...entry,
          'balance': runningBalance,
        });
      }

      setState(() {
        _transactions = transactions;
        _closingBalance = runningBalance;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading transactions: $e');
      setState(() => _isLoading = false);
    }
  }

  // ✅ SEARCH FIELD WITH RESULTS
  Widget _buildLedgerSearchField() {
    // Local filter for instant search
    final filteredLedgers = _ledgers.where((ledger) {
      final name = ledger['name'].toString().toLowerCase();
      return name.contains(_ledgerSearchQuery.toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search Input
        Container(
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF8DC6FB), width: 1.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _ledgerSearchController,
            decoration: InputDecoration(
              hintText: _selectedLedgerName.isEmpty
                  ? 'Search a ledger...'
                  : _selectedLedgerName,
              prefixIcon: const Icon(Icons.search, color: Color(0xFF1A2D90)),
              suffixIcon: _ledgerSearchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: _clearLedgerSearch,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
              filled: false,
            ),
            onChanged: (value) {
              setState(() {
                _ledgerSearchQuery = value;
              });
            },
          ),
        ),

        // ✅ Results Dropdown (shows when searching)
        if (_ledgerSearchQuery.isNotEmpty && filteredLedgers.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            margin: const EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: 20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
              border: Border.all(color: const Color(0xFF8DC6FB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredLedgers.length,
              itemBuilder: (context, index) {
                final ledger = filteredLedgers[index];
                final balance = ledger['openingBalance'].toStringAsFixed(2);

                return ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF1A2D90).withOpacity(0.1),
                    child: Text(
                      ledger['name'][0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF1A2D90),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    ledger['name'],
                    style: AppWidget.lightTextFieldStyle().copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text('₹ $balance'),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Colors.grey[400],
                  ),
                  onTap: () {
                    _selectLedger(ledger);
                  },
                );
              },
            ),
          ),
      ],
    );
  }

// ✅ SELECT LEDGER METHOD
  void _selectLedger(Map<String, dynamic> ledger) {
    setState(() {
      _selectedLedgerId = ledger['id'] as String;
      _selectedLedgerName = ledger['name'] as String;
      _openingBalance = ledger['openingBalance'] as double;
      _ledgerSearchQuery = ''; // Clear search
      _ledgerSearchController.clear();
    });
    _loadTransactions();
  }

// ✅ CLEAR SEARCH
  void _clearLedgerSearch() {
    setState(() {
      _ledgerSearchQuery = '';
      _ledgerSearchController.clear();
    });
  }

  // ✅ FIXED: Helper methods with null safety
  String _getVoucherDescription(String voucherType, String? voucherNo) {
    final no = voucherNo ?? 'N/A';
    switch (voucherType) {
      case 'Sales':
        return 'Sales Invoice #$no';
      case 'Payment':
        return 'Payment Receipt #$no';
      case 'Receipt':
        return 'Cash Receipt #$no';
      case 'Purchase':
        return 'Purchase Bill #$no';
      case 'Credit Note':
        return 'Credit Note #$no';
      case 'Debit Note':
        return 'Debit Note #$no';
      case 'Journal':
        return 'Journal Entry #$no';
      case 'Contra':
        return 'Contra Entry #$no';
      default:
        return '$voucherType #$no';
    }
  }

  DateTime _parseDate(String dateStr) {
    if (dateStr.isEmpty) return DateTime.now();

    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // year
          int.parse(parts[1]), // month
          int.parse(parts[0]), // day
        );
      }
    } catch (e) {
      print('Date parse error: $e');
    }
    return DateTime.now();
  }

  static pw.Widget _headerCell(String text) {
    return pw.Container(
      height: 35,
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
        style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

// ✅ PRINT LEDGER ACCOUNT AS PDF
  Future<void> _printLedgerAccount() async {
    if (_transactions.isEmpty) {
    CustomSnackBar.show(
        context,
        message: 'No Transactions to Print',
        type: SnackBarType.warning,
      );
      return;
    }
    final logoData = await rootBundle.load('assets/AksharBill.png');
    final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

    try {
      final pdf = pw.Document();

      // Get ledger details
      final selectedLedger = _ledgers.firstWhere(
        (ledger) => ledger['id'] == _selectedLedgerId,
        orElse: () => {'name': _selectedLedgerName, 'address': '', 'gstin': ''},
      );

      final totalDebit = _transactions.fold<double>(
          0, (sum, t) => sum + (t['debit'] as double));
      final totalCredit = _transactions.fold<double>(
          0, (sum, t) => sum + (t['credit'] as double));

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(10),
          header: (context) => context.pageNumber == 1
              ? pw.Column(
                  children: [
                    _buildHeader(logoImage),
                  ],
                )
              : pw.Container(),
          
          build: (context) => [
            pw.Column(
              children: [
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 8),
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.black),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'LEDGER ACCOUNT STATEMENT',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Container(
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
                            border:
                                pw.Border.all(width: 1, color: PdfColors.black),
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
                                          fontSize: 13,
                                          fontWeight: pw.FontWeight.bold)),
                                  pw.SizedBox(width: 12),
                                  pw.Text(selectedLedger['name'],
                                      style: const pw.TextStyle(fontSize: 13)),
                                ],
                              ),
                              pw.Container(height: 0.5, color: PdfColors.black),
                              pw.SizedBox(height: 10),
                              pw.Row(
                                children: [
                                  pw.SizedBox(width: 40),
                                  pw.Text(
                                    selectedLedger['address'],
                                    style: const pw.TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                              pw.Container(height: 0.5, color: PdfColors.black),
                              pw.SizedBox(height: 10),
                              pw.Row(
                                children: [
                                  pw.Text(
                                    'GSTIN. : ',
                                    style: pw.TextStyle(
                                        fontSize: 13,
                                        fontWeight: pw.FontWeight.bold),
                                  ),
                                  pw.SizedBox(width: 12),
                                  pw.Text(
                                    selectedLedger['gstin'],
                                    style: const pw.TextStyle(fontSize: 13),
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
                                vertical: 10,
                              ),
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(
                                    width: 1, color: PdfColors.black),
                              ),
                              child: pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Date :',
                                      style: const pw.TextStyle(fontSize: 13)),
                                  pw.Text(
                                      '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                                      style: const pw.TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(
                                    width: 1, color: PdfColors.black),
                              ),
                              child: pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text(
                                    'Opening\nBalance: ',
                                    style: const pw.TextStyle(fontSize: 11),
                                  ),
                                  pw.Text(
                                    _openingBalance.toStringAsFixed(2),
                                    style: const pw.TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Products column
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [
                            _headerCell('Date'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                               padding: pw.EdgeInsets.symmetric(vertical: 11,horizontal: 5),
                                alignment: pw.Alignment.centerLeft,
                                child: pw.Text(
                                  (transaction['date'] as String?)
                                          ?.toString() ??
                                      '-',
                                  style: const pw.TextStyle(fontSize: 11),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    // HSN
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            _headerCell('Voucher No'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                               padding: pw.EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 5),
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  (transaction['voucherNo'] as String?)
                                          ?.toString() ??
                                      '-',
                                  style: const pw.TextStyle(fontSize: 13),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    // Qty
                    pw.Expanded(
                      flex: 3,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            _headerCell('Perticulars'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                                padding: pw.EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 5),
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  (transaction['description'] as String?)
                                          ?.toString() ??
                                      '-',
                                  style: const pw.TextStyle(fontSize: 13),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    // Debit
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            _headerCell('Debit'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                                padding: pw.EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 5),
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  ((transaction['debit'] as num?) ?? 0) > 0
                                      ? ((transaction['debit'] as num?)??0)
                                          .toStringAsFixed(2)
                                      : '-',
                                  style: const pw.TextStyle(fontSize: 13),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    // Credit
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            _headerCell('Credit'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                              padding: pw.EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 5),
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  ((transaction['credit'] as num?) ?? 0) > 0
                                      ? ((transaction['credit'] as num?)??0)
                                          .toStringAsFixed(2)
                                      : '-',
                                  style: const pw.TextStyle(fontSize: 13),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    // Balance
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            _headerCell('Balance'),
                            ..._transactions.map((transaction) {
                              return pw.Container(
                                 padding: pw.EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 5),
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  (transaction['balance'] as num?)
                                          ?.toStringAsFixed(2) ??
                                      '-',
                                  style: const pw.TextStyle(fontSize: 13),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Products column
                    pw.Expanded(
                      flex: 5,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [
                            pw.Container(
                              padding: pw.EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 5),
                              alignment: pw.Alignment.centerLeft,
                              child: pw.Text(
                                'Total',
                                style: const pw.TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Total Debit
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Container(
                              padding: pw.EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 5),
                              alignment: pw.Alignment.center,
                              child: pw.Text(
                                totalDebit.toStringAsFixed(2),
                                style: const pw.TextStyle(
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Total Credit
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Container(
                              padding: pw.EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 5),
                              alignment: pw.Alignment.center,
                              child: pw.Text(
                                totalCredit.toStringAsFixed(2),
                                style: const pw.TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Closing Balance
                    pw.Expanded(
                      flex: 1,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 1, color: PdfColors.black),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Container(
                               padding: pw.EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 5),
                              alignment: pw.Alignment.center,
                              child: pw.Text(
                                _closingBalance.toStringAsFixed(2),
                                style:  pw.TextStyle(fontSize: 13,fontWeight: pw.FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(width: 1, color: PdfColors.black),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(2),
                    1: pw.FlexColumnWidth(1),
                  },
                  children: [
                    _taxRow(
                        'Closing Balance', _closingBalance.toStringAsFixed(2)),
                  ],
                ),
                pw.SizedBox(height:10),
                pw.Container(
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
                    pw.Image(logoImage, width: 180, height: 60),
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
                              top: pw.BorderSide(
                                  width: 1, color: PdfColors.black)),
                        ),
                        child: pw.Center(
                          child: pw.Text(
              'This is a Computer Generated Ledger and Does Not Require Signature.',
              style:  pw.TextStyle(fontSize: 13,fontStyle: pw.FontStyle.italic ),
                          ),
                        ),
                      ),
        ],
      ),
    ),
  
              ],
            ),
          ],
        ),
      );

      // ✅ Show print/save dialog
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name:
            'LedgerAccount_${_selectedLedgerName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (mounted) {
CustomSnackBar.show(
          context,
          message: 'Ledger account ready to print/save',
          type: SnackBarType.info,
        );
      }
    } catch (e) {
      print('Error generating PDF: $e');
      if (mounted) {
        CustomSnackBar.show(
        context,
        message: 'An unkonown error occured! : $e',
        type: SnackBarType.error,
      );
      return;
          }
    }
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

  static pw.TableRow _taxRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style:  pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
        pw.Padding(
           padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style:  pw.TextStyle(fontSize: 14,fontWeight: pw.FontWeight.bold),
          ),
        ),
      ],
    );
  }

// ✅ PDF TABLE HELPERS

  @override
  Widget build(BuildContext context) {
    final totalDebit =
        _transactions.fold<double>(0, (sum, t) => sum + t['debit']);
    final totalCredit =
        _transactions.fold<double>(0, (sum, t) => sum + t['credit']);

    return Scaffold(
      backgroundColor: const Color(0xFFf9fdff),
      appBar: AppBar(
        title: Text(
          'Account Book',
          style: AppWidget.boldTextFieldStyle(),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color.fromARGB(255, 51, 51, 51)),
        actions: [
          if (_selectedLedgerName.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.print, color: Color.fromARGB(255, 83, 83, 83)),
              tooltip: 'Print Ledger Account',
              onPressed: _printLedgerAccount,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildLedgerSearchField(),
                  // ✅ BALANCE SUMMARY CARDS
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        // Opening Balance
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF8DC6FB),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.15),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Opening Balance',
                                  style:
                                      AppWidget.lightTextFieldStyle().copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _openingBalance.toStringAsFixed(2),
                                  style:
                                      AppWidget.headerTextFieldStyle().copyWith(
                                    color: const Color(0xFF1A2D90),
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Closing Balance
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF8DC6FB),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.15),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Closing Balance',
                                  style:
                                      AppWidget.lightTextFieldStyle().copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '₹ ${_closingBalance.toStringAsFixed(2)}',
                                  style:
                                      AppWidget.headerTextFieldStyle().copyWith(
                                    color: _closingBalance >= 0
                                        ? Colors.green
                                        : Color(0xFF1A2D90),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ✅ TRANSACTIONS TABLE
                  // ✅ COMPLETE TRANSACTIONS TABLE
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF8DC6FB),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.15),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // ✅ TABLE HEADER
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: const BoxDecoration(
                            color: Color.fromARGB(255, 96, 96, 96),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(12),
                              topRight: Radius.circular(12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Date',
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Voucher No',
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  'Particulars',
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Debit',
                                  textAlign: TextAlign.right,
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Credit',
                                  textAlign: TextAlign.right,
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Balance',
                                  textAlign: TextAlign.right,
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ✅ TABLE BODY
                        _transactions.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.receipt_long_outlined,
                                      size: 64,
                                      color: Colors.grey[300],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No transactions found',
                                      style: AppWidget.lightTextFieldStyle()
                                          .copyWith(
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _transactions.length,
                                itemBuilder: (context, index) {
                                  final transaction = _transactions[index];

                                  // ✅ SAFE TYPE CASTING WITH NULL CHECKS
                                  final date =
                                      transaction['date']?.toString() ?? 'N/A';
                                  final voucherNo =
                                      transaction['voucherNo']?.toString() ??
                                          'N/A';
                                  final description =
                                      transaction['description']?.toString() ??
                                          '-';
                                  final voucherType =
                                      transaction['voucherType']?.toString() ??
                                          '';
                                  final debit = (transaction['debit'] as num?)
                                          ?.toDouble() ??
                                      0.0;
                                  final credit = (transaction['credit'] as num?)
                                          ?.toDouble() ??
                                      0.0;
                                  final balance =
                                      (transaction['balance'] as num?)
                                              ?.toDouble() ??
                                          0.0;
                                  final isNegative = balance < 0;

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: index.isEven
                                          ? Colors.white
                                          : const Color(0xFFF9FDFF),
                                      border: Border(
                                        bottom: BorderSide(
                                          color: const Color.fromARGB(
                                                  255, 73, 73, 73)
                                              .withOpacity(1),
                                          width: 0.5,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        // Date
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            date,
                                            style:
                                                AppWidget.lightTextFieldStyle()
                                                    .copyWith(fontSize: 15),
                                          ),
                                        ),
                                        // Voucher No
                                        // ✅ FIXED: Voucher No Column - No nested Expanded
                                        Expanded(
                                          flex: 2,
                                          child: GestureDetector(
                       onTap: () {
                                              print(
                                                  '📱 Voucher tapped: $voucherNo');

                                              final pdfUrl =
                                                  transaction['pdfUrl']
                                                          ?.toString() ??
                                                      '';
                                              final voucherType =
                                                  transaction['voucherType']
                                                          ?.toString() ??
                                                      'Sales';
                                              final docId = transaction['docId']
                                                      ?.toString() ??
                                                  '';

                                              print('🔗 PDF URL: $pdfUrl');
                                              print('📄 Doc ID: $docId');
                                              print(
                                                  '📋 Voucher Type: $voucherType');
                                              print(
                                                  '🔧 onOpenPdf is null? ${widget.onOpenPdf == null}');

                                              if (pdfUrl.isNotEmpty) {
                                            
                                                
                                                  // Fallback: Navigate directly to PDF viewer
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          PdfViewScreen(
                                                        pdfUrl: pdfUrl,
                                                        title:
                                                            'Voucher #$voucherNo',
                                                        docId: docId,
                                                      ),
                                                    ),
                                                  );
                                                }
                                             
                                            }, child: Padding(
                                              // ✅ Use Padding instead of Expanded
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 2),
                                              child: Column(
                                                mainAxisSize: MainAxisSize
                                                    .min, // ✅ min size to prevent overflow
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  // Voucher Number with PDF indicator
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        // ✅ Flexible instead of Expanded
                                                        child: Text(
                                                          voucherNo,
                                                          style: AppWidget
                                                                  .lightTextFieldStyle()
                                                              .copyWith(
                                                            fontSize: 15,
                                                            color: const Color(
                                                                0xFF1A2D90),
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            decoration: (transaction['pdfUrl']
                                                                            ?.toString() ??
                                                                        '')
                                                                    .isNotEmpty
                                                                ? TextDecoration
                                                                    .underline
                                                                : null,
                                                          ),
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  // Voucher Type
                                                  if (voucherType.isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 2),
                                                      child: Text(
                                                        voucherType,
                                                        style: AppWidget
                                                                .lightTextFieldStyle()
                                                            .copyWith(
                                                          fontSize: 10,
                                                          color:
                                                              Colors.grey[600],
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),

                                        // Particulars
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            description,
                                            style:
                                                AppWidget.lightTextFieldStyle()
                                                    .copyWith(fontSize: 13),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        // Debit
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            debit > 0
                                                ? '₹ ${debit.toStringAsFixed(2)}'
                                                : '-',
                                            textAlign: TextAlign.right,
                                            style:
                                                AppWidget.lightTextFieldStyle()
                                                    .copyWith(
                                              fontSize: 15,
                                              color: debit > 0
                                                  ? const Color.fromARGB(
                                                      255, 69, 69, 69)
                                                  : Colors.grey[400],
                                              fontWeight: debit > 0
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                        // Credit
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            credit > 0
                                                ? '₹ ${credit.toStringAsFixed(2)}'
                                                : '-',
                                            textAlign: TextAlign.right,
                                            style:
                                                AppWidget.lightTextFieldStyle()
                                                    .copyWith(
                                              fontSize: 15,
                                              color: credit > 0
                                                  ? Colors.green[700]
                                                  : Colors.grey[400],
                                              fontWeight: credit > 0
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                        // Balance
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            '₹ ${balance.toStringAsFixed(2)}',
                                            textAlign: TextAlign.right,
                                            style:
                                                AppWidget.boldTextFieldStyle()
                                                    .copyWith(
                                              fontSize: 15,
                                              color: isNegative
                                                  ? Colors.red[700]
                                                  : const Color(0xFF1A2D90),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),

                        // ✅ SUMMARY FOOTER
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEBF5FB),
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 7,
                                child: Text(
                                  'Total',
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: const Color(0xFF1A2D90),
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '₹ ${_closingBalance.toStringAsFixed(2)}',
                                  textAlign: TextAlign.right,
                                  style:
                                      AppWidget.boldTextFieldStyle().copyWith(
                                    color: _closingBalance >= 0
                                        ? const Color(0xFF1A2D90)
                                        : Colors.red[700],
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
