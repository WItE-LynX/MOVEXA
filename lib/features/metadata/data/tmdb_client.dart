import 'dart:async';
import 'dart:io';
import 'dart:math';

import '../../../core/diagnostics/tmdb_diagnostics.dart';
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

  /// TMDB serves the same v3 API from two official hosts. If one cannot be
  /// reached at the transport layer (for example an ISP blackhole), remember
  /// it for this client and fail over to the other host immediately instead
  /// of stalling every request behind the dead host.
  final Set<String> _unreachableHosts = <String>{};

  String _apiHost() => NetworkAllowlist.tmdbApiHosts.firstWhere(
        (String host) => !_unreachableHosts.contains(host),
        orElse: () => NetworkAllowlist.tmdbApiHosts.last,
      );

  /// Returns true when another untried host remains for an immediate retry.
  bool _failOverHost(String host) {
    final bool hasAlternative = NetworkAllowlist.tmdbApiHosts.any(
      (String candidate) =>
          candidate != host && !_unreachableHosts.contains(candidate),
    );
    if (!hasAlternative) {
      // Both hosts failed (for example the phone is offline). Forget the
      // failures so retries and later loads start from the preferred host.
      _unreachableHosts.clear();
      return false;
    }
    _unreachableHosts.add(host);
    return true;
  }

  /// Batch A6 follow-up: at most four sockets at once. The device reproduces
  /// SocketException bursts when all nine rails plus their genre lookups start
  /// together; queueing the rest trades a few milliseconds for fewer failures.
  static const int maxParallelRequests = 4;
  int _activeRequests = 0;
  final List<Completer<void>> _waitingSlots = <Completer<void>>[];

  Future<void> _acquireSlot() async {
    if (_activeRequests < maxParallelRequests) {
      _activeRequests += 1;
      return;
    }
    final Completer<void> waiter = Completer<void>();
    _waitingSlots.add(waiter);
    await waiter.future;
  }

  void _releaseSlot() {
    if (_waitingSlots.isNotEmpty) {
      // Hand this slot straight to the next waiter; the active count stays put.
      _waitingSlots.removeAt(0).complete();
      return;
    }
    if (_activeRequests > 0) _activeRequests -= 1;
  }

  Future<MetadataResponse> _send(
    Uri uri,
    Map<String, String> headers,
  ) async {
    await _acquireSlot();
    try {
      return await transport.get(uri, headers: headers);
    } finally {
      _releaseSlot();
    }
  }

  static const String _appendDetails =
      'credits,videos,images,recommendations,similar,external_ids,'
      'release_dates,content_ratings';

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String> query = const <String, String>{},
    required String cacheKey,
    required Duration ttl,
    bool force = false,
    bool? includeAdult,
  }) {
    final bool adult = includeAdult ?? false;
    final Map<String, String> params = <String, String>{
      ...query,
      'language': _language,
      'region': _region,
    };
    final bool searchOrDiscover =
        path.startsWith('discover/') || path.startsWith('search/');
    if (searchOrDiscover || adult) {
      params['include_adult'] = adult ? 'true' : 'false';
    }
    final String key =
        '$cacheKey${adult ? '|adult' : ''}|$_language|$_region';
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
    final Stopwatch cacheWatch = Stopwatch()..start();
    CacheEntry? cached;
    if (!force) {
      try {
        cached = await cache.read(key);
      } on Object {
        // A cache that cannot even be opened (for example, no space left to
        // recreate a trimmed folder) must behave like a cache miss.
        cached = null;
      }
    }
    final bool cacheable =
        cached != null && !cached.isOlderThan(TmdbConfig.maxCacheAge);
    if (cacheable) {
      TmdbDiagnostics.request(
        path: path,
        queryNames: query.keys,
        statusCode: 200,
        itemCount: _itemCount(cached.payload),
        elapsed: cacheWatch.elapsed,
        cache: cached.isFresh ? 'hit' : 'stale',
      );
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
    final Stopwatch watch = Stopwatch()..start();
    while (true) {
      final String host = _apiHost();
      try {
        final Uri uri = NetworkAllowlist.tmdbApi(path, query, host);
        final MetadataResponse response = await _send(
          uri,
          <String, String>{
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
        // TMDB always has a genre vocabulary; an empty list is a transient
        // failure, not data. Caching it for the collection TTL made a single
        // bad response look like "Genres" had been removed from the app.
        final bool emptyGenreList =
            path.startsWith('genre/') && _itemCount(json) == 0;
        if (!emptyGenreList) {
          try {
            await cache.write(
              key,
              CacheEntry(savedAt: DateTime.now(), ttl: ttl, payload: json),
            );
          } on Object {
            // A cache write is not part of the network result. A cleared or
            // unwritable cache must never blank a genre list or a rail that the
            // provider just answered successfully.
          }
        }
        TmdbDiagnostics.request(
          path: path,
          queryNames: query.keys,
          statusCode: response.statusCode,
          itemCount: _itemCount(json),
          elapsed: watch.elapsed,
          cache: 'miss',
          retries: attempt,
        );
        return json;
      } on MetadataNetworkException catch (error) {
        final bool retryable = _retryableStatus(error.statusCode);
        if (retryable && attempt < config.maxRetries) {
          attempt += 1;
          final Duration delay = error.statusCode == 429
              ? error.retryAfter ?? _backoff(attempt)
              : _backoff(attempt);
          TmdbDiagnostics.retry(
            path: path,
            statusCode: error.statusCode ?? 0,
            attempt: attempt - 1,
            delay: delay,
            rateLimited: error.statusCode == 429,
          );
          await _sleep(delay);
          continue;
        }
        TmdbDiagnostics.request(
          path: path,
          queryNames: query.keys,
          statusCode: error.statusCode ?? 0,
          itemCount: 0,
          elapsed: watch.elapsed,
          cache: 'miss',
          retries: attempt,
          error: _errorClass(error),
        );
        throw _safe(error);
      } on Object catch (error) {
        // SocketException, TimeoutException and HttpException are transient on
        // a phone that just woke its radio; retry them with the same budget.
        // A transport failure can also mean this host is blocked, so try the
        // other official host once before spending retry backoff.
        if (_retryableTransportError(error) && _failOverHost(host)) {
          TmdbDiagnostics.retry(
            path: path,
            statusCode: 0,
            attempt: attempt,
            delay: Duration.zero,
          );
          continue;
        }
        if (_retryableTransportError(error) && attempt < config.maxRetries) {
          attempt += 1;
          final Duration delay = _backoff(attempt);
          TmdbDiagnostics.retry(
            path: path,
            statusCode: 0,
            attempt: attempt - 1,
            delay: delay,
          );
          await _sleep(delay);
          continue;
        }
        TmdbDiagnostics.request(
          path: path,
          queryNames: query.keys,
          statusCode: 0,
          itemCount: 0,
          elapsed: watch.elapsed,
          cache: 'miss',
          retries: attempt,
          error: _transportErrorClass(error),
        );
        throw _safe(
          MetadataNetworkException('TMDB request failed: ${error.runtimeType}'),
        );
      }
    }
  }

  static bool _retryableStatus(int? statusCode) {
    if (statusCode == null) return false;
    return statusCode == 429 || statusCode >= 500;
  }

  static bool _retryableTransportError(Object error) {
    return error is TimeoutException ||
        error is SocketException ||
        error is HttpException ||
        error is HandshakeException;
  }

  static String _transportErrorClass(Object error) {
    if (error is TimeoutException) return 'timeout';
    if (error is SocketException) return 'socket';
    if (error is HttpException) return 'http';
    if (error is HandshakeException) return 'tls';
    return error.runtimeType.toString();
  }

  static String _errorClass(MetadataNetworkException error) {
    if (error.statusCode == 429) return 'http-429';
    if (error.statusCode != null) return 'http-${error.statusCode}';
    return error.message.contains('malformed') ? 'json' : 'network';
  }

  static int _itemCount(Map<String, dynamic> json) {
    final Object? results = json['results'];
    if (results is List) return results.length;
    final Object? genres = json['genres'];
    if (genres is List) return genres.length;
    final Object? episodes = json['episodes'];
    if (episodes is List) return episodes.length;
    return 1;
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
    bool includeAdult = false,
  }) async {
    final Map<String, dynamic> json = await getJson(
      'trending/$mediaType/$window',
      query: <String, String>{'page': '$page'},
      cacheKey: 'trending:$mediaType:$window:$page',
      ttl: TmdbConfig.listTtl,
      includeAdult: includeAdult,
    );
    return TmdbPage.fromJson(
      json,
      mediaType: mediaType == 'all' ? null : mediaType,
    );
  }

  Future<TmdbPage> movieList(
    String list, {
    int page = 1,
    bool includeAdult = false,
  }) async {
    final Map<String, dynamic> json = await getJson(
      'movie/$list',
      query: <String, String>{'page': '$page'},
      cacheKey: 'movie:$list:$page',
      ttl: TmdbConfig.listTtl,
      includeAdult: includeAdult,
    );
    return TmdbPage.fromJson(json, mediaType: 'movie');
  }

  Future<TmdbPage> tvList(
    String list, {
    int page = 1,
    bool includeAdult = false,
  }) async {
    final Map<String, dynamic> json = await getJson(
      'tv/$list',
      query: <String, String>{'page': '$page'},
      cacheKey: 'tv:$list:$page',
      ttl: TmdbConfig.listTtl,
      includeAdult: includeAdult,
    );
    return TmdbPage.fromJson(json, mediaType: 'tv');
  }

  Future<TmdbPage> discover(
    String mediaType, {
    Map<String, String> filters = const <String, String>{},
    String sort = 'popularity.desc',
    int page = 1,
    bool includeAdult = false,
  }) async {
    final Map<String, String> query = <String, String>{
      ...filters,
      'sort_by': sort,
      'page': '$page',
    };
    final Map<String, dynamic> json = await getJson(
      'discover/$mediaType',
      query: query,
      cacheKey: 'discover:$mediaType:$sort:$page:${_fingerprint(filters)}',
      ttl: TmdbConfig.listTtl,
      includeAdult: includeAdult,
    );
    return TmdbPage.fromJson(json, mediaType: mediaType);
  }

  Future<TmdbPage> search(
    String query, {
    int page = 1,
    bool includeAdult = false,
  }) async {
    final Map<String, dynamic> json = await getJson(
      'search/multi',
      query: <String, String>{
        'query': query,
        'page': '$page',
      },
      cacheKey: 'search:$query:$page',
      ttl: TmdbConfig.listTtl,
      includeAdult: includeAdult,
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
