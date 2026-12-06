import 'package:flutter/foundation.dart';

/// Batch A6 follow-up: temporary, release-free diagnostics for TMDB loading.
///
/// The logger records endpoint paths and query parameter *names* only. It never
/// receives or prints an Authorization header, token, request body or response
/// body. Image logs record only the host, size segment and outcome.
///
/// All entry points return immediately in release builds (`kReleaseMode` is a
/// compile-time constant, so the calls and their string work tree-shake out).
class TmdbDiagnostics {
  const TmdbDiagnostics._();

  static const bool enabled = !kReleaseMode;

  /// Test hook. Production uses [debugPrint].
  @visibleForTesting
  static void Function(String line)? sink;

  static final Set<String> _seenImages = <String>{};
  static final Set<String> _seenBlocked = <String>{};

  static void _emit(String line) {
    if (!enabled) return;
    final void Function(String line)? hook = sink;
    if (hook != null) {
      hook(line);
      return;
    }
    debugPrint(line);
  }

  static void request({
    required String path,
    required Iterable<String> queryNames,
    required int statusCode,
    required int itemCount,
    required Duration elapsed,
    required String cache,
    int retries = 0,
    int? retryAfterSeconds,
    String? error,
  }) {
    if (!enabled) return;
    final List<String> names = queryNames.toList(growable: false)..sort();
    final StringBuffer line = StringBuffer('MOVEXA_TMDB request ')
      ..write('path=$path ')
      ..write('params=${names.join(',')} ')
      ..write('status=$statusCode ')
      ..write('items=$itemCount ')
      ..write('duration=${elapsed.inMilliseconds}ms ')
      ..write('cache=$cache');
    if (retries > 0) line.write(' retries=$retries');
    if (retryAfterSeconds != null) {
      line.write(' retryAfter=${retryAfterSeconds}s');
    }
    if (error != null && error.isNotEmpty) line.write(' error=$error');
    _emit(line.toString());
  }

  static void retry({
    required String path,
    required int statusCode,
    required int attempt,
    required Duration delay,
    bool rateLimited = false,
  }) {
    if (!enabled) return;
    _emit(
      'MOVEXA_TMDB request path=$path status=$statusCode '
      'retry=${attempt + 1} delay=${delay.inMilliseconds}ms '
      'rateLimited=$rateLimited',
    );
  }

  static void rail({
    required String railId,
    required String chipId,
    required String state,
    int itemCount = 0,
    String? reason,
  }) {
    if (!enabled) return;
    final StringBuffer line = StringBuffer('MOVEXA_TMDB rail ')
      ..write('id=$railId ')
      ..write('chip=$chipId ')
      ..write('state=$state ')
      ..write('items=$itemCount');
    if (reason != null && reason.isNotEmpty) line.write(' reason=$reason');
    _emit(line.toString());
  }

  static void image({
    required String? url,
    required bool success,
    String? errorClass,
  }) {
    if (!enabled || url == null || url.isEmpty) return;
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return;
    final List<String> segments = uri.pathSegments;
    final String size = segments.length > 2 ? segments[2] : '';
    final String key = '$url|$success|$errorClass';
    if (!_seenImages.add(key)) return;
    if (_seenImages.length > 4000) _seenImages.clear();
    final StringBuffer line = StringBuffer('MOVEXA_TMDB image ')
      ..write('host=${uri.host} ')
      ..write('size=$size ');
    if (success) {
      line.write('result=success');
    } else {
      line.write('result=error class=${errorClass ?? 'unknown'}');
    }
    _emit(line.toString());
  }

  static void imageBlocked({
    required String? url,
    required String reason,
  }) {
    if (!enabled || url == null || url.isEmpty) return;
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return;
    final List<String> segments = uri.pathSegments;
    final String size = segments.length > 2 ? segments[2] : '';
    final String key = '$url|$reason';
    if (!_seenBlocked.add(key)) return;
    if (_seenBlocked.length > 4000) _seenBlocked.clear();
    _emit(
      'MOVEXA_TMDB image host=${uri.host} size=$size '
      'result=blocked reason=$reason',
    );
  }
}
