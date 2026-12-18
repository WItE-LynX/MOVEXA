import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../config/app_config.dart';
import '../../core/network/network_allowlist.dart';
import '../../core/settings/app_settings.dart';

/// Resolves the OpenSubtitles credentials the app should use.
///
/// Values saved from the in-player sheet win, so a key entered once keeps
/// working across rebuilds. Build-time `--dart-define-from-file=env/dev.json`
/// values remain the default for a fresh install.
class OpenSubtitlesCredentials {
  const OpenSubtitlesCredentials._();

  static const String apiKeyPref = 'player.opensubtitles.apiKey';
  static const String usernamePref = 'player.opensubtitles.username';
  static const String passwordPref = 'player.opensubtitles.password';

  static String apiKey(AppSettingsController settings) {
    final String stored = settings.getPref<String>(apiKeyPref, '').trim();
    return stored.isEmpty ? AppConfig.openSubtitlesApiKey.trim() : stored;
  }

  static String username(AppSettingsController settings) {
    final String stored = settings.getPref<String>(usernamePref, '').trim();
    return stored.isEmpty ? AppConfig.openSubtitlesUsername.trim() : stored;
  }

  static String password(AppSettingsController settings) {
    final String stored = settings.getPref<String>(passwordPref, '');
    return stored.isEmpty ? AppConfig.openSubtitlesPassword : stored;
  }

  static bool isConfigured(AppSettingsController settings) =>
      !AppConfig.isPlaceholder(apiKey(settings));

  static bool hasLogin(AppSettingsController settings) =>
      isConfigured(settings) &&
      username(settings).isNotEmpty &&
      password(settings).isNotEmpty;
}

/// One subtitle file returned by OpenSubtitles.
class OpenSubtitleResult {
  const OpenSubtitleResult({
    required this.fileId,
    required this.fileName,
    required this.language,
    this.release,
    this.featureTitle,
    this.year,
    this.season,
    this.episode,
    this.downloads,
    this.rating,
  });

  final int fileId;
  final String fileName;
  final String language;
  final String? release;
  final String? featureTitle;
  final int? year;
  final int? season;
  final int? episode;
  final int? downloads;
  final double? rating;

  String get languageLabel => languageName(language);

  String get title {
    final String? value = release?.trim();
    if (value != null && value.isNotEmpty) return value;
    final String? feature = featureTitle?.trim();
    if (feature != null && feature.isNotEmpty) return feature;
    return fileName;
  }

  static String languageName(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'en':
        return 'English';
      case 'hi':
        return 'Hindi';
      case 'ta':
        return 'Tamil';
      case 'te':
        return 'Telugu';
      case 'ml':
        return 'Malayalam';
      case 'kn':
        return 'Kannada';
      case 'bn':
        return 'Bengali';
      case 'ja':
        return 'Japanese';
      case 'ko':
        return 'Korean';
      case 'zh':
        return 'Chinese';
      case 'es':
        return 'Spanish';
      case 'fr':
        return 'French';
      case 'de':
        return 'German';
      case 'ar':
        return 'Arabic';
      case 'ru':
        return 'Russian';
      case 'pt':
        return 'Portuguese';
      default:
        return raw.trim().isEmpty ? 'Unknown' : raw.trim().toUpperCase();
    }
  }
}

/// A parsed subtitle file ready for the local parser.
class OpenSubtitlePayload {
  const OpenSubtitlePayload({
    required this.text,
    required this.label,
    this.language = '',
    this.dedupeKey = '',
  });

  final String text;
  final String label;
  final String language;

  /// `opensubtitles:<file_id>`; lets the on-device store skip duplicates.
  final String dedupeKey;
}

class OpenSubtitlesException implements Exception {
  const OpenSubtitlesException(this.message, {this.needsConfiguration = false});

  final String message;
  final bool needsConfiguration;

  @override
  String toString() => message;
}

/// Small OpenSubtitles REST client.
///
/// Only search, login and file download are used. The API key and optional
/// account login resolve from the in-app credential dialog first and fall back
/// to `--dart-define-from-file=env/dev.json`. Search works with the API key
/// alone. Download uses the anonymous per-IP allowance first; a free account
/// login raises that limit through the short-lived bearer token.
class OpenSubtitlesClient {
  OpenSubtitlesClient({
    String? apiKey,
    String? username,
    String? password,
    HttpClient Function()? httpClientFactory,
  })  : apiKey = (apiKey ?? AppConfig.openSubtitlesApiKey).trim(),
        username = (username ?? AppConfig.openSubtitlesUsername).trim(),
        password = password ?? AppConfig.openSubtitlesPassword,
        _httpClientFactory = httpClientFactory ?? _newHttpClient;

  /// Builds a client from saved credentials, falling back to the build-time
  /// `env/dev.json` values. The sheet recreates the client after the viewer
  /// saves a key so no restart is needed.
  factory OpenSubtitlesClient.fromSettings(
    AppSettingsController settings, {
    HttpClient Function()? httpClientFactory,
  }) {
    return OpenSubtitlesClient(
      apiKey: OpenSubtitlesCredentials.apiKey(settings),
      username: OpenSubtitlesCredentials.username(settings),
      password: OpenSubtitlesCredentials.password(settings),
      httpClientFactory: httpClientFactory,
    );
  }

  static const String _userAgent = 'MOVEXA/1.0';

  final String apiKey;
  final String username;
  final String password;
  final HttpClient Function() _httpClientFactory;
  String? _token;

  static HttpClient _newHttpClient() => HttpClient();

  bool get isConfigured => !AppConfig.isPlaceholder(apiKey);

  bool get hasLogin => username.isNotEmpty && password.isNotEmpty;

  Future<List<OpenSubtitleResult>> search(
    String query, {
    String language = 'en',
    int? year,
  }) async {
    final String clean = query.trim();
    if (clean.isEmpty) return const <OpenSubtitleResult>[];
    if (!isConfigured) throw _missingKey();
    final Uri uri = NetworkAllowlist.openSubtitlesApi(
      'subtitles',
      <String, String>{
        'query': clean,
        'languages': language,
        if (year != null && year > 0) 'year': '$year',
      },
    );
    final Map<String, Object?> body = await _json(
      'GET',
      uri,
      token: null,
    );
    return parseSearch(jsonEncode(body));
  }

  Future<OpenSubtitlePayload> download(OpenSubtitleResult result) async {
    if (!isConfigured) throw _missingKey();
    final String? token = await _loginIfNeeded();
    final Map<String, Object?> body = await _json(
      'POST',
      NetworkAllowlist.openSubtitlesApi('download'),
      token: token,
      body: <String, Object?>{
        'file_id': result.fileId,
        'sub_format': 'srt',
      },
    );
    final Object? rawLink = body['link'];
    if (rawLink is! String || rawLink.trim().isEmpty) {
      throw const OpenSubtitlesException(
        'OpenSubtitles did not return a download link.',
      );
    }
    final Uri? parsed = Uri.tryParse(rawLink.trim());
    if (parsed == null) {
      throw const OpenSubtitlesException(
        'OpenSubtitles returned an invalid download link.',
      );
    }
    final Uri link = parsed.hasScheme
        ? parsed
        : Uri.https(NetworkAllowlist.openSubtitlesApiHost, '/')
            .resolveUri(parsed);
    final List<int> bytes = await _downloadBytes(link, token: token);
    if (bytes.length > 1 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      throw const OpenSubtitlesException(
        'This result is a ZIP archive. Pick a different subtitle.',
      );
    }
    final String text = utf8.decode(bytes, allowMalformed: true);
    if (!text.contains('-->')) {
      throw const OpenSubtitlesException(
        'The downloaded file has no SRT/VTT cues.',
      );
    }
    final String? fileName = body['file_name'] is String
        ? (body['file_name']! as String).trim()
        : null;
    final String label = <String>[
      if (result.languageLabel.isNotEmpty) result.languageLabel,
      if (result.title.trim().isNotEmpty) result.title.trim(),
    ].join(' · ');
    return OpenSubtitlePayload(
      text: text,
      language: result.language,
      dedupeKey: 'opensubtitles:${result.fileId}',
      label: fileName == null || fileName.isEmpty
          ? (label.isEmpty ? 'OpenSubtitles' : label)
          : label.isEmpty
              ? fileName
              : label,
    );
  }

  /// Parses the `data` array from a `/subtitles` response. Kept public so the
  /// JSON contract can be tested without a network call.
  static List<OpenSubtitleResult> parseSearch(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return const <OpenSubtitleResult>[];
    }
    if (decoded is! Map) return const <OpenSubtitleResult>[];
    final Object? data = decoded['data'];
    if (data is! List) return const <OpenSubtitleResult>[];
    final List<OpenSubtitleResult> results = <OpenSubtitleResult>[];
    for (final Object? item in data) {
      if (item is! Map) continue;
      final Object? rawAttributes = item['attributes'];
      if (rawAttributes is! Map) continue;
      final Object? rawFiles = rawAttributes['files'];
      if (rawFiles is! List || rawFiles.isEmpty) continue;
      final Object? rawFile = rawFiles.first;
      if (rawFile is! Map) continue;
      final int? fileId = _int(rawFile['file_id']);
      if (fileId == null) continue;
      final Map<String, Object?> feature =
          _map(rawAttributes['feature_details']);
      results.add(
        OpenSubtitleResult(
          fileId: fileId,
          fileName: _string(rawFile['file_name']) ?? 'Subtitle $fileId',
          language: _string(rawAttributes['language']) ?? '',
          release: _string(rawAttributes['release']),
          featureTitle: _string(feature['title']) ??
              _string(feature['movie_name']) ??
              _string(feature['name']),
          year: _int(feature['year']),
          season: _int(feature['season_number']),
          episode: _int(feature['episode_number']),
          downloads: _int(rawAttributes['download_count']),
          rating: _double(rawAttributes['ratings']),
        ),
      );
    }
    return results;
  }

  Future<String?> _loginIfNeeded() async {
    if (!hasLogin) return null;
    final String? existing = _token;
    if (existing != null) return existing;
    final Map<String, Object?> body = await _json(
      'POST',
      NetworkAllowlist.openSubtitlesApi('login'),
      token: null,
      body: <String, Object?>{
        'username': username,
        'password': password,
      },
    );
    final Object? token = body['token'];
    if (token is! String || token.trim().isEmpty) {
      throw const OpenSubtitlesException(
        'OpenSubtitles login failed. Check the account credentials.',
      );
    }
    _token = token.trim();
    return _token;
  }

  Future<Map<String, Object?>> _json(
    String method,
    Uri uri, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    if (!NetworkAllowlist.isOpenSubtitlesApi(uri)) {
      throw const OpenSubtitlesException(
        'Blocked an untrusted OpenSubtitles address.',
      );
    }
    final HttpClient client = _httpClientFactory();
    client.connectionTimeout = const Duration(seconds: 12);
    try {
      final HttpClientRequest request = method == 'POST'
          ? await client.postUrl(uri)
          : await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      request.headers.set('Api-Key', apiKey);
      if (token != null && token.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $token',
        );
      }
      if (body != null) {
        final String encoded = jsonEncode(body);
        request.headers.contentType = ContentType.json;
        request.contentLength = encoded.length;
        request.write(encoded);
      }
      final HttpClientResponse response = await request.close();
      final String raw = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw OpenSubtitlesException(
          _messageForStatus(response.statusCode, raw),
          needsConfiguration: _needsConfigurationFor(response.statusCode),
        );
      }
      if (raw.trim().isEmpty) return <String, Object?>{};
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const OpenSubtitlesException(
          'OpenSubtitles returned an unexpected response.',
        );
      }
      return <String, Object?>{
        for (final MapEntry<Object?, Object?> entry in decoded.entries)
          if (entry.key is String) entry.key! as String: entry.value,
      };
    } on SocketException {
      throw const OpenSubtitlesException(
        'Could not reach OpenSubtitles. Check the connection and try again.',
      );
    } on TimeoutException {
      throw const OpenSubtitlesException(
        'OpenSubtitles took too long to answer. Try again.',
      );
    } on OpenSubtitlesException {
      rethrow;
    } on Exception {
      throw const OpenSubtitlesException(
        'OpenSubtitles request failed. Try again.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<List<int>> _downloadBytes(Uri start, {String? token}) async {
    Uri current = start;
    for (int hop = 0; hop < 4; hop++) {
      if (!NetworkAllowlist.isOpenSubtitlesDownload(current)) {
        throw const OpenSubtitlesException(
          'OpenSubtitles returned an untrusted download link.',
        );
      }
      final HttpClient client = _httpClientFactory();
      client.connectionTimeout = const Duration(seconds: 12);
      try {
        final HttpClientRequest request = await client.getUrl(current);
        request.followRedirects = false;
        request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
        request.headers.set('Api-Key', apiKey);
        if (token != null && token.isNotEmpty) {
          request.headers.set(
            HttpHeaders.authorizationHeader,
            'Bearer $token',
          );
        }
        final HttpClientResponse response = await request.close();
        if (response.statusCode >= 300 && response.statusCode < 400) {
          final String? location =
              response.headers.value(HttpHeaders.locationHeader);
          await response.drain<void>();
          if (location == null || location.trim().isEmpty) {
            throw const OpenSubtitlesException(
              'OpenSubtitles download redirect had no address.',
            );
          }
          current = current.resolve(location.trim());
          continue;
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          final String raw = await response.transform(utf8.decoder).join();
          throw OpenSubtitlesException(
            _messageForStatus(response.statusCode, raw),
            needsConfiguration: _needsConfigurationFor(response.statusCode),
          );
        }
        final List<int> bytes = <int>[];
        await for (final List<int> chunk in response) {
          bytes.addAll(chunk);
        }
        return bytes;
      } on SocketException {
        throw const OpenSubtitlesException(
          'Could not download the subtitle. Check the connection.',
        );
      } finally {
        client.close(force: true);
      }
    }
    throw const OpenSubtitlesException(
      'OpenSubtitles download redirected too many times.',
    );
  }

  OpenSubtitlesException _missingKey() => const OpenSubtitlesException(
        'OpenSubtitles API key required. Tap the key button in this sheet to '
        'add it once — no rebuild needed.',
        needsConfiguration: true,
      );

  bool _needsConfigurationFor(int status) {
    if (status != 401 && status != 403) return false;
    if (!isConfigured) return true;
    return !hasLogin;
  }

  String _messageForStatus(int status, String raw) {
    final String detail = _detail(raw);
    if (status == 401 || status == 403) {
      if (!isConfigured) {
        return 'OpenSubtitles API key required. Tap the key button in this '
            'sheet to add it once.';
      }
      if (!hasLogin) {
        return 'OpenSubtitles rejected this request. Check the API key, or '
            'add your free account username and password in the key dialog.'
            '${detail.isEmpty ? '' : ' $detail'}';
      }
      return 'OpenSubtitles rejected the API key or login.'
          '${detail.isEmpty ? '' : ' $detail'}';
    }
    if (status == 429) {
      return 'OpenSubtitles daily download limit reached. Try again later.';
    }
    return detail.isEmpty ? 'OpenSubtitles request failed ($status).' : detail;
  }

  static String _detail(String raw) {
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        final Object? message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } catch (_) {
      // Fall through to an empty detail.
    }
    return '';
  }

  static Map<String, Object?> _map(Object? value) {
    if (value is! Map) return <String, Object?>{};
    return <String, Object?>{
      for (final MapEntry<Object?, Object?> entry in value.entries)
        if (entry.key is String) entry.key! as String: entry.value,
    };
  }

  static String? _string(Object? value) {
    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static double? _double(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }
}
