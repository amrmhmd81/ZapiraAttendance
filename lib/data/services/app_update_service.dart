import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'apk_installer_stub.dart'
    if (dart.library.io) 'apk_installer_io.dart' as installer;

class AppReleaseInfo {
  const AppReleaseInfo({
    required this.version,
    required this.tag,
    required this.title,
    required this.notes,
    required this.apkUrl,
    required this.fileName,
    required this.sizeBytes,
    this.isForced = false,
  });

  final String version;
  final String tag;
  final String title;
  final String notes;
  final String apkUrl;
  final String fileName;
  final int sizeBytes;
  final bool isForced;
}

class AppUpdateService {
  AppUpdateService({
    String? baseUrl,
    http.Client? client,
  })  : _baseUrl = (baseUrl ?? _defaultBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  static const String _defaultBaseUrl = String.fromEnvironment(
    'PUSH_API_BASE_URL',
    defaultValue: 'https://zapira-attendance-push.zapira-attendance.workers.dev',
  );

  final String _baseUrl;
  final http.Client _client;

  Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return normalizeVersion(info.version);
    } catch (_) {
      return '1.2.0';
    }
  }

  static String normalizeVersion(String raw) {
    return raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
  }

  /// Returns true if [latest] is strictly greater than [current] using semver.
  static bool isNewerVersion(String latest, String current) {
    final a = normalizeVersion(latest)
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final b = normalizeVersion(current)
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final len = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < (len < 3 ? 3 : len); i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av > bv;
    }
    return false;
  }

  Future<AppReleaseInfo?> checkForUpdate() async {
    try {
      final current = await getCurrentVersion();
      final uri = Uri.parse('$_baseUrl/api/app/latest-release');
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final latestVersion = normalizeVersion(data['version'] as String? ?? '');
      if (latestVersion.isEmpty || !isNewerVersion(latestVersion, current)) {
        return null;
      }

      final minSupported = normalizeVersion(
        data['minSupportedVersion'] as String? ?? '1.0.0',
      );
      final forceFlag = data['forceUpdate'] == true;
      final isForced =
          forceFlag || isNewerVersion(minSupported, current);

      return AppReleaseInfo(
        version: latestVersion,
        tag: data['tag'] as String? ?? 'v$latestVersion',
        title: data['title'] as String? ?? 'v$latestVersion',
        notes: (data['notes'] as String? ?? '').replaceAll('[FORCE]', '').trim(),
        apkUrl: data['apkUrl'] as String? ?? '',
        fileName: data['fileName'] as String? ?? 'ZapiraAttendance.apk',
        sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
        isForced: isForced,
      );
    } catch (e) {
      debugPrint('AppUpdateService checkForUpdate error: $e');
      return null;
    }
  }

  Future<bool> downloadAndInstall({
    required AppReleaseInfo release,
    required void Function(double progress) onProgress,
  }) async {
    if (kIsWeb || release.apkUrl.isEmpty) return false;
    return installer.downloadAndInstallApk(
      url: release.apkUrl,
      fileName: release.fileName,
      expectedSizeBytes: release.sizeBytes,
      onProgress: onProgress,
    );
  }
}
