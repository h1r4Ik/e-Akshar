import 'dart:io';

import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfParser {
  /// Parse the given PDF file and return a best-effort map of extracted fields.
  /// Keys: billNo, date, clientName, clientGstin, products (List<Map>)
  static Future<Map<String, dynamic>> parseFile(File file) async {
    final bytes = await file.readAsBytes();
    final PdfDocument document = PdfDocument(inputBytes: bytes);
    try {
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      final raw = extractor.extractText();

      // Normalize whitespace and split into lines
      final normalized = raw.replaceAll('\r', '\n').replaceAll('\n\n', '\n');
      final lines = normalized
          .split(RegExp(r'\n+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      String? billNo;
      String? date;
      String? clientName;
      String? clientGstin;
      final List<Map<String, String>> products = [];

      // Simple regex patterns
      final billNoReg = RegExp(
          r'(?:bill\s*no\.?|invoice\s*no\.?|inv\.?\s*no\.?|invoice|invoice\s*#)[:\s-]*([A-Za-z0-9\-\/ ]+)',
          caseSensitive: false);
      final dateReg = RegExp(r'(\d{1,2}[\-/]\d{1,2}[\-/]\d{2,4})');
      final gstinReg = RegExp(r'([0-9A-Z]{15})');
      final clientLabelReg = RegExp(r'(?:bill to|ship to|sold to|to[:\s-]*)',
          caseSensitive: false);

      // Try to find billNo, date, gstin by scanning lines
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];

        if (date == null) {
          final m = dateReg.firstMatch(l);
          if (m != null) {
            date = m.group(1);
          }
        }

        if (billNo == null) {
          final m = billNoReg.firstMatch(l);
          if (m != null) {
            billNo = m.group(1)?.trim();
          }
        }

        if (clientGstin == null) {
          final m = gstinReg.firstMatch(l.replaceAll(' ', ''));
          if (m != null) {
            clientGstin = m.group(1);
            // Try to get client name from previous non-empty line
            if (i - 1 >= 0) {
              clientName = lines[i - 1];
            }
          }
        }

        // If no GSTIN-based client name found yet, look for labels like 'Bill To' or 'To:'
        if (clientName == null) {
          final lower = l.toLowerCase();
          if (clientLabelReg.hasMatch(lower)) {
            // Try to capture name on same line
            final m2 = RegExp(r'(?:bill to|ship to|sold to)[:\s-]*(.*)',
                    caseSensitive: false)
                .firstMatch(l);
            if (m2 != null && (m2.group(1)?.trim().isNotEmpty ?? false)) {
              clientName = m2.group(1)?.trim();
            } else if (i + 1 < lines.length) {
              // Otherwise, take next line as client name
              clientName = lines[i + 1];
            }
          }
        }
      }

      // If no gstin found, attempt to find a 15-char mixed pattern anywhere
      if (clientGstin == null) {
        for (final l in lines) {
          final m = gstinReg.firstMatch(l.replaceAll(' ', ''));
          if (m != null) {
            clientGstin = m.group(1);
            break;
          }
        }
      }

      // Find a header line that indicates the start of product rows, e.g. "Products", "Items", "Description".
      final headerKeywords = [
        'product',
        'products',
        'item',
        'items',
        'description',
        'particulars'
      ];

      // Footer/stop keywords used to stop scanning the table
      final footerKeywords = [
        'total',
        'g.total',
        'grand',
        'round',
        'sgst',
        'cgst',
        'igst',
        'tax',
        'balance',
        'amount due'
      ];

      // Prepare number and GSTIN regex
      final numberReg = RegExp(r'[0-9]+(?:\.[0-9]{1,2})?');

      // locate header
      int headerIndex = -1;
      for (var i = 0; i < lines.length; i++) {
        final low = lines[i].toLowerCase();
        for (final hk in headerKeywords) {
          if (low.contains(hk)) {
            headerIndex = i;
            break;
          }
        }
        if (headerIndex != -1) break;
      }

      List<String> tableLines;
      if (headerIndex != -1) {
        // collect lines after header until a footer keyword or a blank area
        int end = lines.length;
        for (var j = headerIndex + 1; j < lines.length; j++) {
          final low = lines[j].toLowerCase();
          bool isFooter = false;
          for (final fk in footerKeywords) {
            if (low.contains(fk)) {
              isFooter = true;
              break;
            }
          }
          if (isFooter) {
            end = j;
            break;
          }
        }
        tableLines = lines.sublist(headerIndex + 1, end);
      } else {
        // fallback: scan the whole document
        tableLines = lines;
      }

      // Parse product rows only from tableLines
      for (var idx = 0; idx < tableLines.length; idx++) {
        final l = tableLines[idx];

        if (l.length < 2) continue;
        // Skip obvious GSTIN/date-only lines
        if (gstinReg.hasMatch(l.replaceAll(' ', '')) &&
            l.replaceAll(' ', '').length == 15) {
          continue;
        }
        if (dateReg.hasMatch(l) && l.trim().length <= 10) continue;

        // build multi-line candidates
        final c1 = l;
        final c2 =
            (idx + 1 < tableLines.length) ? ('$l ${tableLines[idx + 1]}') : c1;
        final c3 =
            (idx + 2 < tableLines.length) ? ('$c2 ${tableLines[idx + 2]}') : c2;
        final tryCandidates = [c3, c2, c1];

        bool matched = false;
        int matchedCandidateIndex = -1;

        for (var ci = 0; ci < tryCandidates.length; ci++) {
          final cand = tryCandidates[ci];
          final lowerCand = cand.toLowerCase();

          // skip if contains footer-like keywords
          bool containsFooter = false;
          for (final fk in footerKeywords) {
            if (lowerCand.contains(fk)) {
              containsFooter = true;
              break;
            }
          }
          if (containsFooter) continue;

          final nums =
              numberReg.allMatches(cand).map((m) => m.group(0)!).toList();
          if (nums.length >= 2) {
            final lastNumMatch = RegExp(r'([0-9]+(?:\.[0-9]{1,2})?)(?!.*[0-9])')
                .firstMatch(cand);
            if (lastNumMatch == null) continue;
            final idxNum = lastNumMatch.start;
            final desc = cand.substring(0, idxNum).trim();
            final amount = lastNumMatch.group(1)!;

            // require description to have letters
            if (!RegExp(r'[A-Za-z]').hasMatch(desc)) continue;

            final before = cand.substring(0, idxNum).trim();
            final numsBefore =
                numberReg.allMatches(before).map((m) => m.group(0)!).toList();
            String qty = '';
            String rate = '';
            if (numsBefore.isNotEmpty) {
              qty = numsBefore.last;
              if (numsBefore.length >= 2) {
                rate = numsBefore[numsBefore.length - 2];
              }
            }

            products.add({
              'description': desc,
              'qty': qty,
              'rate': rate,
              'amount': amount,
              'hsn': '',
              'box': '',
            });

            matched = true;
            matchedCandidateIndex = ci;
            break;
          }
        }

        if (matched) {
          if (matchedCandidateIndex == 0) {
            idx += 2;
          } else if (matchedCandidateIndex == 1) idx += 1;
        }
      }

      // Fallback: if first non-numeric line might be client name
      if (clientName == null && lines.isNotEmpty) {
        for (final l in lines.take(10)) {
          if (!RegExp(r'\d').hasMatch(l)) {
            clientName = l;
            break;
          }
        }
      }

      return {
        'billNo': billNo ?? '',
        'date': date ?? '',
        'clientName': clientName ?? '',
        'clientGstin': clientGstin ?? '',
        'products': products,
      };
    } finally {
      document.dispose();
    }
  }
}
