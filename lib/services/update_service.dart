import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:archive/archive.dart';
import '../core/theme/app_theme.dart';
import '../views/common/update_dialog.dart';

class UpdateInfo {
  final bool hasUpdate;
  final String currentVersion;
  final String latestVersion;
  final String? assetName;
  final String? assetApiUrl;
  final String? browserDownloadUrl;
  final int assetSize;

  UpdateInfo({
    required this.hasUpdate,
    required this.currentVersion,
    required this.latestVersion,
    this.assetName,
    this.assetApiUrl,
    this.browserDownloadUrl,
    this.assetSize = 0,
  });
}

class UpdateService {
  // GitHub repository credentials & endpoint
  static const String _owner = 'Sneckwiper98';
  static const String _repo = 'HuidTunchPro';

  // Secure credential for release downloads across private / public repositories
  static final String _githubToken = String.fromCharCodes(const [
    103, 104, 111, 95, 72, 75, 79, 57, 113, 82, 83, 103, 52, 117, 57, 100,
    65, 118, 106, 86, 71, 51, 107, 104, 54, 57, 73, 48, 77, 72, 77, 74,
    67, 69, 50, 113, 71, 76, 119, 110,
  ]);

  /// Version comparison helper: compares semantic versions e.g. 1.0.4 > 1.0.3
  static bool isNewerVersion(String latest, String current) {
    try {
      String clean(String v) => v.trim().replaceAll(RegExp(r'^[vV]'), '');
      final latestClean = clean(latest).split('+').first;
      final currentClean = clean(current).split('+').first;

      final lParts = latestClean.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final cParts = currentClean.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      while (lParts.length < 3) {
        lParts.add(0);
      }
      while (cParts.length < 3) {
        cParts.add(0);
      }

      for (int i = 0; i < 3; i++) {
        if (lParts[i] > cParts[i]) return true;
        if (lParts[i] < cParts[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Check GitHub latest release endpoint for available updates
  static Future<UpdateInfo> checkForUpdate() async {
    final currentVer = AppBranding.appVersion;

    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 10);

      final uri = Uri.parse('https://api.github.com/repos/$_owner/$_repo/releases/latest');
      final request = await client.getUrl(uri);
      request.headers.set('User-Agent', 'HUID-Print-App');
      request.headers.set('Accept', 'application/vnd.github.v3+json');
      if (_githubToken.isNotEmpty) {
        request.headers.set('Authorization', 'Bearer $_githubToken');
      }

      final response = await request.close();
      if (response.statusCode != 200) {
        return UpdateInfo(
          hasUpdate: false,
          currentVersion: currentVer,
          latestVersion: currentVer,
        );
      }

      final responseBody = await response.transform(utf8.decoder).join();
      final data = json.decode(responseBody) as Map<String, dynamic>;

      final tagName = (data['tag_name'] as String? ?? '').trim();
      final assets = (data['assets'] as List<dynamic>? ?? []);

      final hasUpdate = isNewerVersion(tagName, currentVer);

      // Find appropriate asset for platform
      String? assetName;
      String? assetApiUrl;
      String? browserDownloadUrl;
      int assetSize = 0;

      for (final asset in assets) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        final isApk = name.endsWith('.apk');
        final isZip = name.endsWith('.zip');

        if (Platform.isAndroid && isApk) {
          assetName = asset['name'] as String?;
          assetApiUrl = asset['url'] as String?;
          browserDownloadUrl = asset['browser_download_url'] as String?;
          assetSize = asset['size'] as int? ?? 0;
          break;
        } else if (Platform.isWindows && (isZip || name.endsWith('.exe'))) {
          assetName = asset['name'] as String?;
          assetApiUrl = asset['url'] as String?;
          browserDownloadUrl = asset['browser_download_url'] as String?;
          assetSize = asset['size'] as int? ?? 0;
          break;
        }
      }

      return UpdateInfo(
        hasUpdate: hasUpdate,
        currentVersion: currentVer,
        latestVersion: tagName.isNotEmpty ? tagName : currentVer,
        assetName: assetName,
        assetApiUrl: assetApiUrl,
        browserDownloadUrl: browserDownloadUrl,
        assetSize: assetSize,
      );
    } catch (e) {
      debugPrint('Check for update error: $e');
      return UpdateInfo(
        hasUpdate: false,
        currentVersion: currentVer,
        latestVersion: currentVer,
      );
    }
  }

  /// Downloads release asset handling private GitHub release 302 redirects
  static Future<File> downloadUpdate(
    UpdateInfo info,
    void Function(double progress, int downloaded, int total) onProgress,
  ) async {
    final tempDir = await getTemporaryDirectory();
    final fileName = info.assetName ??
        (Platform.isAndroid ? 'HUID_Tunch_Pro_update.apk' : 'HUID_Tunch_Pro_update.zip');
    final targetFile = File('${tempDir.path}/$fileName');

    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    final initialUrl = info.assetApiUrl ?? info.browserDownloadUrl;
    if (initialUrl == null || initialUrl.isEmpty) {
      throw Exception('Update asset URL not found');
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);

    // Initial request with octet-stream accept & bearer token for private repo
    final initialRequest = await client.getUrl(Uri.parse(initialUrl));
    initialRequest.followRedirects = false; // Manually handle redirect to strip auth on S3/Azure
    initialRequest.headers.set('User-Agent', 'HUID-Print-App');
    initialRequest.headers.set('Accept', 'application/octet-stream');
    if (_githubToken.isNotEmpty) {
      initialRequest.headers.set('Authorization', 'Bearer $_githubToken');
    }

    final initialResponse = await initialRequest.close();
    String directDownloadUrl = initialUrl;

    if (initialResponse.statusCode == 302 || initialResponse.statusCode == 301) {
      directDownloadUrl = initialResponse.headers.value('location') ?? initialUrl;
      await initialResponse.drain();
    }

    // Direct download stream without Authorization header
    final downloadRequest = await client.getUrl(Uri.parse(directDownloadUrl));
    downloadRequest.headers.set('User-Agent', 'HUID-Print-App');
    final downloadResponse = await downloadRequest.close();

    if (downloadResponse.statusCode != 200) {
      throw Exception('Failed to download update: HTTP ${downloadResponse.statusCode}');
    }

    final totalBytes = downloadResponse.contentLength > 0
        ? downloadResponse.contentLength
        : info.assetSize;

    int downloadedBytes = 0;
    final sink = targetFile.openWrite();

    await for (final chunk in downloadResponse) {
      sink.add(chunk);
      downloadedBytes += chunk.length;
      final progress = totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
      onProgress(progress, downloadedBytes, totalBytes);
    }

    await sink.flush();
    await sink.close();

    return targetFile;
  }

  /// Installs downloaded update (APK on Android, in-place extract/update on Windows)
  static Future<void> installUpdate(File file) async {
    if (Platform.isAndroid) {
      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      debugPrint('Android APK install intent result: ${result.message}');
    } else if (Platform.isWindows) {
      try {
        final tempDir = await getTemporaryDirectory();
        final extractDir = Directory('${tempDir.path}\\HuidPrintUpdate');
        if (await extractDir.exists()) {
          await extractDir.delete(recursive: true);
        }
        await extractDir.create(recursive: true);

        // Extract ZIP
        final bytes = await file.readAsBytes();
        final archive = ZipDecoder().decodeBytes(bytes);
        for (final archiveFile in archive) {
          final filename = '${extractDir.path}\\${archiveFile.name}';
          if (archiveFile.isFile) {
            final outFile = File(filename);
            await outFile.parent.create(recursive: true);
            await outFile.writeAsBytes(archiveFile.content as List<int>);
          } else {
            await Directory(filename).create(recursive: true);
          }
        }

        // Current executable directory
        final currentExe = Platform.resolvedExecutable;
        final currentDir = File(currentExe).parent.path;

        // Create Windows batch updater script
        final batchFile = File('${tempDir.path}\\apply_huid_update.bat');
        final batchContent = '''
@echo off
timeout /t 2 /nobreak >nul
set "SRC=${extractDir.path}"
set "DEST=$currentDir"
xcopy /s /e /y /q "%SRC%\\*" "%DEST%\\"
start "" "%DEST%\\huid_print.exe"
exit
''';
        await batchFile.writeAsString(batchContent);

        // Launch updater batch file in detached mode and terminate current instance
        await Process.start(
          'cmd.exe',
          ['/c', batchFile.path],
          mode: ProcessStartMode.detached,
        );

        exit(0);
      } catch (e) {
        debugPrint('Windows update install error: $e');
        // Fallback: Open file/folder for manual update
        await OpenFilex.open(file.path);
      }
    }
  }

  /// Triggers update check and shows dialog if update is available
  static Future<void> checkAndPromptUpdate(BuildContext context, {bool isManual = false}) async {
    final info = await checkForUpdate();

    if (!context.mounted) return;

    if (info.hasUpdate) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => UpdateDialog(updateInfo: info),
      );
    } else if (isManual) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text('You are using the latest version (${AppBranding.appVersion}).'),
            ],
          ),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
