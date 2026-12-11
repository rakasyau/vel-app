import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VelReleaseInfo {
  const VelReleaseInfo({
    required this.tagName,
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.apkName,
    required this.apkBytes,
    required this.htmlUrl,
  });

  final String tagName;
  final String version;
  final String notes;
  final String apkUrl;
  final String apkName;
  final int apkBytes;
  final String htmlUrl;

  String get sizeLabel {
    if (apkBytes <= 0) return '';
    final mb = apkBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

enum VelUpdateStage {
  idle,
  checking,
  available,
  upToDate,
  downloading,
  needsPermission,
  readyToInstall,
  error,
}

class VelUpdateState {
  const VelUpdateState({
    this.stage = VelUpdateStage.idle,
    this.currentVersion = '1.0.0',
    this.latest,
    this.progress = 0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.downloadedPath,
    this.error,
    this.dismissed = false,
  });

  final VelUpdateStage stage;
  final String currentVersion;
  final VelReleaseInfo? latest;
  final double progress;
  final int downloadedBytes;
  final int totalBytes;
  final String? downloadedPath;
  final String? error;
  final bool dismissed;

  bool get hasUpdate => latest != null &&
      (stage == VelUpdateStage.available ||
          stage == VelUpdateStage.downloading ||
          stage == VelUpdateStage.needsPermission ||
          stage == VelUpdateStage.readyToInstall ||
          stage == VelUpdateStage.error);

  VelUpdateState copyWith({
    VelUpdateStage? stage,
    String? currentVersion,
    VelReleaseInfo? latest,
    double? progress,
    int? downloadedBytes,
    int? totalBytes,
    String? downloadedPath,
    String? error,
    bool clearError = false,
    bool? dismissed,
  }) =>
      VelUpdateState(
        stage: stage ?? this.stage,
        currentVersion: currentVersion ?? this.currentVersion,
        latest: latest ?? this.latest,
        progress: progress ?? this.progress,
        downloadedBytes: downloadedBytes ?? this.downloadedBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        downloadedPath: downloadedPath ?? this.downloadedPath,
        error: clearError ? null : (error ?? this.error),
        dismissed: dismissed ?? this.dismissed,
      );
}

/// Parse semantic version tuple `[major, minor, patch]` from tags like `v1.2.3+4`.
List<int> parseSemVer(String raw) {
  final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
  final parts = cleaned.split('.');
  return List.generate(3, (i) {
    if (i >= parts.length) return 0;
    return int.tryParse(parts[i].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  });
}

/// Returns true if [latestRaw] is strictly newer than [currentRaw].
bool isNewerVersion(String latestRaw, String currentRaw) {
  final a = parseSemVer(latestRaw);
  final b = parseSemVer(currentRaw);
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Extracts the release tag from a GitHub web redirect (`/releases/tag/v1.1.1`).
String? extractTagFromRedirectUrl(String location) {
  final match = RegExp(r'/releases/tag/([^/?#]+)').firstMatch(location.trim());
  return match?.group(1);
}

/// Extracts the APK download URL from GitHub `/releases/expanded_assets/<tag>` HTML.
String? extractApkUrlFromHtml(String html, String repoSlug) {
  final match = RegExp(
    'href=["\'](/${RegExp.escape(repoSlug)}/releases/download/[^"\']+\\.apk)["\']',
    caseSensitive: false,
  ).firstMatch(html);
  final path = match?.group(1);
  return path == null ? null : 'https://github.com$path';
}

/// Parses a GitHub `/releases/latest` JSON payload into [VelReleaseInfo] if an APK asset exists.
VelReleaseInfo? parseGithubRelease(Map<String, dynamic> json) {
  if (json['draft'] == true || json['prerelease'] == true) return null;
  final tag = (json['tag_name'] ?? '').toString().trim();
  if (tag.isEmpty) return null;
  final assets = (json['assets'] as List? ?? const []).whereType<Map>();
  Map? apk;
  for (final asset in assets) {
    final name = (asset['name'] ?? '').toString().toLowerCase();
    if (name.endsWith('.apk')) {
      apk = asset;
      break;
    }
  }
  if (apk == null) return null;
  final url = (apk['browser_download_url'] ?? '').toString().trim();
  if (url.isEmpty) return null;

  return VelReleaseInfo(
    tagName: tag,
    version: tag.replaceFirst(RegExp(r'^[vV]'), ''),
    notes: (json['body'] ?? '').toString().trim(),
    apkUrl: url,
    apkName: (apk['name'] ?? 'app-release.apk').toString(),
    apkBytes: (apk['size'] as num?)?.toInt() ?? 0,
    htmlUrl: (json['html_url'] ?? '').toString(),
  );
}

/// Checks GitHub Releases (`rakasyau/vel-app`) and runs in-app APK updates on Android.
class VelUpdateController extends Notifier<VelUpdateState> {
  static const _channel = MethodChannel('vel_app_updater');
  static const _repoSlug = 'rakasyau/vel-app';
  static const _latestReleaseUrl =
      'https://api.github.com/repos/$_repoSlug/releases/latest';
  static const _webLatestUrl = 'https://github.com/$_repoSlug/releases/latest';

  bool _checkedOnce = false;

  @override
  VelUpdateState build() => const VelUpdateState();

  Future<String> _readInstalledVersion() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return state.currentVersion;
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      final v = info?['versionName']?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    } on MissingPluginException {
      // Ignored in tests
    } catch (_) {}
    return state.currentVersion;
  }

  Future<void> checkForUpdate({bool force = false}) async {
    if (_checkedOnce && !force) return;
    if (state.stage == VelUpdateStage.downloading) return;
    _checkedOnce = true;

    final installed = await _readInstalledVersion();
    state = state.copyWith(
      stage: force ? VelUpdateStage.checking : state.stage,
      currentVersion: installed,
      clearError: true,
    );

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);
    try {
      VelReleaseInfo? parsed;
      final req = await client.getUrl(Uri.parse(_latestReleaseUrl));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'VEL-Android-App/$installed');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final raw = await utf8.decodeStream(res);
        parsed = parseGithubRelease(jsonDecode(raw) as Map<String, dynamic>);
      } else {
        await res.drain<void>();
        // GitHub REST API is limited to 60 req/hr per IP; fall back to github.com redirect.
        parsed = await _fetchLatestViaWebRedirect(client, installed);
      }

      if (parsed == null) {
        if (force) {
          state = state.copyWith(
            stage: VelUpdateStage.error,
            currentVersion: installed,
            error: 'Gagal memeriksa pembaruan dari GitHub. Coba lagi sebentar.',
          );
        }
        return;
      }

      if (isNewerVersion(parsed.version, installed)) {
        state = state.copyWith(
          stage: VelUpdateStage.available,
          currentVersion: installed,
          latest: parsed,
          dismissed: false,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          stage: VelUpdateStage.upToDate,
          currentVersion: installed,
        );
      }
    } catch (e) {
      if (force) {
        state = state.copyWith(
          stage: VelUpdateStage.error,
          error: 'Gagal memeriksa pembaruan: koneksi belum terhubung.',
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<VelReleaseInfo?> _fetchLatestViaWebRedirect(
    HttpClient client,
    String installed,
  ) async {
    try {
      final req = await client.getUrl(Uri.parse(_webLatestUrl));
      req.followRedirects = false;
      req.headers.set(HttpHeaders.userAgentHeader, 'VEL-Android-App/$installed');
      final res = await req.close().timeout(const Duration(seconds: 8));
      await res.drain<void>();
      final location = res.headers.value(HttpHeaders.locationHeader) ?? '';
      final tag = extractTagFromRedirectUrl(location);
      if (tag == null || tag.isEmpty) return null;

      var apkUrl = 'https://github.com/$_repoSlug/releases/download/$tag/app-release.apk';
      try {
        final assetsReq = await client.getUrl(
          Uri.parse('https://github.com/$_repoSlug/releases/expanded_assets/$tag'),
        );
        assetsReq.headers.set(HttpHeaders.userAgentHeader, 'VEL-Android-App/$installed');
        final assetsRes = await assetsReq.close().timeout(const Duration(seconds: 8));
        if (assetsRes.statusCode == 200) {
          final html = await utf8.decodeStream(assetsRes);
          apkUrl = extractApkUrlFromHtml(html, _repoSlug) ?? apkUrl;
        } else {
          await assetsRes.drain<void>();
        }
      } catch (_) {}

      final apkName = Uri.parse(apkUrl).pathSegments.isNotEmpty
          ? Uri.parse(apkUrl).pathSegments.last
          : 'app-release.apk';
      return VelReleaseInfo(
        tagName: tag,
        version: tag.replaceFirst(RegExp(r'^[vV]'), ''),
        notes: 'Rilis terbaru $tag tersedia dari GitHub Releases.',
        apkUrl: apkUrl,
        apkName: apkName,
        apkBytes: 0,
        htmlUrl: 'https://github.com/$_repoSlug/releases/tag/$tag',
      );
    } catch (_) {
      return null;
    }
  }

  void dismissBanner() {
    state = state.copyWith(dismissed: true);
  }

  Future<void> downloadAndInstall() async {
    final release = state.latest;
    if (release == null || state.stage == VelUpdateStage.downloading) return;

    if (state.downloadedPath != null && await File(state.downloadedPath!).exists()) {
      await _triggerInstall(state.downloadedPath!);
      return;
    }

    state = state.copyWith(
      stage: VelUpdateStage.downloading,
      progress: 0,
      downloadedBytes: 0,
      totalBytes: release.apkBytes,
      clearError: true,
    );

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    IOSink? sink;
    try {
      final cacheDir = await _channel.invokeMethod<String>('getCacheDir');
      if (cacheDir == null || cacheDir.isEmpty) {
        throw Exception('Cache directory tidak tersedia.');
      }
      final targetPath = '$cacheDir/vel_update_${release.version}.apk';
      final tmpFile = File('$targetPath.part');
      if (await tmpFile.exists()) await tmpFile.delete();

      final req = await client.getUrl(Uri.parse(release.apkUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'VEL-Android-App');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('Unduhan gagal (HTTP ${res.statusCode}).');
      }

      final total = res.contentLength > 0 ? res.contentLength : release.apkBytes;
      sink = tmpFile.openWrite();
      var received = 0;
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        state = state.copyWith(
          stage: VelUpdateStage.downloading,
          downloadedBytes: received,
          totalBytes: total,
          progress: total > 0 ? (received / total).clamp(0.0, 1.0) : 0,
        );
      }
      await sink.flush();
      await sink.close();
      sink = null;

      final finalFile = File(targetPath);
      if (await finalFile.exists()) await finalFile.delete();
      await tmpFile.rename(targetPath);

      state = state.copyWith(
        stage: VelUpdateStage.readyToInstall,
        progress: 1.0,
        downloadedPath: targetPath,
      );
      await _triggerInstall(targetPath);
    } catch (_) {
      await sink?.close();
      state = state.copyWith(
        stage: VelUpdateStage.error,
        error: 'Gagal mengunduh file update. Coba lagi saat koneksi stabil.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _triggerInstall(String path) async {
    try {
      final canInstall =
          await _channel.invokeMethod<bool>('canRequestPackageInstalls') ?? true;
      if (!canInstall) {
        state = state.copyWith(
          stage: VelUpdateStage.needsPermission,
          downloadedPath: path,
        );
        return;
      }
      await _channel.invokeMethod<bool>('installApk', {'path': path});
    } catch (_) {
      state = state.copyWith(
        stage: VelUpdateStage.error,
        error: 'Tidak bisa membuka installer APK di perangkat ini.',
      );
    }
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod<bool>('openInstallSettings');
    } catch (_) {}
  }

  Future<void> retryInstallAfterPermission() async {
    final path = state.downloadedPath;
    if (path != null) {
      await _triggerInstall(path);
    }
  }
}

final velUpdateProvider = NotifierProvider<VelUpdateController, VelUpdateState>(
  VelUpdateController.new,
);
