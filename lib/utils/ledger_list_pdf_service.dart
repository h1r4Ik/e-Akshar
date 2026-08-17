import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class LedgerListPdfService {
  static Future<void> generateAndPrintPdf({
    required List<Map<String, dynamic>> ledgers,
    required String activeGroup,
    required String searchQuery,
    required String accountName,
    required Uint8List? logoBytes,
  }) async {
    final pdf = pw.Document();
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    final dateStr = DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now());

    // Calculate totals
    double totalDebit = 0.0;
    double totalCredit = 0.0;
    for (final ledger in ledgers) {
      final balance = (ledger['closingBalance'] as double?) ?? 0.0;
      if (balance >= 0) {
        totalDebit += balance;
      } else {
        totalCredit += balance.abs();
      }
    }
    final netBalance = totalDebit - totalCredit;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        build: (pw.Context context) {
          return [
            // Title and Metadata
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      accountName,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Account Book Report',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    if (activeGroup.isNotEmpty && activeGroup != 'All')
                    pw.Text(
                      'Group: $activeGroup',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                   
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                     if (logoBytes != null)
                  pw.Container(
                    width: 50,
                    height: 50,
                    child: pw.Image(
                      pw.MemoryImage(logoBytes),
                      fit: pw.BoxFit.contain,
                    ),
                  ),
      
                    pw.Text(
                      'Date: $dateStr',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    if (searchQuery.isNotEmpty)
                    pw.Text(
                      'Search Query: $searchQuery',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                    
                  ],
                ),

                ],
            ),
            pw.Divider(thickness: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 15),

            // Table of Ledgers
            pw.TableHelper.fromTextArray(
              headers: ['S.No.', 'Ledger Name', 'Group', 'City', 'Contact', 'Closing Balance'],
              data: List<List<dynamic>>.generate(
                ledgers.length,
                (index) {
                  final ledger = ledgers[index];
                  final name = ledger['name']?.toString() ?? 'N/A';
                  final group = ledger['parentFolder']?.toString() ?? 'N/A';
                  final city = ledger['city']?.toString() ?? 'N/A';
                  final contact = ledger['contact']?.toString() ?? '';
                  final balance = (ledger['closingBalance'] as double?) ?? 0.0;
                  final formattedBalance = balance == 0.0
                      ? '0.00'
                      : '${formatter.format(balance.abs())} ${balance >= 0 ? "Dr" : "Cr"}';

                  final contactCell = contact.isEmpty
                      ? pw.Text('N/A', style: const pw.TextStyle(fontSize: 9))
                      : pw.UrlLink(
                          destination: 'tel:$contact',
                          child: pw.Text(
                            contact,
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.blue800,
                              decoration: pw.TextDecoration.underline,
                            ),
                          ),
                        );

                  return [
                    '${index + 1}',
                    name,
                    group,
                    city,
                    contactCell,
                    formattedBalance,
                  ];
                },
              ),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue900,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              cellAlignments: {
                0: pw.Alignment.center,
                5: pw.Alignment.centerRight,
              },
              border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
              oddRowDecoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
              ),
            ),
            pw.SizedBox(height: 20),

            // Summary Section
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 250,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 1),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                padding: const pw.EdgeInsets.all(10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Summary',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    _buildSummaryRow('Total Ledgers:', '${ledgers.length}'),
                    _buildSummaryRow('Total Debit:', '${formatter.format(totalDebit)} Dr'),
                    _buildSummaryRow('Total Credit:', '${formatter.format(totalCredit)} Cr'),
                    pw.Divider(thickness: 0.5, color: PdfColors.grey400),
                    _buildSummaryRow(
                      'Net Balance:',
                      '${formatter.format(netBalance.abs())} ${netBalance >= 0 ? "Dr" : "Cr"}',
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Account_Book_Report_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  static pw.Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
