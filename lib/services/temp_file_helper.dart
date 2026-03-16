import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

Future<void> cleanupOldTempPdfs() async {
  try {
    final directory = await getTemporaryDirectory();

    if (!await directory.exists()) return;

    final now = DateTime.now();
    final files = directory.listSync();

    for (final entity in files) {
      if (entity is! File) continue;

      final fileName = p.basename(entity.path).toLowerCase();

      final isOurPdf = (fileName.startsWith('Ledger_') ||
              fileName.startsWith('Voucher_')) || fileName.startsWith('shared_') &&
          fileName.endsWith('.pdf');

      if (!isOurPdf) continue;

      final modified = await entity.lastModified();
      final age = now.difference(modified);

      if (age.inHours >= 24) {
        await entity.delete();
        debugPrint('Deleted old temp PDF: ${entity.path}');
      }
    }
  } catch (e) {
    debugPrint('Temp PDF cleanup failed: $e');
  }
}
