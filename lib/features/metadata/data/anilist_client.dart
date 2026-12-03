import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'metadata_cache.dart';
import 'metadata_transport.dart';

/// Conservative client-side token bucket. AniList documents a per-minute
/// limit; the default here stays low and configurable in one place.
class TokenBucket {
  TokenBucket({
    this.capacity = 30,
    this.refillPerMinute = 30,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        _tokens = capacity.toDouble();

  final int capacity;
  final int refillPerMinute;
  final DateTime Function() _clock;
  double _tokens;
  DateTime? _last;

  double get tokens => _tokens;

  Duration delayFor() {
    _refill();
    if (_tokens >= 1) return Duration.zero;
    final double missing = 1 - _tokens;
    final double perSecond = refillPerMinute / 60;
    return Duration(milliseconds: (missing / perSecond * 1000).ceil());
  }

  void take() {
    _refill();
    if (_tokens >= 1) {
      _tokens -= 1;
      return;
    }
    _tokens = 0;
  }

  void _refill() {
    final DateTime now = _clock();
    if (_last == null) {
      _tokens = capacity.toDouble();
      _last = now;
      return;
    }
    final double seconds =
        now.difference(_last!).inMilliseconds / 1000.0;
    if (seconds <= 0) return;
    _tokens = min(
      capacity.toDouble(),
      _tokens + seconds * (refillPerMinute / 60),
    );
    _last = now;
  }
}

class AniListClient {
  AniListClient({
    required this.transport,
    required this.cache,
    TokenBucket? bucket,
    Future<void> Function(Duration)? sleep,
    this.maxRetries = 2,
  })  : bucket = bucket ?? TokenBucket(),
        _sleep = sleep ?? ((Duration d) => Future<void>.delayed(d));

  final MetadataTransport transport;
  final MetadataCacheStore cache;
  final TokenBucket bucket;
  final Future<void> Function(Duration) _sleep;
  final int maxRetries;

  final Map<String, Future<Map<String, dynamic>>> _inFlight =
      <String, Future<Map<String, dynamic>>>{};

  Future<Map<String, dynamic>> query(
    String document, {
    Map<String, dynamic> variables = const <String, dynamic>{},
    required String cacheKey,
    required Duration ttl,
    bool force = false,
  }) {
    final String key = '$cacheKey|${jsonEncode(variables)}';
    if (!force) {
      final Future<Map<String, dynamic>>? pending = _inFlight[key];
      if (pending != null) return pending;
    }
    final Future<Map<String, dynamic>> request = _query(
      document,
      variables: variables,
      cacheKey: key,
      ttl: ttl,
      force: force,
    );
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  Future<Map<String, dynamic>> _query(
    String document, {
    required Map<String, dynamic> variables,
    required String cacheKey,
    required Duration ttl,
    required bool force,
  }) async {
    final CacheEntry? cached = await cache.read(cacheKey);
    if (!force && cached != null && cached.isFresh) return cached.payload;
    final Duration wait = bucket.delayFor();
    if (wait > Duration.zero) await _sleep(wait);
    bucket.take();
    MetadataResponse? response;
    int attempt = 0;
    while (true) {
      try {
        response = await transport.post(
          Uri.https('graphql.anilist.co', '/'),
          jsonEncode(<String, Object>{
            'query': document,
            'variables': variables,
          }),
        );
        break;
      } on MetadataNetworkException catch (error) {
        if (error.statusCode == 429 && attempt < maxRetries) {
          attempt += 1;
          await _sleep(
            error.retryAfter ?? Duration(seconds: attempt.clamp(1, 60)),
          );
          continue;
        }
        if (cached != null) return cached.payload;
        rethrow;
      } on Object {
        if (cached != null) return cached.payload;
        rethrow;
      }
    }
    final Map<String, dynamic> json = response.json;
    final Object? errors = json['errors'];
    if (errors is List && errors.isNotEmpty) {
      if (cached != null) return cached.payload;
      throw MetadataNetworkException('AniList GraphQL error: $errors');
    }
    final Object? data = json['data'];
    if (data is! Map<String, dynamic>) {
      if (cached != null) return cached.payload;
      throw const MetadataNetworkException('AniList returned no data');
    }
    await cache.write(
      cacheKey,
      CacheEntry(savedAt: DateTime.now(), ttl: ttl, payload: data),
    );
    return data;
  }
}
