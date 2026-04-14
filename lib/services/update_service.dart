import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class UpdateService {
  // Replace with your GitHub repo owner and name
  static const String githubOwner = 'YOUR_GITHUB_USERNAME';
  static const String githubRepo = 'e-akshar';
  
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
        final latestVersion = json['tag_name']?.replaceFirst('v', '') ?? '';
        
        if (latestVersion.isEmpty) return null;

        final currentVersion = await _getCurrentAppVersion();

        if (_isNewerVersion(latestVersion, currentVersion)) {
          // Find the correct asset for current platform
          final downloadUrl = _getDownloadUrl(json)
          if (downloadUrl == null) return null;

          return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            downloadUrl: downloadUrl,
            releaseNotes: json['body'] ?? 'New version available',
          );
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('Update check failed: $e');
      return null;
    }
  }

  /// Gets the current app version from package info
  static Future<String> _getCurrentAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e) {
      if (kDebugMode) print('Failed to get package info: $e');
      return '0.0.0';
    }
  }

  /// Compares version strings (e.g., "2.1.11" vs "2.1.12")
  static bool _isNewerVersion(String latest, String current) {
    try {
      final latestParts = latest.split('.').map(int.parse).toList();
      final currentParts = current.split('.').map(int.parse).toList();

      for (int i = 0; i < 3; i++) {
        final latestPart = i < latestParts.length ? latestParts[i] : 0;
        final currentPart = i < currentParts.length ? currentParts[i] : 0;

        if (latestPart > currentPart) return true;
        if (latestPart < currentPart) return false;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Extracts the correct download URL based on platform
  static String? _getDownloadUrl(Map<String, dynamic> releaseJson) {
    try {
      final assets = releaseJson['assets'] as List<dynamic>?;
      if (assets == null || assets.isEmpty) return null;

      String assetName = '';
      if (Platform.isAndroid) {
        // Look for APK file
        assetName =
            assets.firstWhere((a) => a['name'].toString().endsWith('.apk'))['browser_download_url'];
      } else if (Platform.isWindows) {
        // Look for EXE file
        assetName =
            assets.firstWhere((a) => a['name'].toString().endsWith('.exe'))['browser_download_url'];
      }

      return assetName;
    } catch (e) {
      if (kDebugMode) print('Failed to extract download URL: $e');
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
