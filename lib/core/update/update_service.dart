import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';

import '../build_info.dart';

/// A newer release found on GitHub (or the Codeberg mirror).
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.assetName,
    required this.apkSize,
    this.apkSha256,
    this.isPrerelease = false,
  });

  /// Normalised version, e.g. "1.3.0".
  final String version;

  /// Release notes (the release body).
  final String notes;

  /// Direct download URL of the chosen `.apk` asset.
  final String apkUrl;

  /// File name of the chosen asset (shown while downloading).
  final String assetName;

  /// Expected byte size of the asset, used to verify the download completed.
  /// 0 when unknown.
  final int apkSize;

  /// Optional SHA-256 of the asset from the release API, used to verify the
  /// download. Null when the release host does not publish a digest.
  final String? apkSha256;

  /// True when the chosen release is marked as a pre-release.
  final bool isPrerelease;
}

/// One downloadable `.apk` asset from a release payload.
class UpdateAsset {
  const UpdateAsset({
    required this.name,
    required this.url,
    required this.size,
    this.sha256,
  });

  final String name;
  final String url;
  final int size;
  final String? sha256;
}

/// In-app updater for public MOVEXA releases.
///
/// Uses `dart:io` [HttpClient] only. Checks GitHub `releases/latest` first and
/// falls back to the Codeberg mirror when GitHub is unreachable. The repository
/// is public, so no token is needed. `checkForUpdate` never throws: callers
/// treat null as "nothing to do".
class UpdateService {
  UpdateService({HttpClient Function()? clientFactory})
      : _clientFactory = clientFactory ?? HttpClient.new;

  static const String appRepo = 'WItE-LynX/MOVEXA';
  static const String channelName = 'com.lynxd.movexa/updater';

  /// GitHub first, Codeberg fallback. Codeberg (Forgejo/Gitea) mirrors the
  /// GitHub release JSON shape closely enough for the fields used here.
  static const List<String> latestUrls = <String>[
    'https://api.github.com/repos/WItE-LynX/MOVEXA/releases/latest',
    'https://codeberg.org/api/v1/repos/WItE-LynX/MOVEXA/releases/latest',
  ];

  /// Full release list (newest first) used when beta updates are enabled so
  /// pre-releases are considered too.
  static const List<String> releasesUrls = <String>[
    'https://api.github.com/repos/WItE-LynX/MOVEXA/releases?per_page=30',
    'https://codeberg.org/api/v1/repos/WItE-LynX/MOVEXA/releases?limit=30',
  ];

  static const MethodChannel _channel = MethodChannel(channelName);

  final HttpClient Function() _clientFactory;

  /// The installed version, e.g. "0.1.0", derived from [BuildInfo.version].
  static String get currentVersion => currentVersionFromBuild(BuildInfo.version);

  /// Query GitHub (then Codeberg) for the latest release. Returns an
  /// [UpdateInfo] only when it is newer than the installed build and carries a
  /// usable APK. Returns null on no update, no APK or any error.
  ///
  /// With [includePrerelease] true the full release list is checked and the
  /// newest non-draft release wins, pre-release or not.
  Future<UpdateInfo?> checkForUpdate({
    List<String>? abis,
    bool includePrerelease = false,
  }) async {
    try {
      final List<String> deviceAbisList = abis ?? await deviceAbis();
      if (includePrerelease) {
        final List<Map<String, dynamic>>? releases = await fetchReleasesList();
        if (releases == null) return null;
        return pickNewestRelease(
          releases,
          currentVersion: currentVersion,
          abis: deviceAbisList,
        );
      }
      final Map<String, dynamic>? release = await fetchLatestRelease();
      if (release == null) return null;
      return parseRelease(
        release,
        currentVersion: currentVersion,
        abis: deviceAbisList,
      );
    } catch (_) {
      return null;
    }
  }

  /// Picks the newest release newer than [currentVersion] from a release list,
  /// allowing pre-releases. Drafts and rows without a matching APK are skipped.
  static UpdateInfo? pickNewestRelease(
    Iterable<dynamic> releases, {
    required String currentVersion,
    required List<String> abis,
  }) {
    UpdateInfo? best;
    for (final dynamic raw in releases) {
      final UpdateInfo? info = parseRelease(
        raw,
        currentVersion: currentVersion,
        abis: abis,
      );
      if (info == null) continue;
      if (best == null || compareVersions(info.version, best.version) > 0) {
        best = info;
      }
    }
    return best;
  }

  /// GET the release list (JSON array), trying each mirror in order.
  @visibleForTesting
  Future<List<Map<String, dynamic>>?> fetchReleasesList() async {
    for (final String url in releasesUrls) {
      HttpClient? client;
      try {
        client = _clientFactory()
          ..connectionTimeout = const Duration(seconds: 10)
          ..userAgent = 'MOVEXA/$currentVersion (Android updater)';
        final HttpClientRequest request = await client
            .getUrl(Uri.parse(url))
            .timeout(const Duration(seconds: 12));
        request.headers.set(
          HttpHeaders.acceptHeader,
          'application/vnd.github+json, application/json',
        );
        request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
        final HttpClientResponse response = await request
            .close()
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          await response.drain<void>().catchError((_) {});
          continue;
        }
        final String body = await response
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 12));
        final Object? decoded = jsonDecode(body);
        if (decoded is List) {
          final List<Map<String, dynamic>> releases = <Map<String, dynamic>>[];
          for (final Object? item in decoded) {
            if (item is Map) {
              releases.add(Map<String, dynamic>.from(item));
            }
          }
          return releases;
        }
      } catch (_) {
        // Try the next mirror.
      } finally {
        client?.close(force: true);
      }
    }
    return null;
  }

  /// GET the latest release JSON, trying each mirror in order.
  @visibleForTesting
  Future<Map<String, dynamic>?> fetchLatestRelease() async {
    for (final String url in latestUrls) {
      HttpClient? client;
      try {
        client = _clientFactory()
          ..connectionTimeout = const Duration(seconds: 10)
          ..userAgent = 'MOVEXA/$currentVersion (Android updater)';
        final HttpClientRequest request = await client
            .getUrl(Uri.parse(url))
            .timeout(const Duration(seconds: 12));
        request.headers.set(
          HttpHeaders.acceptHeader,
          'application/vnd.github+json, application/json',
        );
        request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
        final HttpClientResponse response = await request
            .close()
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          await response.drain<void>().catchError((_) {});
          continue;
        }
        final String body = await response
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 12));
        final Object? decoded = jsonDecode(body);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {
        // Try the next mirror.
      } finally {
        client?.close(force: true);
      }
    }
    return null;
  }

  /// This device's supported ABIs, best-first (e.g. arm64-v8a). Empty on
  /// non-Android or when the platform channel is unavailable.
  Future<List<String>> deviceAbis() async {
    if (!Platform.isAndroid) return const <String>[];
    try {
      final Object? reply = await _channel.invokeMethod<Object?>('abis');
      if (reply is List) {
        final List<String> abis = reply
            .map((Object? item) => '$item'.trim())
            .where((String item) => item.isNotEmpty)
            .toList(growable: false);
        if (abis.isNotEmpty) return abis;
      }
    } catch (_) {
      // Fall back to the default preference order below.
    }
    return const <String>[];
  }

  /// Downloads the chosen APK to the cache directory, reporting 0..1 progress.
  /// Verifies [expectedSize] and optional [expectedSha256] before returning.
  /// Throws on failure so the UI can show the error and offer a retry.
  Future<File> downloadApk(
    String url, {
    int expectedSize = 0,
    String? expectedSha256,
    String fileName = 'movexa-update.apk',
    void Function(double progress)? onProgress,
  }) async {
    final Directory dir = await getTemporaryDirectory();
    final File file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await _deleteQuietly(file);
    final HttpClient client = _clientFactory()
      ..connectionTimeout = const Duration(seconds: 20)
      ..userAgent = 'MOVEXA/$currentVersion (Android updater)';
    IOSink? sink;
    try {
      final HttpClientRequest request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 20));
      request.followRedirects = true;
      request.maxRedirects = 8;
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/octet-stream, application/vnd.android.package-archive, */*',
      );
      final HttpClientResponse response = await request
          .close()
          .timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>().catchError((_) {});
        throw Exception('Update download failed (HTTP ${response.statusCode}).');
      }
      final int total =
          response.contentLength > 0 ? response.contentLength : expectedSize;
      sink = file.openWrite();
      int received = 0;
      int lastPercent = -1;
      await for (final List<int> chunk
          in response.timeout(const Duration(seconds: 60))) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          final double progress = (received / total).clamp(0.0, 1.0);
          final int percent = (progress * 100).floor();
          if (percent != lastPercent) {
            lastPercent = percent;
            onProgress?.call(progress);
          }
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (expectedSize > 0) {
        final int actual = await file.length();
        if (actual != expectedSize) {
          await _deleteQuietly(file);
          throw Exception(
            'Download incomplete ($actual/$expectedSize bytes) — please retry.',
          );
        }
      }
      final String? expected = expectedSha256?.trim();
      if (expected != null && expected.isNotEmpty) {
        final String want = normalizeSha256(expected);
        final String actual = await sha256File(file);
        if (want.isNotEmpty && want != actual) {
          await _deleteQuietly(file);
          throw Exception(
            'Downloaded APK failed its SHA-256 check — please retry.',
          );
        }
      }
      onProgress?.call(1);
      return file;
    } on TimeoutException {
      await _deleteQuietly(file);
      throw Exception('Update download timed out.');
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      await _deleteQuietly(file);
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// Whether Android allows this app to request package installs
  /// ("Install unknown apps").
  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    try {
      final Object? reply =
          await _channel.invokeMethod<Object?>('canInstall');
      return reply == true;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "Install unknown apps" screen for MOVEXA.
  Future<bool> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final Object? reply =
          await _channel.invokeMethod<Object?>('openInstallSettings');
      return reply == true;
    } catch (_) {
      return false;
    }
  }

  /// Hands [apk] to the Android package installer through the updater channel.
  /// Requests the install permission first; returns false when the user still
  /// needs to allow installs or the installer could not be opened.
  Future<bool> installApk(File apk) async {
    if (!Platform.isAndroid) return false;
    try {
      if (!await canRequestPackageInstalls()) {
        await openInstallPermissionSettings();
        return false;
      }
      final Object? reply = await _channel.invokeMethod<Object?>(
        'installApk',
        <String, Object?>{'path': apk.path},
      );
      return reply == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  // -------------------------------------------------------------------------
  // Pure parsing / version logic
  // -------------------------------------------------------------------------

  /// "0.1.0 (1)" -> "0.1.0". Leading "v" is ignored.
  static String currentVersionFromBuild(String buildVersion) {
    final String trimmed = buildVersion.trim();
    final Match? match =
        RegExp(r'^[vV]?(\d+(?:\.\d+)*)').firstMatch(trimmed);
    return match?.group(1) ?? trimmed;
  }

  /// Strips a leading "v" and surrounding whitespace from a release tag.
  static String normalizeTag(String rawTag) {
    String value = rawTag.trim();
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }
    return value.trim();
  }

  /// Parses a GitHub/Codeberg release payload into an [UpdateInfo] when it is
  /// newer than [currentVersion] and carries an APK matching [abis].
  static UpdateInfo? parseRelease(
    Object? raw, {
    required String currentVersion,
    required List<String> abis,
  }) {
    if (raw is! Map) return null;
    if (raw['draft'] == true) return null;
    final String rawTag = '${raw['tag_name'] ?? ''}'.trim();
    final String version = normalizeTag(rawTag);
    if (version.isEmpty) return null;
    if (compareVersions(version, currentVersion) <= 0) return null;
    final Object? rawAssets = raw['assets'];
    final List<dynamic> assets =
        rawAssets is List ? rawAssets : const <dynamic>[];
    final UpdateAsset? apk = pickApk(assets, abis);
    if (apk == null) return null;
    return UpdateInfo(
      version: version,
      notes: '${raw['body'] ?? ''}'.trim(),
      apkUrl: apk.url,
      assetName: apk.name,
      apkSize: apk.size,
      apkSha256: apk.sha256,
      isPrerelease: raw['prerelease'] == true,
    );
  }

  /// Picks the APK asset for this device. Prefers the per-ABI APK matching an
  /// entry in [abis] (in the device's own preference order), then a universal
  /// APK, then the first APK available. Returns null when there is no APK.
  static UpdateAsset? pickApk(List<dynamic> assets, List<String> abis) {
    final List<UpdateAsset> apks = <UpdateAsset>[];
    for (final dynamic item in assets) {
      if (item is! Map) continue;
      final String name = '${item['name'] ?? ''}'.trim();
      final String url = '${item['browser_download_url'] ?? item['download_url'] ?? ''}'.trim();
      final int size = (item['size'] is num) ? (item['size'] as num).toInt() : 0;
      if (!name.toLowerCase().endsWith('.apk') || url.isEmpty) continue;
      final String? sha = _assetSha256(item);
      apks.add(UpdateAsset(name: name, url: url, size: size, sha256: sha));
    }
    if (apks.isEmpty) return null;
    UpdateAsset? withFragment(String fragment) {
      final String needle = fragment.toLowerCase();
      if (needle.isEmpty) return null;
      for (final UpdateAsset apk in apks) {
        if (apk.name.toLowerCase().contains(needle)) return apk;
      }
      return null;
    }

    final List<String> order = abis.isEmpty
        ? const <String>['arm64-v8a', 'armeabi-v7a']
        : abis;
    for (final String abi in order) {
      final UpdateAsset? match = withFragment(abi);
      if (match != null) return match;
    }
    return withFragment('universal') ?? apks.first;
  }

  static String? _assetSha256(Map<dynamic, dynamic> asset) {
    final Object? raw = asset['digest'] ?? asset['sha256'];
    if (raw is! String) return null;
    final String clean = normalizeSha256(raw);
    return clean.isEmpty ? null : clean;
  }

  /// Normalises `sha256:<hex>`, `sha256-<hex>` or bare hex to lowercase hex.
  static String normalizeSha256(String raw) {
    String value = raw.trim().toLowerCase();
    if (value.startsWith('sha256:')) value = value.substring(7);
    if (value.startsWith('sha256-')) value = value.substring(7);
    return value.trim();
  }

  /// Compare two version strings with semver pre-release ordering.
  /// Returns <0 if [a] < [b], 0 if equal, >0 if [a] > [b].
  ///
  /// A leading "v" and "+build" metadata are ignored. Higher numeric core
  /// wins; on an equal core a final build outranks a pre-release; two
  /// pre-releases are ordered by the label's trailing integer (beta2 > beta1).
  static int compareVersions(String a, String b) {
    final ({List<int> core, int? pre}) pa = _parseVersion(a);
    final ({List<int> core, int? pre}) pb = _parseVersion(b);
    final int len = pa.core.length > pb.core.length
        ? pa.core.length
        : pb.core.length;
    for (int i = 0; i < len; i++) {
      final int x = i < pa.core.length ? pa.core[i] : 0;
      final int y = i < pb.core.length ? pb.core[i] : 0;
      if (x != y) return x < y ? -1 : 1;
    }
    if (pa.pre == null && pb.pre == null) return 0;
    if (pa.pre == null) return 1;
    if (pb.pre == null) return -1;
    if (pa.pre != pb.pre) return pa.pre! < pb.pre! ? -1 : 1;
    return 0;
  }

  /// "v1.9.2-beta3" -> (core: [1, 9, 2], pre: 3). No label -> pre == null.
  /// A label without digits ("beta") -> pre == 0.
  static ({List<int> core, int? pre}) _parseVersion(String raw) {
    String s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final int plus = s.indexOf('+');
    if (plus >= 0) s = s.substring(0, plus);
    final int dash = s.indexOf('-');
    final String corePart = dash >= 0 ? s.substring(0, dash) : s;
    final String? label = dash >= 0 ? s.substring(dash + 1) : null;
    final List<int> core = corePart
        .split('.')
        .map((String part) => int.tryParse(part.trim()) ?? 0)
        .toList(growable: false);
    int? pre;
    if (label != null) {
      final Match? match = RegExp(r'(\d+)').firstMatch(label);
      pre = match != null ? int.parse(match.group(1)!) : 0;
    }
    return (core: core, pre: pre);
  }

  /// Lowercase hex SHA-256 of a file using PointyCastle (streamed so a large
  /// APK is never held in memory at once).
  static Future<String> sha256File(File file) async {
    final SHA256Digest digest = SHA256Digest();
    await for (final List<int> chunk in file.openRead()) {
      final Uint8List bytes =
          chunk is Uint8List ? chunk : Uint8List.fromList(chunk);
      digest.update(bytes, 0, bytes.length);
    }
    final Uint8List out = Uint8List(digest.digestSize);
    digest.doFinal(out, 0);
    final StringBuffer hex = StringBuffer();
    for (final int byte in out) {
      hex.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return hex.toString();
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
