import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/main.dart';
import 'package:e_akshar/services/app_notification_service.dart';

enum UpdateChannel { stable, preview }

extension UpdateChannelLabel on UpdateChannel {
  String get label => this == UpdateChannel.stable ? 'Stable' : 'Preview';
}

class UpdateService {
  // Global download state notifiers
  static final ValueNotifier<bool> isDownloading = ValueNotifier<bool>(false);
  static final ValueNotifier<double> downloadProgress =
      ValueNotifier<double>(0.0);
  static final ValueNotifier<String?> downloadStatus =
      ValueNotifier<String?>(null);
  static String? downloadedFilePath;
  static UpdateInfo? currentUpdateInfo;

  static int _lastReportedPercent = -1;

  /// Checks if a valid update file for the given UpdateInfo is already downloaded on disk
  static Future<String?> getExistingDownloadedFilePath(
      UpdateInfo updateInfo) async {
    try {
        if (downloadedFilePath != null &&
          downloadedFilePath!.split(Platform.pathSeparator).last ==
            updateInfo.fileName &&
          await File(downloadedFilePath!).exists()) {
        final f = File(downloadedFilePath!);
        if (await f.length() >= 1024 * 50) {
          return downloadedFilePath;
        }
      }

      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/${updateInfo.fileName}';
      final file = File(filePath);

      if (await file.exists()) {
        final fileSize = await file.length();
        if (fileSize >= 1024 * 50) {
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

          if (isZipContainer || isExeHeader) {
            debugPrint(
                '✅ Valid existing update file found on disk: $filePath ($fileSize bytes)');
            downloadedFilePath = filePath;
            return filePath;
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error checking existing update file: $e');
    }
    return null;
  }

  /// Starts downloading the update in the background or re-uses an existing download
  static Future<void> startUpdateInBackground(UpdateInfo updateInfo) async {
    if (isDownloading.value) {
      debugPrint('Update download is already running in background.');
      return;
    }

    currentUpdateInfo = updateInfo;

    try {
      // Check if the file was already downloaded completely
      final existingPath = await getExistingDownloadedFilePath(updateInfo);
      if (existingPath != null) {
        debugPrint(
            '⚡ Update file is already downloaded ($existingPath). Proceeding directly to installation...');
        downloadedFilePath = existingPath;
        downloadProgress.value = 1.0;
        downloadStatus.value = 'Download complete!';
        isDownloading.value = false;

        // Show completed notification
        await AppNotificationService.instance.showUpdateCompletedNotification(
          version: updateInfo.latestVersion,
          filePath: existingPath,
        );

        // Trigger installation immediately
        await installUpdate(existingPath);
        return;
      }

      isDownloading.value = true;
      downloadProgress.value = 0.0;
      downloadStatus.value = 'Starting download...';
      _lastReportedPercent = -1;

      // Trigger initial notification
      await AppNotificationService.instance.showUpdateProgressNotification(
        percent: 0,
        version: updateInfo.latestVersion,
      );

      final filePath = await downloadUpdate(
        updateInfo.downloadUrl,
        updateInfo.fileName,
        (received, total) {
          final progress = total > 0
              ? (received / total).clamp(0.0, 1.0)
              : (received / (20 * 1024 * 1024)).clamp(0.01, 0.95);

          final percent = (progress * 100).clamp(0, 100).toInt();

          downloadProgress.value = progress;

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

      // Show completed system notification
      await AppNotificationService.instance.showUpdateCompletedNotification(
        version: updateInfo.latestVersion,
        filePath: filePath,
      );

      // Trigger installation
      await installUpdate(filePath);
    } catch (e) {
      debugPrint('Background update download failed: $e');
      downloadProgress.value = 0.0;
      downloadStatus.value =
          'Download failed: ${e.toString().split('\n').first}';
      await AppNotificationService.instance.showUpdateFailedNotification(
        version: updateInfo.latestVersion,
      );
    } finally {
      isDownloading.value = false;
    }
  }

  // GitHub repo owner and name
  static const String githubOwner = 'hardikm1410';
  static const String githubRepo = 'e-Akshar';

  // GitHub Personal Access Token loaded from .env file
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
  static const String _githubReleasesApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases?per_page=100';

  static const String _updateChannelPreferenceKey = 'updateChannel';

  static Future<UpdateChannel> getUpdateChannel() async {
    final prefs = await SharedPreferences.getInstance();
    return UpdateChannel.values.firstWhere(
      (channel) => channel.name == prefs.getString(_updateChannelPreferenceKey),
      orElse: () => UpdateChannel.stable,
    );
  }

  static Future<void> setUpdateChannel(UpdateChannel channel) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateChannelPreferenceKey, channel.name);
  }

  // Public Gist raw URL for unauthenticated / token-expired / fallback clients
  static const String _fallbackGistUrl =
      'https://gist.githubusercontent.com/hardikm1410/db11e45e3eddb3036dc68c135dbf39de/raw/version.json';

  /// Fetches the latest release info from GitHub with seamless Gist fallback
  static Future<UpdateInfo?> checkForUpdates({UpdateChannel? channel}) async {
    final selectedChannel = channel ?? await getUpdateChannel();
    try {
      final token = githubToken;
      final headers = <String, String>{
        'Accept': 'application/vnd.github.v3+json',
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'User-Agent': 'e-Akshar-App/1.0',
      };

      if (token.isNotEmpty) {
        headers['Authorization'] = 'token $token';
        debugPrint('🔐 GitHub token present');
      } else {
        debugPrint(
            'ℹ️ No GitHub token found - performing unauthenticated update check');
      }

      final releasesUrl = selectedChannel == UpdateChannel.stable
          ? _githubApiUrl
          : _githubReleasesApiUrl;
      final separator = releasesUrl.contains('?') ? '&' : '?';
      final urlWithCacheBust = Uri.parse(
        '$releasesUrl${separator}t=${DateTime.now().millisecondsSinceEpoch}',
      );
      debugPrint('🌐 Checking Primary Update URL: $urlWithCacheBust');

      final response = await http
          .get(urlWithCacheBust, headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final Map<String, dynamic>? json =
            selectedChannel == UpdateChannel.stable
                ? decoded as Map<String, dynamic>
                : selectPreviewRelease(decoded as List<dynamic>);
        if (json == null) return null;
        final tagName = (json['tag_name'] ?? '').toString();
        final latestVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '').trim();

        debugPrint('🔍 GitHub tag_name: "$tagName"');
        debugPrint('🔍 Parsed latest version: "$latestVersion"');

        if (latestVersion.isEmpty) {
          debugPrint('⚠️ Latest version is empty! Falling back to Gist...');
          return selectedChannel == UpdateChannel.stable
              ? await _checkGistFallback()
              : null;
        }

        final currentVersion = await _getCurrentAppVersion();
        debugPrint('🔍 Current app version: "$currentVersion"');

        final isNewer = _isNewerVersion(latestVersion, currentVersion);
        debugPrint('🔍 Is newer? $isNewer');

        if (isNewer) {
          final assetData = _getAssetData(json, selectedChannel);
          if (assetData == null) {
            debugPrint(
                '⚠️ No suitable asset found for platform. Attempting fallback...');
            return selectedChannel == UpdateChannel.stable
                ? await _checkGistFallback()
                : null;
          }

          debugPrint('✅ Update available: $latestVersion > $currentVersion');
          return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            downloadUrl: assetData['downloadUrl']!,
            fileName: assetData['fileName']!,
            releaseNotes: (json['body'] ?? 'New version available').toString(),
            channel: selectedChannel,
          );
        } else {
          debugPrint('ℹ️ App is up to date: $latestVersion <= $currentVersion');
          return null;
        }
      } else {
        debugPrint(
            '⚠️ Primary GitHub API returned status ${response.statusCode}. Executing fallback check...');
        if (selectedChannel == UpdateChannel.preview) {
          throw HttpException(
              'Preview update check failed with HTTP ${response.statusCode}');
        }
        return await _checkGistFallback();
      }
    } catch (e) {
      if (selectedChannel == UpdateChannel.preview) rethrow;
      debugPrint(
          '❌ Primary update check failed ($e). Attempting fallback Gist...');
      return await _checkGistFallback();
    }
  }

  @visibleForTesting
  static Map<String, dynamic>? selectPreviewRelease(List<dynamic> releases) {
    for (final release in releases) {
      if (release is Map<String, dynamic> &&
          release['prerelease'] == true &&
          release['draft'] != true) {
        return release;
      }
    }
    return null;
  }

  /// Fallback update check using public raw Gist JSON
  static Future<UpdateInfo?> _checkGistFallback() async {
    try {
      final url = Uri.parse(
          '$_fallbackGistUrl?t=${DateTime.now().millisecondsSinceEpoch}');
      debugPrint('🌐 Checking Fallback Gist URL: $url');

      final response = await http.get(url, headers: {
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'User-Agent': 'e-Akshar-App/1.0',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final latestVersion = (json['version'] ?? '')
            .toString()
            .replaceFirst(RegExp(r'^[vV]'), '')
            .trim();

        if (latestVersion.isEmpty) return null;

        final currentVersion = await _getCurrentAppVersion();
        final isNewer = _isNewerVersion(latestVersion, currentVersion);

        if (isNewer) {
          final downloadUrl = Platform.isWindows
              ? json['windows_url']?.toString()
              : json['android_url']?.toString();

          if (downloadUrl == null || downloadUrl.isEmpty) {
            debugPrint(
                '⚠️ Fallback Gist missing download URL for current platform');
            return null;
          }

          final defaultFileName =
              Platform.isWindows ? 'e_akshar_setup.exe' : 'app-release.apk';
          final fileName = (Platform.isWindows
                      ? json['windows_filename']
                      : json['android_filename'])
                  ?.toString() ??
              defaultFileName;

          debugPrint(
              '✅ Update available via Gist: $latestVersion > $currentVersion');
          return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            downloadUrl: downloadUrl,
            fileName: fileName,
            releaseNotes:
                (json['release_notes'] ?? 'New version available').toString(),
            channel: UpdateChannel.stable,
          );
        }
      } else {
        debugPrint(
            '❌ Fallback Gist request failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Fallback Gist update check failed: $e');
    }
    return null;
  }

  /// Compares semantic version strings (e.g., "2.1.11" vs "2.1.12")
  static bool _isNewerVersion(String latest, String current) {
    try {
      final cleanLatest = latest
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first
          .split('-')
          .first
          .trim();
      final cleanCurrent = current
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first
          .split('-')
          .first
          .trim();

      debugPrint(
          'Version strings: latest="$cleanLatest" current="$cleanCurrent"');

      final latestParts = cleanLatest.split('.').map((p) {
        return int.tryParse(p.trim()) ?? 0;
      }).toList();

      final currentParts = cleanCurrent.split('.').map((p) {
        return int.tryParse(p.trim()) ?? 0;
      }).toList();

      final maxLength = latestParts.length > currentParts.length
          ? latestParts.length
          : currentParts.length;

      while (latestParts.length < maxLength) {
        latestParts.add(0);
      }
      while (currentParts.length < maxLength) {
        currentParts.add(0);
      }

      for (int i = 0; i < maxLength; i++) {
        final latestPart = latestParts[i];
        final currentPart = currentParts[i];

        if (latestPart > currentPart) {
          return true;
        }
        if (latestPart < currentPart) {
          return false;
        }
      }
      return false;
    } catch (e) {
      debugPrint('❌ Version comparison error: $e');
      return false;
    }
  }

  /// Extracts download URL and preserved filename for the current platform
  static Map<String, String>? _getAssetData(
      Map<String, dynamic> releaseJson, UpdateChannel channel) {
    try {
      final assets = releaseJson['assets'] as List<dynamic>?;
      if (assets == null || assets.isEmpty) {
        debugPrint('⚠️ No assets found in release payload');
        return null;
      }

      dynamic matchedAsset;
      if (Platform.isAndroid) {
        try {
          matchedAsset = assets.firstWhere(
              (a) => a['name'].toString().toLowerCase().endsWith('.apk'));
        } catch (_) {
          debugPrint('⚠️ No .apk asset found in GitHub release');
        }
      } else if (Platform.isWindows) {
        try {
          matchedAsset = assets.firstWhere((a) {
            final name = a['name'].toString().toLowerCase();
            return name.endsWith('.exe') ||
                name.endsWith('.zip') ||
                name.contains('setup') ||
                name.contains('windows');
          });
        } catch (_) {
          debugPrint('⚠️ No Windows .exe/.zip asset found in GitHub release');
        }
      }

      if (matchedAsset == null) return null;

      final originalName = matchedAsset['name']?.toString() ?? '';
      final token = githubToken;

      final String downloadUrl;
      if (token.isNotEmpty && matchedAsset['url'] != null) {
        downloadUrl = matchedAsset['url'].toString();
      } else {
        downloadUrl = matchedAsset['browser_download_url']?.toString() ??
            matchedAsset['url']?.toString() ??
            '';
      }

      // Ensure proper extension fallback if originalName is missing
      String fileName = originalName;
      if (fileName.isEmpty) {
        fileName =
            Platform.isAndroid ? 'app-release.apk' : 'e_akshar_setup.exe';
      } else {
        if (Platform.isAndroid && !fileName.toLowerCase().endsWith('.apk')) {
          fileName = '$fileName.apk';
        } else if (Platform.isWindows &&
            !fileName.toLowerCase().endsWith('.exe') &&
            !fileName.toLowerCase().endsWith('.zip')) {
          fileName = '$fileName.exe';
        }
      }

      debugPrint('🔗 Selected Download URL: $downloadUrl');
      debugPrint('📄 Target Filename: $fileName');

      return {
        'downloadUrl': downloadUrl,
        'fileName': channelSpecificFileName(fileName, channel),
      };
    } catch (e) {
      debugPrint('❌ Failed to extract asset data: $e');
      return null;
    }
  }

  @visibleForTesting
  static String channelSpecificFileName(String fileName, UpdateChannel channel) {
    if (channel == UpdateChannel.stable) return fileName;
    final extensionIndex = fileName.lastIndexOf('.');
    if (extensionIndex <= 0) return '$fileName-preview';
    return '${fileName.substring(0, extensionIndex)}-preview'
        '${fileName.substring(extensionIndex)}';
  }

  /// Downloads update file with resume support, network drop recovery & extension guarantee
  static Future<String?> downloadUpdate(
    String downloadUrl,
    String targetFileName,
    Function(int received, int total) onProgress, {
    String? fallbackUrl,
    int maxNetworkRetries = 3,
  }) async {
    final dir = await getApplicationDocumentsDirectory();

    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final filePath = '${dir.path}/$targetFileName';
    final file = File(filePath);

    int attempt = 0;

    while (attempt < maxNetworkRetries) {
      attempt++;
      http.Client? client;
      try {
        final isApiUrl = downloadUrl.contains('api.github.com');
        final existingBytes = await file.exists() ? await file.length() : 0;

        final request = http.Request('GET', Uri.parse(downloadUrl))
          ..followRedirects = !isApiUrl;

        request.headers['User-Agent'] = 'e-Akshar-App/1.0';

        final token = githubToken;
        if (isApiUrl && token.isNotEmpty) {
          request.headers['Authorization'] = 'token $token';
          request.headers['Accept'] = 'application/octet-stream';
          request.headers['X-GitHub-Api-Version'] = '2022-11-28';
        } else {
          request.headers['Accept'] = '*/*';
        }

        if (existingBytes > 0 && !isApiUrl) {
          request.headers['Range'] = 'bytes=$existingBytes-';
          debugPrint(
              '🔄 Resuming download from byte $existingBytes (Attempt $attempt/$maxNetworkRetries)...');
        }

        client = http.Client();
        var response = await client.send(request).timeout(
              const Duration(seconds: 15),
              onTimeout: () =>
                  throw TimeoutException('Connection timeout to $downloadUrl'),
            );

        // Handle redirect manually for API URLs to avoid leaking Authorization header to AWS S3
        if (isApiUrl &&
            response.statusCode >= 300 &&
            response.statusCode < 400) {
          final redirectUrl = response.headers['location'];
          if (redirectUrl != null) {
            debugPrint('🔄 Manual redirect to S3 URL: $redirectUrl');
            final redirectRequest = http.Request('GET', Uri.parse(redirectUrl))
              ..followRedirects = true;
            redirectRequest.headers['User-Agent'] = 'e-Akshar-App/1.0';
            redirectRequest.headers['Accept'] = '*/*';

            if (existingBytes > 0) {
              redirectRequest.headers['Range'] = 'bytes=$existingBytes-';
            }

            response = await client.send(redirectRequest).timeout(
                  const Duration(seconds: 15),
                  onTimeout: () => throw TimeoutException(
                      'Connection timeout on redirect S3 URL'),
                );
          }
        }

        final isPartial = response.statusCode == 206;
        final isSuccess = response.statusCode == 200 || isPartial;

        if (!isSuccess) {
          if (fallbackUrl != null && fallbackUrl != downloadUrl) {
            debugPrint(
                '⚠️ Download failed with HTTP ${response.statusCode}. Retrying with fallback URL: $fallbackUrl');
            client.close();
            return downloadUpdate(fallbackUrl, targetFileName, onProgress,
                maxNetworkRetries: maxNetworkRetries);
          }
          throw Exception(
              'Download failed with HTTP ${response.statusCode} for $downloadUrl');
        }

        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('application/json') ||
            contentType.contains('text/html')) {
          throw Exception(
              'Unexpected content type for update file: $contentType');
        }

        int knownTotalBytes = 0;
        final contentLengthHeader = response.headers['content-length'];
        if (contentLengthHeader != null) {
          final parsed = int.tryParse(contentLengthHeader) ?? 0;
          if (parsed > 0) {
            knownTotalBytes = isPartial ? existingBytes + parsed : parsed;
          }
        }
        if (knownTotalBytes == 0 && response.headers['content-range'] != null) {
          final totalStr = response.headers['content-range']!.split('/').last;
          knownTotalBytes = int.tryParse(totalStr) ?? 0;
        }
        if (knownTotalBytes == 0 &&
            response.contentLength != null &&
            response.contentLength! > 0) {
          knownTotalBytes = isPartial
              ? existingBytes + response.contentLength!
              : response.contentLength!;
        }

        final startOffset = isPartial ? existingBytes : 0;
        var currentBytes = startOffset;

        final sink =
            file.openWrite(mode: isPartial ? FileMode.append : FileMode.write);

        final streamWithTimeout = response.stream.timeout(
          const Duration(seconds: 15),
          onTimeout: (EventSink<List<int>> s) {
            s.addError(TimeoutException(
                'Download stream timed out. No data received for 15s.'));
          },
        );

        await streamWithTimeout.listen(
          (chunk) {
            currentBytes += chunk.length;
            final mbReceived =
                (currentBytes / (1024 * 1024)).toStringAsFixed(1);
            if (knownTotalBytes > 0) {
              final mbTotal =
                  (knownTotalBytes / (1024 * 1024)).toStringAsFixed(1);
              downloadStatus.value =
                  'Downloading update... $mbReceived MB / $mbTotal MB';
            } else {
              downloadStatus.value = 'Downloading update... $mbReceived MB';
            }

            onProgress(currentBytes, knownTotalBytes);
            sink.add(chunk);
          },
        ).asFuture();

        await sink.close();
        client.close();

        final fileSize = await file.length();
        if (fileSize < 1024 * 50) {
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
          if (kDebugMode)
            print('All $maxNetworkRetries download attempts failed.');
          return null;
        }

        debugPrint('⏳ Download interrupted. Pausing 2s before retry...');
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    return null;
  }

  /// Installs the downloaded update safely across platforms
  static Future<void> installUpdate(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Update file not found at: $filePath');
      }

      if (Platform.isAndroid) {
        debugPrint('📦 Opening Android package installer: $filePath');

        const platform = MethodChannel('com.example.e_akshar/update');
        try {
          final result = await platform
              .invokeMethod<bool>('installApk', {'path': filePath});
          debugPrint('✅ Native installApk result: $result');
          if (result == false) {
            debugPrint('ℹ️ User prompted for unknown sources permission.');
          }
        } catch (e) {
          debugPrint('⚠️ MethodChannel error, using OpenFile fallback: $e');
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
          final documentsDir = await getApplicationDocumentsDirectory();
          final appDataDir = documentsDir.parent;
          final extractDir = '${appDataDir.path}\\e-Akshar-Update';

          await Directory(extractDir).create(recursive: true);

          final exeFile = _findExecutableSync(extractDir) ??
              '${Directory.current.path}\\e_akshar.exe';

          final tempDir = await getTemporaryDirectory();
          final batPath = '${tempDir.path}\\run_update.bat';
          final batFile = File(batPath);

          final scriptContent = '''
@echo off
timeout /t 2 /nobreak > NUL
powershell -Command "Expand-Archive -Path '$filePath' -DestinationPath '$extractDir' -Force"
if exist "$exeFile" (
  start "" "$exeFile"
)
del "%~f0"
''';
          await batFile.writeAsString(scriptContent);

          debugPrint('🚀 Spawning async script: $batPath');
          await Process.start('cmd.exe', ['/c', batPath], runInShell: true);

          await Future.delayed(const Duration(milliseconds: 500));
          exit(0);
        } else {
          // Direct Inno Setup EXE installation
          debugPrint('🚀 Launching setup EXE installer: $filePath');
          try {
            await Process.start(
              filePath,
              ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'],
              runInShell: true,
            );
            debugPrint('✅ Installer process launched silently.');
          } catch (e) {
            debugPrint('⚠️ Process.start failed, falling back to OpenFile: $e');
            await OpenFile.open(filePath);
          }

          await Future.delayed(const Duration(milliseconds: 1500));
          debugPrint('👋 Exiting old app process to allow file overwrite...');
          exit(0);
        }
      }
    } catch (e) {
      debugPrint('❌ Install error: $e');
      rethrow;
    }
  }

  /// Finds the main executable (.exe) in a directory (synchronously)
  static String? _findExecutableSync(String dirPath) {
    try {
      final dir = Directory(dirPath);
      if (!dir.existsSync()) return null;

      final entities = dir.listSync(recursive: true);
      final exeFiles = <String>[];

      for (var entity in entities) {
        if (entity is File && entity.path.toLowerCase().endsWith('.exe')) {
          exeFiles.add(entity.path);
        }
      }

      if (exeFiles.isEmpty) return null;

      final mainExe = exeFiles.firstWhere(
        (path) =>
            path.toLowerCase().contains('e_akshar.exe') ||
            path.toLowerCase().contains('runner.exe'),
        orElse: () => exeFiles.first,
      );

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
  final String fileName;
  final String releaseNotes;
  final UpdateChannel channel;

  UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.downloadUrl,
    required this.fileName,
    required this.releaseNotes,
    this.channel = UpdateChannel.stable,
  });
}
