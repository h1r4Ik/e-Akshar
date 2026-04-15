import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class UpdateService {
  // Replace with your GitHub repo owner and name
  static const String githubOwner = 'hardikm1410';
  static const String githubRepo = 'e-Akshar';

  // GitHub API endpoint for latest release
  static const String _githubApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  /// Fetches the latest release info from GitHub
  /// Returns null if no update is available or an error occurs
  static Future<UpdateInfo?> checkForUpdates() async {
    try {
      final response = await http
          .get(Uri.parse(_githubApiUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final tagName = json['tag_name'] ?? '';
        final latestVersion =
            tagName.replaceFirst('v', '').replaceFirst('V', '');

        debugPrint('🔍 GitHub tag_name: "$tagName"');
        debugPrint('🔍 Parsed latest version: "$latestVersion"');
        debugPrint('📊 Full release data: tag=$tagName, isDraft=${json['draft']}, isPrerelease=${json['prerelease']}');

        if (latestVersion.isEmpty) {
          debugPrint('⚠️ Latest version is empty!');
          return null;
        }

        final currentVersion = await _getCurrentAppVersion();
        debugPrint('🔍 Current app version: "$currentVersion"');
        debugPrint('📊 Version comparison: GitHub="$latestVersion" vs App="$currentVersion"');

        final isNewer = _isNewerVersion(latestVersion, currentVersion);
        debugPrint('🔍 Is newer? $isNewer');

        if (isNewer) {
          // Find the correct asset for current platform
          final downloadUrl = _getDownloadUrl(json);
          if (downloadUrl == null) {
            debugPrint('⚠️ No download URL found for platform');
            return null;
          }

          debugPrint('✅ Update available: $latestVersion > $currentVersion');
          return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            downloadUrl: downloadUrl,
            releaseNotes: json['body'] ?? 'New version available',
          );
        } else {
          debugPrint('ℹ️ No update needed: $latestVersion <= $currentVersion');
        }
      } else {
        debugPrint('⚠️ GitHub API error: ${response.statusCode}');
      }
      return null;
    } catch (e) {
      debugPrint('❌ Update check failed: $e');
      if (kDebugMode) print('Failed to get package info: $e');

    }
    return null;
  }

  /// Compares version strings (e.g., "2.1.11" vs "2.1.12")
  static bool _isNewerVersion(String latest, String current) {
    try {
      // Clean versions - remove any leading 'v' or 'V'
      final cleanLatest = latest.replaceFirst(RegExp(r'^[vV]'), '').trim();
      final cleanCurrent = current.replaceFirst(RegExp(r'^[vV]'), '').trim();

      debugPrint('📊 Version strings: latest="$cleanLatest" current="$cleanCurrent"');

      // Split by dots and parse
      final latestParts = cleanLatest.split('.').map((p) {
        try {
          return int.parse(p.trim());
        } catch (e) {
          debugPrint('⚠️ Failed to parse latest part "$p": $e');
          return 0;
        }
      }).toList();
      
      final currentParts = cleanCurrent.split('.').map((p) {
        try {
          return int.parse(p.trim());
        } catch (e) {
          debugPrint('⚠️ Failed to parse current part "$p": $e');
          return 0;
        }
      }).toList();

      debugPrint('📊 Latest parts: $latestParts');
      debugPrint('📊 Current parts: $currentParts');

      // Pad with zeros if needed
<<<<<<< HEAD
      while (latestParts.length < 3) latestParts.add(0);
      while (currentParts.length < 3) currentParts.add(0);
=======
      while (latestParts.length < 3) {
        latestParts.add(0);
      }
      while (currentParts.length < 3) {
        currentParts.add(0);
      }
>>>>>>> c61c76805b0c9d23747d9f81005d57e99c83472a

      for (int i = 0; i < 3; i++) {
        final latestPart = latestParts[i];
        final currentPart = currentParts[i];

        debugPrint('  Position $i: latest=$latestPart vs current=$currentPart');

        if (latestPart > currentPart) {
          debugPrint(
              '✅ Latest is newer at position $i: $latestPart > $currentPart');
          return true;
        }
        if (latestPart < currentPart) {
          debugPrint(
              'ℹ️ Current is newer at position $i: $latestPart < $currentPart');
          return false;
        }
      }
      debugPrint('ℹ️ Versions are equal');
      return false;
    } catch (e) {
      debugPrint('❌ Version comparison error: $e');
      return false;
    }
  }

  /// Extracts the correct download URL based on platform
  static String? _getDownloadUrl(Map<String, dynamic> releaseJson) {
    try {
      final assets = releaseJson['assets'] as List<dynamic>?;
      if (assets == null || assets.isEmpty) {
        debugPrint('⚠️ No assets found in release');
        return null;
      }

      debugPrint('📦 Found ${assets.length} assets:');
      for (var asset in assets) {
        debugPrint('  - ${asset['name']}');
      }

      String? downloadUrl;
      if (Platform.isAndroid) {
        debugPrint('🤖 Looking for APK file...');
        try {
          final apkAsset = assets.firstWhere(
              (a) => a['name'].toString().toLowerCase().endsWith('.apk'));
          downloadUrl = apkAsset['browser_download_url'];
          debugPrint('✅ Found APK: ${apkAsset['name']}');
        } catch (e) {
          debugPrint('⚠️ No APK found: $e');
        }
      } else if (Platform.isWindows) {
        debugPrint('🪟 Looking for EXE file...');
        try {
          final exeAsset = assets.firstWhere(
              (a) => a['name'].toString().toLowerCase().endsWith('.exe'));
          downloadUrl = exeAsset['browser_download_url'];
          debugPrint('✅ Found EXE: ${exeAsset['name']}');
        } catch (e) {
          debugPrint('⚠️ No EXE found: $e');
        }
      } else {
        debugPrint('⚠️ Unsupported platform: ${Platform.operatingSystem}');
      }

      return downloadUrl;
    } catch (e) {
      debugPrint('❌ Failed to extract download URL: $e');
      return null;
    }
  }

  /// Downloads the file with progress callback
  static Future<String?> downloadUpdate(
    String downloadUrl,
    Function(int received, int total) onProgress,
  ) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fileName = downloadUrl.split('/').last;
      final filePath = '${dir.path}/$fileName';
      final file = File(filePath);

      final request = http.Request('GET', Uri.parse(downloadUrl));
      final response = await http.Client().send(request);

      final contentLength = response.contentLength ?? 0;
      var received = 0;

      final sink = file.openWrite();

      await response.stream.listen(
        (chunk) {
          received += chunk.length;
          onProgress(received, contentLength);
          sink.add(chunk);
        },
      ).asFuture();

      await sink.close();
      return filePath;
    } catch (e) {
      if (kDebugMode) print('Download failed: $e');
      return null;
    }
  }

  /// Installs the downloaded update
  /// - Android: Opens the APK with the system installer
  /// - Windows: Launches the EXE (user must close the app first)
  static Future<void> installUpdate(String filePath) async {
    try {
      if (Platform.isAndroid) {
        await OpenFile.open(filePath);
      } else if (Platform.isWindows) {
        // Launch the EXE
        await Process.run(filePath, []);
      }
    } catch (e) {
      if (kDebugMode) print('Install failed: $e');
      rethrow;
    }
  }

  /// Gets the current app version from package info
  static Future<String> _getCurrentAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e) {
      debugPrint('❌ Failed to get app version: $e');
      return '0.0.0';
    }
  }
}

class UpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String downloadUrl;
  final String releaseNotes;

  UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseNotes,
  });
}
