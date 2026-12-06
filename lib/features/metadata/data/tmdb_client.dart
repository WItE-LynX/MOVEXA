import 'dart:async';
import 'dart:math';

import '../../../core/network/network_allowlist.dart';
import 'anilist_client.dart';
import 'metadata_cache.dart';
import 'metadata_transport.dart';
import 'tmdb_config.dart';
import 'tmdb_models.dart';

/// Batch A6 CR-73: the single TMDB HTTP client.
///
/// One token bucket (default 20 req/s), one cache, one in-flight map. The
/// Authorization value is never part of a URL, cache key, message or log line.
class TmdbClient {
  TmdbClient({
    required this.config,
    required this.transport,
    required this.cache,
    TokenBucket? bucket,
    Future<void> Function(Duration)? sleep,
    Random? random,
  })  : _language = config.language,
        _region = config.region,
        bucket = bucket ??
            TokenBucket(
              capacity: config.rateLimitPerSecond,
              refillPerMinute: config.rateLimitPerSecond * 60,
            ),
        _sleep =
            sleep ?? ((Duration duration) => Future<void>.delayed(duration)),
        _random = random ?? Random();

  final TmdbConfig config;
  final MetadataTransport transport;
  final MetadataCacheStore cache;
  final TokenBucket bucket;
  final Future<void> Function(Duration) _sleep;
  final Random _random;

  /// CR-76: the locale can change from Settings without rebuilding the client.
  /// Every request reads these values and the cache key includes them.
  String _language;
  String _region;

  String get language => _language;
  String get region => _region;

  void updateLocale({required String language, required String region}) {
    final String nextRegion = region.trim().toUpperCase();
    if (language.trim().isEmpty ||
        !RegExp(r'^[A-Z]{2}$').hasMatch(nextRegion)) {
      return;
    }
    _language = language.trim();
    _region = nextRegion;
  }

  final Map<String, Future<Map<String, dynamic>>> _inFlight =
      <String, Future<Map<String, dynamic>>>{};

  static const String _appendDetails =
      'credits,videos,images,recommendations,similar,external_ids,'
      'release_dates,content_ratings';

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String> query = const <String, String>{},
    required String cacheKey,
    required Duration ttl,
    bool force = false,
  }) {
    final Map<String, String> params = <String, String>{
      ...query,
      'language': _language,
      'region': _region,
    };
    if (path.startsWith('discover/') || path.startsWith('search/')) {
      params['include_adult'] = 'false';
    }
    final String key = '$cacheKey|$_language|$_region';
    if (!force) {
      final Future<Map<String, dynamic>>? pending = _inFlight[key];
      if (pending != null) return pending;
    }
    final Future<Map<String, dynamic>> request = _load(
      path,
      params,
      key: key,
      ttl: ttl,
      force: force,
    );
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  Future<Map<String, dynamic>> _load(
    String path,
    Map<String, String> query, {
    required String key,
    required Duration ttl,
    required bool force,
  }) async {
    final CacheEntry? cached = force ? null : await cache.read(key);
    final bool cacheable =
        cached != null && !cached.isOlderThan(TmdbConfig.maxCacheAge);
    if (cacheable) {
      if (cached.isFresh) return cached.payload;
      // Stale-while-revalidate: serve the cached list now and refresh behind
      // the UI. A failed refresh leaves the old payload in place.
      unawaited(
        _fetch(path, query, key: key, ttl: ttl)
            .then<void>((Map<String, dynamic> _) {})
            .catchError((Object _) {}),
      );
      return cached.payload;
    }
    return _fetch(path, query, key: key, ttl: ttl);
  }

  Future<Map<String, dynamic>> _fetch(
    String path,
    Map<String, String> query, {
    required String key,
    required Duration ttl,
  }) async {
    final Duration wait = bucket.delayFor();
    if (wait > Duration.zero) await _sleep(wait);
    bucket.take();
    int attempt = 0;
    while (true) {
      try {
        final Uri uri = NetworkAllowlist.tmdbApi(path, query);
        final MetadataResponse response = await transport.get(
          uri,
          headers: <String, String>{
            'Authorization': 'Bearer ${config.readToken}',
            'Accept': 'application/json',
          },
        );
        if (response.statusCode == 429) {
          throw MetadataNetworkException(
            'TMDB rate limit',
            statusCode: 429,
            retryAfter: _retryAfter(response.headers),
          );
        }
        if (response.statusCode >= 300) {
          throw MetadataNetworkException(
            'TMDB request failed (${response.statusCode})',
            statusCode: response.statusCode,
            retryAfter: _retryAfter(response.headers),
          );
        }
        final Map<String, dynamic> json;
        try {
          json = response.json;
        } on Object {
          throw const MetadataNetworkException(
            'TMDB returned malformed metadata',
          );
        }
        await cache.write(
          key,
          CacheEntry(savedAt: DateTime.now(), ttl: ttl, payload: json),
        );
        return json;
      } on MetadataNetworkException catch (error) {
        if (error.statusCode == 429 && attempt < config.maxRetries) {
          attempt += 1;
          await _sleep(error.retryAfter ?? _backoff(attempt));
          continue;
        }
        throw _safe(error);
      } on Object catch (error) {
        throw _safe(
          MetadataNetworkException('TMDB request failed: ${error.runtimeType}'),
        );
      }
    }
  }

  Duration _backoff(int attempt) {
    final int base = 500 * (1 << (attempt - 1).clamp(0, 5));
    final int jitter = _random.nextInt(250);
    return Duration(milliseconds: base + jitter);
  }

  Duration? _retryAfter(Map<String, String> headers) {
    final int? seconds = int.tryParse(headers['retry-after'] ?? '');
    if (seconds == null) return null;
    return Duration(seconds: seconds.clamp(1, 60));
  }

  MetadataNetworkException _safe(MetadataNetworkException error) {
    final String token = config.readToken.trim();
    final String message = token.isEmpty
        ? error.message
        : error.message.replaceAll(token, '<redacted>');
    return MetadataNetworkException(
      message,
      statusCode: error.statusCode,
      retryAfter: error.retryAfter,
    );
  }

  // ---------------------------------------------------------------------------
  // Typed endpoints used by TmdbProvider.
  // ---------------------------------------------------------------------------

  Future<TmdbPage> trending(
    String mediaType, {
    String window = 'day',
    int page = 1,
  }) async {
    final Map<String, dynamic> json = await getJson(
      'trending/$mediaType/$window',
      query: <String, String>{'page': '$page'},
      cacheKey: 'trending:$mediaType:$window:$page',
      ttl: TmdbConfig.listTtl,
    );
    return TmdbPage.fromJson(
      json,
      mediaType: mediaType == 'all' ? null : mediaType,
    );
  }

  Future<TmdbPage> movieList(String list, {int page = 1}) async {
    final Map<String, dynamic> json = await getJson(
      'movie/$list',
      query: <String, String>{'page': '$page'},
      cacheKey: 'movie:$list:$page',
      ttl: TmdbConfig.listTtl,
    );
    return TmdbPage.fromJson(json, mediaType: 'movie');
  }

  Future<TmdbPage> tvList(String list, {int page = 1}) async {
    final Map<String, dynamic> json = await getJson(
      'tv/$list',
      query: <String, String>{'page': '$page'},
      cacheKey: 'tv:$list:$page',
      ttl: TmdbConfig.listTtl,
    );
    return TmdbPage.fromJson(json, mediaType: 'tv');
  }

  Future<TmdbPage> discover(
    String mediaType, {
    Map<String, String> filters = const <String, String>{},
    String sort = 'popularity.desc',
    int page = 1,
  }) async {
    final Map<String, String> query = <String, String>{
      ...filters,
      'sort_by': sort,
      'page': '$page',
      'include_adult': 'false',
    };
    final Map<String, dynamic> json = await getJson(
      'discover/$mediaType',
      query: query,
      cacheKey: 'discover:$mediaType:$sort:$page:${_fingerprint(filters)}',
      ttl: TmdbConfig.listTtl,
    );
    return TmdbPage.fromJson(json, mediaType: mediaType);
  }

  Future<TmdbPage> search(String query, {int page = 1}) async {
    final Map<String, dynamic> json = await getJson(
      'search/multi',
      query: <String, String>{
        'query': query,
        'page': '$page',
        'include_adult': 'false',
      },
      cacheKey: 'search:$query:$page',
      ttl: TmdbConfig.listTtl,
    );
    return TmdbPage.fromJson(json);
  }

  Future<TmdbTitleDetails> details(int id, {required bool isMovie}) async {
    final String type = isMovie ? 'movie' : 'tv';
    final Map<String, dynamic> json = await getJson(
      '$type/$id',
      query: <String, String>{'append_to_response': _appendDetails},
      cacheKey: 'details:$type:$id',
      ttl: TmdbConfig.detailsTtl,
    );
    return TmdbTitleDetails.fromJson(
      json,
      isMovie: isMovie,
      region: _region,
    );
  }

  Future<TmdbSeasonDetails> season(int tvId, int seasonNumber) async {
    final Map<String, dynamic> json = await getJson(
      'tv/$tvId/season/$seasonNumber',
      cacheKey: 'season:$tvId:$seasonNumber',
      ttl: TmdbConfig.detailsTtl,
    );
    return TmdbSeasonDetails.fromJson(json);
  }

  /// CR-73: optional episode lookup for the details screen. Returns null when
  /// TMDB has no such episode instead of inventing a placeholder.
  Future<TmdbEpisode?> episode(
    int tvId,
    int seasonNumber,
    int episodeNumber,
  ) async {
    final Map<String, dynamic> json = await getJson(
      'tv/$tvId/season/$seasonNumber/episode/$episodeNumber',
      cacheKey: 'episode:$tvId:$seasonNumber:$episodeNumber',
      ttl: TmdbConfig.detailsTtl,
    );
    return TmdbEpisode.fromJson(json);
  }

  Future<TmdbConfiguration> configuration() async {
    final Map<String, dynamic> json = await getJson(
      'configuration',
      cacheKey: 'configuration',
      ttl: TmdbConfig.collectionTtl,
    );
    return TmdbConfiguration.fromJson(json);
  }

  Future<List<TmdbGenre>> genres({required bool isMovie}) async {
    final String type = isMovie ? 'movie' : 'tv';
    final Map<String, dynamic> json = await getJson(
      'genre/$type/list',
      cacheKey: 'genres:$type',
      ttl: TmdbConfig.collectionTtl,
    );
    final List<TmdbGenre> out = <TmdbGenre>[];
    final Object? raw = json['genres'];
    if (raw is List) {
      for (final Object? item in raw) {
        final TmdbGenre? genre = TmdbGenre.fromJson(item);
        if (genre != null) out.add(genre);
      }
    }
    return out;
  }

  String _fingerprint(Map<String, String> values) {
    final List<String> keys = values.keys.toList()..sort();
    return <String>[for (final String key in keys) '$key=${values[key]}']
        .join('&');
  }
}
