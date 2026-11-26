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
      expect(info.channel, equals(UpdateChannel.stable));
    });

    test('preview selection skips stable releases and drafts', () {
      final release = UpdateService.selectPreviewRelease([
        {'tag_name': 'v3.0.0', 'prerelease': false},
        {'tag_name': 'v3.1.0-draft', 'prerelease': true, 'draft': true},
        {'tag_name': 'v3.0.1-rc.1', 'prerelease': true, 'draft': false},
      ]);

      expect(release?['tag_name'], equals('v3.0.1-rc.1'));
    });

    test('preview selection returns null when no prerelease exists', () {
      expect(
        UpdateService.selectPreviewRelease([
          {'tag_name': 'v3.0.0', 'prerelease': false, 'draft': false},
        ]),
        isNull,
      );
    });

    test('preview installer filename does not collide with stable', () {
      expect(
        UpdateService.channelSpecificFileName(
          'app-release.apk',
          UpdateChannel.preview,
        ),
        equals('app-release-preview.apk'),
      );
      expect(
        UpdateService.channelSpecificFileName(
          'app-release.apk',
          UpdateChannel.stable,
        ),
        equals('app-release.apk'),
      );
    });
  });
}
