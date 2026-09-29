import 'package:flutter_test/flutter_test.dart';
import 'package:e_akshar/services/update_service.dart';

void main() {
  group('UpdateInfo & Service tests', () {
    test('UpdateInfo initializes correctly with filename and version info', () {
      final info = UpdateInfo(
        currentVersion: '1.0.0',
        latestVersion: '1.0.1',
        downloadUrl: 'https://example.com/download/app-release.apk',
        fileName: 'app-release.apk',
        releaseNotes: 'Bug fixes and performance improvements.',
      );

      expect(info.currentVersion, equals('1.0.0'));
      expect(info.latestVersion, equals('1.0.1'));
      expect(info.fileName, equals('app-release.apk'));
      expect(info.downloadUrl, contains('.apk'));
    });
  });
}
