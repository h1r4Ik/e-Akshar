import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/main.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:e_akshar/services/connectivity_service.dart';

class UpdateService {
  // Global download state notifiers
  static final ValueNotifier<bool> isDownloading = ValueNotifier<bool>(false);
  static final ValueNotifier<double> downloadProgress = ValueNotifier<double>(0.0);
  static final ValueNotifier<String?> downloadStatus = ValueNotifier<String?>(null);
  static String? downloadedFilePath;
  static UpdateInfo? currentUpdateInfo;

  static int _lastReportedPercent = -1;

  /// Starts downloading the update in the background and displays system status notifications
  static Future<void> startUpdateInBackground(UpdateInfo updateInfo) async {
    if (isDownloading.value) {
      debugPrint('Update download is already running in background.');
      return;
    }

    isDownloading.value = true;
    downloadProgress.value = 0.0;
    downloadStatus.value = 'Starting download...';
    currentUpdateInfo = updateInfo;
    _lastReportedPercent = -1;

    // Trigger initial notification
    await AppNotificationService.instance.showUpdateProgressNotification(
      percent: 0,
      version: updateInfo.latestVersion,
    );

    try {
      final filePath = await downloadUpdate(
        updateInfo.downloadUrl,
        (received, total) {
          final progress = total > 0 ? (received / total) : 0.0;
          final percent = (progress * 100).clamp(0, 100).toInt();

          downloadProgress.value = progress;
          downloadStatus.value = 'Downloading update... $percent%';

          if (percent != _lastReportedPercent) {
            _lastReportedPercent = percent;
            AppNotificationService.instance.showUpdateProgressNotification(
              percent: percent,
              version: updateInfo.latestVersion,
              received: received,
              total: total,
            );
          }
        },
      );

      if (filePath == null) {
        throw Exception('Downloaded file path is null.');
      }

      downloadedFilePath = filePath;
      downloadProgress.value = 1.0;
      downloadStatus.value = 'Download complete!';
      isDownloading.value = false;

      // Show completed system notification
      await AppNotificationService.instance.showUpdateCompletedNotification(
        version: updateInfo.latestVersion,
        filePath: filePath,
      );

      // Trigger installation
      await installUpdate(filePath);
    } catch (e) {
      debugPrint('Background update download failed: $e');
      isDownloading.value = false;
      downloadProgress.value = 0.0;
      downloadStatus.value = 'Download failed';
      await AppNotificationService.instance.showUpdateFailedNotification(
        version: updateInfo.latestVersion,
      );
    }
  }

  // Replace with your GitHub repo owner and name
  static const String githubOwner = 'hardikm1410';
  static const String githubRepo = 'e-Akshar';

  // IMPORTANT: GitHub Personal Access Token loaded from .env file
  // Generate one at: https://github.com/settings/tokens
  // Scopes needed: repo (full control of private repositories)
  static String get githubToken {
    final token = envVars['UPDATE_API'] ?? '';
    if (token.isEmpty) {
      debugPrint('WARNING: UPDATE_API token not found in .env file');
    }
    return token;
  }

  // GitHub API endpoint for latest release
  static const String _githubApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  // Public Gist fallback URL (Raw JSON endpoint) for unauthenticated / token-expired clients
  // IMPORTANT: You must create a public Gist on GitHub with the file 'version.json'.
  // After creating it, click 'Raw' and copy the URL here. It must include the Gist ID.
  // Example: https://gist.githubusercontent.com/hardikm1410/<GIST_ID>/raw/version.json
  static const String _fallbackGistUrl = 'https://gist.githubusercontent.com/hardikm1410/db11e45e3eddb3036dc68c135dbf39de/raw/57fda63d99e40ec0d920e60ad356ad4fb0752cd3/version.json';

  /// Fetches the latest release info from GitHub
  /// Returns null if no update is available or an error occurs
  static Future<UpdateInfo?> checkForUpdates() async {
    try {
      final token = githubToken;
      final headers = <String, String>{
        'Accept': 'application/vnd.github.v3+json',
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
      };

      if (token.isNotEmpty) {
        headers['Authorization'] = 'token $token';
        debugPrint('🔐 GitHub token present');
      } else {
        debugPrint('ℹ️ No GitHub token found - performing unauthenticated public update check');
      }

      final urlWithCacheBust =
          Uri.parse('$_githubApiUrl?t=${DateTime.now().millisecondsSinceEpoch}');
      debugPrint('🌐 Checking URL: $urlWithCacheBust');

      final response = await http
          .get(urlWithCacheBust, headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final tagName = json['tag_name'] ?? '';
        final latestVersion =
            tagName.replaceFirst('v', '').replaceFirst('V', '');

        debugPrint('🔍 GitHub tag_name: "$tagName"');
        debugPrint('🔍 Parsed latest version: "$latestVersion"');

        if (latestVersion.isEmpty) {
          debugPrint('⚠️ Latest version is empty!');
          return null;
        }

        final currentVersion = await _getCurrentAppVersion();
        debugPrint('🔍 Current app version: "$currentVersion"');

        final isNewer = _isNewerVersion(latestVersion, currentVersion);
        debugPrint('🔍 Is newer? $isNewer');

        if (isNewer) {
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
      } else if (response.statusCode == 401 || response.statusCode == 404) {
        debugPrint('⚠️ Primary GitHub API failed (${response.statusCode}). Attempting public Gist fallback...');
        return await _checkGistFallback();
      } else {
        debugPrint('⚠️ GitHub API error: ${response.statusCode}');
        return await _checkGistFallback();
      }
      return null;
    } catch (e) {
      debugPrint('❌ Primary update check failed: $e. Attempting public Gist fallback...');
      return await _checkGistFallback();
    }
  }

  /// Fallback update check using public raw Gist JSON
  static Future<UpdateInfo?> _checkGistFallback() async {
    try {
      final url = Uri.parse('$_fallbackGistUrl?t=${DateTime.now().millisecondsSinceEpoch}');
      debugPrint('🌐 Checking Fallback Gist URL: $url');

      final response = await http.get(url, headers: {
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final latestVersion = (json['version'] ?? '')
            .toString()
            .replaceFirst('v', '')
            .replaceFirst('V', '')
            .trim();

        if (latestVersion.isEmpty) return null;

        final currentVersion = await _getCurrentAppVersion();
        final isNewer = _isNewerVersion(latestVersion, currentVersion);

        if (isNewer) {
          final downloadUrl = Platform.isWindows
              ? json['windows_url']?.toString()
              : json['android_url']?.toString();

          if (downloadUrl == null || downloadUrl.isEmpty) {
            debugPrint('⚠️ Fallback Gist missing download URL for current platform');
            return null;
          }

          debugPrint('✅ Update available via Gist: $latestVersion > $currentVersion');
          return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            downloadUrl: downloadUrl,
            releaseNotes: json['release_notes'] ?? 'New version available',
          );
        }
      } else {
        debugPrint('❌ Fallback Gist request failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Fallback Gist update check failed: $e');
    }
    return null;
  }

  /// Compares version strings (e.g., "2.1.11" vs "2.1.12")
  static bool _isNewerVersion(String latest, String current) {
    try {
      // Clean versions - remove any leading 'v' or 'V' and strip build numbers (+222)
      final cleanLatest = latest
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first
          .trim();
      final cleanCurrent = current
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first
          .trim();

      debugPrint(
          'Version strings: latest="$cleanLatest" current="$cleanCurrent"');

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

      debugPrint('Latest parts: $latestParts');
      debugPrint('Current parts: $currentParts');

      // Pad with zeros if needed
      while (latestParts.length < 3) {
        latestParts.add(0);
      }
      while (currentParts.length < 3) {
        currentParts.add(0);
      }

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
        debugPrint('No assets found in release');
        return null;
      }

      debugPrint('Found ${assets.length} assets:');
      for (var asset in assets) {
        debugPrint('  - ${asset['name']}');
      }

      dynamic matchedAsset;
      if (Platform.isAndroid) {
        debugPrint('Looking for Android APK...');
        try {
          matchedAsset = assets.firstWhere(
              (a) => a['name'].toString().toLowerCase().endsWith('.apk'));
          debugPrint('✅ Found APK: ${matchedAsset['name']} (asset_id=${matchedAsset['id']})');
        } catch (e) {
          debugPrint(
              '⚠️ No APK found. Available assets: ${assets.map((a) => a['name']).toList()}');
        }
      } else if (Platform.isWindows) {
        debugPrint('Looking for Windows installer (ZIP or EXE)...');
        try {
          matchedAsset = assets.firstWhere((a) {
            final name = a['name'].toString().toLowerCase();
            return name.endsWith('.exe') ||
                name.endsWith('.zip') ||
                name.contains('windows') ||
                name.contains('setup');
          });
          debugPrint('✅ Found Windows asset: ${matchedAsset['name']} (asset_id=${matchedAsset['id']})');
        } catch (e) {
          debugPrint(
              '⚠️ No Windows ZIP or EXE found. Available assets: ${assets.map((a) => a['name']).toList()}');
        }
      } else {
        debugPrint('⚠️ Unsupported platform: ${Platform.operatingSystem}');
      }

      if (matchedAsset == null) return null;

      final token = githubToken;
      // For private repositories (where token is present), we MUST use GitHub API asset URL ('url')
      // because browser_download_url requires a logged-in browser session and returns 404 for unauthenticated requests.
      final String downloadUrl;
      if (token.isNotEmpty && matchedAsset['url'] != null) {
        downloadUrl = matchedAsset['url'].toString();
      } else {
        downloadUrl = matchedAsset['browser_download_url']?.toString() ??
            matchedAsset['url']?.toString() ??
            '';
      }
      debugPrint('🔗Selected Download URL: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('❌ Failed to extract download URL: $e');
      return null;
    }
  }

  /// Downloads the file with progress callback, automatic network drop recovery & range resume
  static Future<String?> downloadUpdate(
    String downloadUrl,
    Function(int received, int total) onProgress, {
    String? fallbackUrl,
    int maxNetworkRetries = 10,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final fileName = downloadUrl.split('/').last;
    final filePath = '${dir.path}/$fileName';
    final file = File(filePath);

    int attempt = 0;
    int knownTotalBytes = 0;

    while (attempt < maxNetworkRetries) {
      attempt++;
      http.Client? client;
      try {
        final isApiUrl = downloadUrl.contains('api.github.com');
        final existingBytes = await file.exists() ? await file.length() : 0;

        final request = http.Request('GET', Uri.parse(downloadUrl))
          ..followRedirects = !isApiUrl;

        final token = githubToken;
        if (isApiUrl && token.isNotEmpty) {
          request.headers['Authorization'] = 'token $token';
          request.headers['Accept'] = 'application/octet-stream';
          request.headers['X-GitHub-Api-Version'] = '2022-11-28';
        }

        if (existingBytes > 0 && !isApiUrl) {
          request.headers['Range'] = 'bytes=$existingBytes-';
          debugPrint(
              '🔄 Resuming download from byte $existingBytes (Attempt $attempt/$maxNetworkRetries)...');
        }

        client = http.Client();
        var response = await client.send(request);

        // Handle redirect manually for API URLs to avoid leaking Authorization header to AWS S3
        if (isApiUrl && response.statusCode >= 300 && response.statusCode < 400) {
          final redirectUrl = response.headers['location'];
          if (redirectUrl != null) {
            debugPrint('🔄 Manual redirect to S3 URL: $redirectUrl');
            final redirectRequest = http.Request('GET', Uri.parse(redirectUrl))
              ..followRedirects = true;

            if (existingBytes > 0) {
              redirectRequest.headers['Range'] = 'bytes=$existingBytes-';
            }

            response = await client.send(redirectRequest);
          }
        }

        final isPartial = response.statusCode == 206;
        final isSuccess = response.statusCode == 200 || isPartial;

        if (!isSuccess) {
          if (fallbackUrl != null && fallbackUrl != downloadUrl) {
            debugPrint(
                '⚠️ Download failed with HTTP ${response.statusCode}. Retrying with fallback URL: $fallbackUrl');
            client.close();
            return downloadUpdate(fallbackUrl, onProgress,
                maxNetworkRetries: maxNetworkRetries);
          }
          throw Exception(
              'Download failed with HTTP ${response.statusCode} for $downloadUrl');
        }

        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('application/json') ||
            contentType.contains('text/html')) {
          throw Exception('Unexpected content type for update file: $contentType');
        }

        final responseLength = response.contentLength ?? 0;
        if (isPartial) {
          knownTotalBytes = existingBytes + responseLength;
        } else {
          knownTotalBytes = responseLength;
        }

        final startOffset = isPartial ? existingBytes : 0;
        var currentBytes = startOffset;

        final sink =
            file.openWrite(mode: isPartial ? FileMode.append : FileMode.write);

        await response.stream.listen(
          (chunk) {
            currentBytes += chunk.length;
            onProgress(currentBytes, knownTotalBytes);
            sink.add(chunk);
          },
        ).asFuture();

        await sink.close();
        client.close();

        final fileSize = await file.length();
        if (fileSize < 1024 * 100) {
          throw Exception(
              'Downloaded file is too small to be a valid installer: ${fileSize}B');
        }

        final raf = await file.open(mode: FileMode.read);
        final signature = await raf.read(4);
        await raf.close();

        final isZipContainer = signature.length >= 4 &&
            signature[0] == 0x50 &&
            signature[1] == 0x4B &&
            signature[2] == 0x03 &&
            signature[3] == 0x04;

        final isExeHeader = signature.length >= 2 &&
            signature[0] == 0x4D &&
            signature[1] == 0x5A;

        if (!isZipContainer && !isExeHeader) {
          throw Exception(
              'Downloaded file is not a valid APK, ZIP, or EXE installer');
        }

        debugPrint('✅ Downloaded successfully to: $filePath ($fileSize bytes)');
        return filePath;
      } catch (e) {
        client?.close();
        debugPrint(
            '⚠️ Network glitch/error during download attempt $attempt/$maxNetworkRetries: $e');

        if (attempt >= maxNetworkRetries) {
          if (kDebugMode) print('All $maxNetworkRetries download attempts failed.');
          return null;
        }

        // Network drop waiting window: pause 3s before retry
        debugPrint(
            '⏳ Network drop detected. Pausing 3s waiting window before resuming download...');
        await Future.delayed(const Duration(seconds: 3));

        // If offline, wait for network reconnection
        if (!ConnectivityService.instance.currentStatus) {
          debugPrint('📡 Device is offline. Waiting for network reconnection stream...');
          try {
            await ConnectivityService.instance.connectionStream
                .firstWhere((online) => online)
                .timeout(const Duration(seconds: 45));
            debugPrint('📡 Network reconnected! Resuming update download...');
          } catch (_) {
            debugPrint('⏰ Timeout waiting for network reconnection.');
          }
        }
      }
    }
    return null;
  }

  /// Installs the downloaded update
  /// - Android: Opens the APK with the system installer
  /// - Windows: Launches setup EXE / extracts ZIP, then closes current app
  static Future<void> installUpdate(String filePath) async {
    try {
      if (Platform.isAndroid) {
        debugPrint('📦 Opening Android APK installer: $filePath');

        // Use proper Android intent to trigger package installer
        const platform = MethodChannel('com.example.e_akshar/update');
        try {
          await platform.invokeMethod('installApk', {'path': filePath});
          debugPrint('✅ Native installApk method invoked successfully');
        } on MissingPluginException catch (e) {
          // Fallback: use OpenFile when the native channel is unavailable in the running build.
          debugPrint('⚠️ Method channel missing, using OpenFile fallback: $e');
          final openResult = await OpenFile.open(
            filePath,
            type: 'application/vnd.android.package-archive',
          );
          debugPrint(
              '📄 OpenFile result: type=${openResult.type}, message=${openResult.message}');
          if (openResult.type != ResultType.done) {
            throw Exception(
                'OpenFile failed: ${openResult.type} - ${openResult.message}');
          }
        } catch (e) {
          debugPrint('⚠️ installApk channel error, using OpenFile fallback: $e');
          final openResult = await OpenFile.open(
            filePath,
            type: 'application/vnd.android.package-archive',
          );
          debugPrint(
              '📄 OpenFile result: type=${openResult.type}, message=${openResult.message}');
          if (openResult.type != ResultType.done) {
            throw Exception(
                'OpenFile failed: ${openResult.type} - ${openResult.message}');
          }
        }
      } else if (Platform.isWindows) {
        debugPrint('📦 Processing Windows update from: $filePath');

        if (filePath.toLowerCase().endsWith('.zip')) {
          // Get the Documents folder to extract to
          final documentsDir = await getApplicationDocumentsDirectory();
          final appDataDir = documentsDir.parent;
          final extractDir = '${appDataDir.path}\\e-Akshar-Update';

          debugPrint('📦 Extracting ZIP to: $extractDir');

          // Create extraction directory if it doesn't exist
          await Directory(extractDir).create(recursive: true);

          // Extract ZIP using PowerShell with -Force to overwrite
          final result = await Process.run('powershell', [
            '-Command',
            'Expand-Archive -Path "$filePath" -DestinationPath "$extractDir" -Force'
          ]);

          if (result.exitCode != 0) {
            debugPrint('❌ ZIP extraction failed: ${result.stderr}');
            throw Exception('ZIP extraction failed: ${result.stderr}');
          }

          debugPrint('✅ ZIP extracted successfully');

          // Find the executable in extracted files
          final exeFile = _findExecutableSync(extractDir);
          if (exeFile != null) {
            debugPrint('🚀 Launching new version: $exeFile');

            // Launch the new app
            await Process.run(exeFile, [], runInShell: true);

            // Wait a moment for new app to start
            await Future.delayed(const Duration(seconds: 2));

            // Exit current app to allow replacement
            debugPrint('👋 Closing old app...');
            exit(0);
          } else {
            debugPrint('❌ No executable found');
            throw Exception('Executable not found in extracted files');
          }
        } else {
          // Direct EXE execution (Inno Setup installer)
          debugPrint('🚀 Launching setup EXE installer silently: $filePath');

          try {
            // Launch Inno Setup installer silently in background without wizard popups
            await Process.start(
              filePath,
              ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'],
              runInShell: true,
            );
            debugPrint('✅ Silent installer process started');
          } catch (e) {
            debugPrint('⚠️ Process.start failed, falling back to OpenFile: $e');
            await OpenFile.open(filePath);
          }

          // Give setup installer time to start before closing current app process
          await Future.delayed(const Duration(milliseconds: 1500));
          debugPrint('👋 Closing old app process so installer can replace files silently...');
          exit(0);
        }
      }
    } catch (e) {
      debugPrint('❌ Install error: $e');
      rethrow;
    }
  }

  /// Finds the main executable (.exe) in a directory (synchronously for immediate use)
  static String? _findExecutableSync(String dirPath) {
    try {
      final dir = Directory(dirPath);
      if (!dir.existsSync()) {
        debugPrint('⚠️ Directory does not exist: $dirPath');
        return null;
      }

      // Look for .exe files
      final entities = dir.listSync(recursive: true);
      final exeFiles = <String>[];

      for (var entity in entities) {
        if (entity is File && entity.path.toLowerCase().endsWith('.exe')) {
          exeFiles.add(entity.path);
          debugPrint('  Found EXE: ${entity.path}');
        }
      }

      if (exeFiles.isEmpty) {
        debugPrint('⚠️ No .exe files found in $dirPath');
        return null;
      }

      // Prefer runner.exe
      final mainExe = exeFiles.firstWhere(
        (path) => path.toLowerCase().contains('runner.exe'),
        orElse: () => exeFiles.first,
      );

      debugPrint('✅ Selected executable: $mainExe');
      return mainExe;
    } catch (e) {
      debugPrint('❌ Error finding executable: $e');
      return null;
    }
  }

  /// Finds the main executable (.exe) in a directory recursively
  static Future<String?> _findExecutableInDirectory(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        debugPrint('⚠️ Directory does not exist: $dirPath');
        return null;
      }

      // Look for .exe files in the directory
      final exeFiles = <String>[];

      await for (final entity in dir.list(recursive: true)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.exe')) {
          exeFiles.add(entity.path);
          debugPrint('  Found EXE: ${entity.path}');
        }
      }

      if (exeFiles.isEmpty) {
        debugPrint('⚠️ No .exe files found in $dirPath');
        return null;
      }

      // Prefer the main runner executable
      final mainExe = exeFiles.firstWhere(
        (path) => path.toLowerCase().contains('runner.exe'),
        orElse: () => exeFiles.first,
      );

      debugPrint('✅ Selected executable: $mainExe');
      return mainExe;
    } catch (e) {
      debugPrint('❌ Error finding executable: $e');
      return null;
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
