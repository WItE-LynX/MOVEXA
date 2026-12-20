import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';

import 'extension_host.dart';
import 'movexa_js_bootstrap.dart';

/// Dart host for MOVEXA's JavaScript providers.
///
/// One `flutter_js` QuickJS runtime hosts every installed provider as
/// `globalThis.__providers[<id>]`. Provider calls are serialized onto a single
/// queue (QuickJS is single-threaded and non-reentrant), while fetch, crypto,
/// timer and console callbacks are serviced by Dart through the bootstrap's
/// message channels. Provider files live under the app support directory at
/// `movexa/providers/<sourceId>.js`; provider tokens returned to the rest of
/// the app have the form `movexa:<sourceId>`.
class MovexaHost {
  MovexaHost._();

  static final MovexaHost instance = MovexaHost._();

  /// The four channels the JS bootstrap talks back on.
  static const List<String> channels = <String>[
    'fetch',
    'console',
    'crypto',
    'timer',
  ];

  static const String providerPrefix = 'movexa:';
  static const int maxFetchBytes = 12 * 1024 * 1024;
  static const int maxProviderBytes = 8 * 1024 * 1024;
  static const int maxFetchTimeoutMs = 25000;
  static const String defaultUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36';

  /// MOVEXA providers run in the Android app only, matching the other hosts.
  static bool get supported => Platform.isAndroid;

  static String providerToken(String sourceId) => '$providerPrefix$sourceId';

  static bool isMovexaProvider(String provider) =>
      provider.startsWith(providerPrefix);

  /// True when [path] points at a provider file inside `movexa/providers/`.
  static bool isMovexaPath(String path) {
    final String normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.endsWith('.js') &&
        normalized.contains('/movexa/providers/');
  }

  static String _sourceIdOf(String provider) {
    return provider.startsWith(providerPrefix)
        ? provider.substring(providerPrefix.length)
        : provider;
  }

  static String _linkKey(String provider, String data) => '$provider\u0000$data';

  JavascriptRuntime? _runtime;
  Future<void> _callQueue = Future<void>.value();
  final Map<String, Map<String, Object?>> _infoCache =
      <String, Map<String, Object?>>{};
  final Map<String, ExtensionLinks> _linkResults = <String, ExtensionLinks>{};

  // -------------------------------------------------------------------------
  // Install / load / uninstall
  // -------------------------------------------------------------------------

  /// Downloads, verifies, stores and loads a provider `.js` file.
  ///
  /// [name] carries the provider id from the repository manifest. When absent
  /// the id is derived from the file name in [url].
  Future<List<ExtensionProvider>> install({
    required String url,
    String? sha256,
    String? name,
  }) async {
    _ensureSupported();
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const FormatException('Provider URL must be a full http(s) URL.');
    }
    String id = _sanitizeId(name ?? '');
    if (id.isEmpty) {
      id = _sanitizeId(
        _fileStem(uri.pathSegments.isEmpty ? '' : uri.pathSegments.last),
      );
    }
    if (id.isEmpty) {
      throw const FormatException('The provider id is missing.');
    }
    final List<int> bytes = await _downloadProvider(uri);
    final String? expected = sha256?.trim();
    if (expected != null && expected.isNotEmpty) {
      final String want = expected
          .toLowerCase()
          .replaceFirst(RegExp(r'^sha256-'), '')
          .trim();
      final String actual = movexaSha256Bytes(bytes);
      if (want.isNotEmpty && want != actual) {
        throw StateError('Provider checksum did not match.');
      }
    }
    final Directory dir = await _providersDirectory();
    final String path = '${dir.path}${Platform.pathSeparator}$id.js';
    final File tmp = File('$path.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    try {
      await tmp.rename(path);
    } catch (_) {
      final File target = File(path);
      if (await target.exists()) await target.delete();
      await tmp.rename(path);
    }
    final String js = utf8.decode(bytes, allowMalformed: true);
    try {
      return await _loadSource(id, js, path);
    } catch (_) {
      try {
        await File(path).delete();
      } catch (_) {}
      rethrow;
    }
  }

  /// Loads a stored provider file and returns its registered provider token.
  Future<List<ExtensionProvider>> load(String path) async {
    _ensureSupported();
    if (!isMovexaPath(path)) {
      throw StateError('Not a MOVEXA provider file.');
    }
    final String stem = _fileStem(path.replaceAll('\\', '/').split('/').last);
    final String id = _sanitizeId(stem);
    if (id.isEmpty) throw StateError('The provider file name is invalid.');
    final String js;
    try {
      js = await File(path).readAsString();
    } catch (_) {
      throw StateError('Could not read the provider file.');
    }
    return _loadSource(id, js, path);
  }

  Future<void> uninstall(String path) async {
    final String normalized = path.replaceAll('\\', '/');
    final String file = normalized.split('/').last;
    if (file.toLowerCase().endsWith('.js')) {
      final String id = _sanitizeId(file.substring(0, file.length - 3));
      _infoCache.remove(id);
      final String prefix = '${providerToken(id)}\u0000';
      _linkResults.removeWhere((String key, _) => key.startsWith(prefix));
      if (_runtime != null && id.isNotEmpty) {
        _post('try { delete globalThis.__providers[${jsonEncode(id)}]; } '
            'catch (e) {}');
      }
    }
    try {
      final File f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // The file may already be gone; clearing local state is enough.
    }
  }

  // -------------------------------------------------------------------------
  // Provider calls
  // -------------------------------------------------------------------------

  Future<ExtensionHomePage?> homePage({
    required String provider,
    required String data,
    int page = 1,
    bool silent = true,
  }) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    final String rowId = data.trim();
    return _serialized(() async {
      if (rowId.isEmpty) {
        if (page > 1) return const ExtensionHomePage();
        try {
          final String raw = await _callUnlocked(
            sourceId,
            'getHome',
            <Object?>[
              <String, Object?>{'category': 'sub'},
            ],
            timeout: const Duration(seconds: 30),
          );
          final ExtensionHomePage parsed = movexaParseHomePage(
            _decodeJson(raw),
            provider,
            hasNext: false,
          );
          if (parsed.lists.isNotEmpty) return parsed;
        } catch (e) {
          if (!_isMissingMethod(e, 'getHome')) {
            debugPrint('[movexa] getHome failed for $sourceId: $e');
          }
        }
        // Providers without getHome (or whose home feed came back empty) can
        // still contribute a Popular row when they expose popular().
        try {
          final String raw = await _callUnlocked(
            sourceId,
            'popular',
            <Object?>[
              <String, Object?>{'page': 1, 'category': 'sub'},
            ],
            timeout: const Duration(seconds: 20),
          );
          final Object? decoded = _decodeJson(raw);
          final List<ExtensionSearchResult> items = movexaParseSearchResults(
            decoded is Map ? (decoded['items'] ?? decoded['results']) : decoded,
            provider,
          );
          if (items.isNotEmpty) {
            return ExtensionHomePage(
              lists: <ExtensionHomeList>[
                ExtensionHomeList(name: 'Popular', items: items),
              ],
            );
          }
        } catch (_) {
          // No home feed available; the caller shows an empty state.
        }
        return const ExtensionHomePage();
      }
      // Non-empty data selects a paged row via getHomePage(rowId, page, opts).
      try {
        final String raw = await _callUnlocked(
          sourceId,
          'getHomePage',
          <Object?>[
            rowId,
            page,
            <String, Object?>{'category': 'sub'},
          ],
          timeout: const Duration(seconds: 20),
        );
        final Object? decoded = _decodeJson(raw);
        final Object? list = decoded is Map
            ? (decoded['items'] ?? decoded['results'])
            : decoded;
        final List<ExtensionSearchResult> items =
            movexaParseSearchResults(list, provider);
        if (items.isEmpty) return const ExtensionHomePage();
        return ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(name: rowId, items: items),
          ],
          hasNext: items.length >= 20,
        );
      } catch (_) {
        // Missing getHomePage or a failed page simply ends the row.
        return const ExtensionHomePage();
      }
    });
  }

  Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    return _serialized(() async {
      final String raw = await _callUnlocked(
        sourceId,
        'search',
        <Object?>[
          query,
          1,
          <String, Object?>{'category': ''},
        ],
        timeout: const Duration(seconds: 20),
      );
      return movexaParseSearchResults(_decodeJson(raw), provider);
    });
  }

  Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    return _serialized(() async {
      Object? detail;
      Object? detailError;
      try {
        final String raw = await _callUnlocked(
          sourceId,
          'getDetail',
          <Object?>[
            url,
            <String, Object?>{'category': 'sub'},
          ],
          timeout: const Duration(seconds: 30),
        );
        detail = _decodeJson(raw);
      } catch (e) {
        detailError = e;
      }
      Object? episodes;
      final bool detailHasEpisodes = detail is Map &&
          detail['episodes'] is List &&
          (detail['episodes'] as List).isNotEmpty;
      if (!detailHasEpisodes) {
        try {
          final String raw = await _callUnlocked(
            sourceId,
            'getEpisodes',
            <Object?>[
              url,
              <String, Object?>{'category': 'sub'},
            ],
            timeout: const Duration(seconds: 20),
          );
          episodes = _decodeJson(raw);
        } catch (e) {
          if (detail is! Map) {
            throw detailError ?? e;
          }
        }
      }
      if (detail is! Map && episodes == null) {
        throw detailError ?? StateError('$sourceId.getDetail returned no data');
      }
      return movexaParseMedia(
        detail,
        provider: provider,
        url: url,
        name: name,
        episodesFallback: episodes,
      );
    });
  }

  Future<ExtensionLinks> links({
    required String provider,
    required String data,
    bool fast = false,
    bool silent = false,
  }) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    final ExtensionLinks result = await _serialized(() async {
      final String raw = await _callUnlocked(
        sourceId,
        'getVideoSources',
        <Object?>[data, fast],
        timeout: const Duration(seconds: 60),
      );
      return movexaParseLinks(_decodeJson(raw));
    });
    _linkResults[_linkKey(provider, data)] = result;
    return result;
  }

  Future<ExtensionLinks> pollLinks({
    required String provider,
    required String data,
  }) async {
    return _linkResults[_linkKey(provider, data)] ??
        const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
          completed: true,
          done: true,
        );
  }

  Future<void> cancelLinks({
    required String provider,
    required String data,
  }) async {
    _linkResults.remove(_linkKey(provider, data));
  }

  /// Clears cached resolve state for one provider. MOVEXA providers keep no
  /// native settings or cookie jar, so this only drops cached links.
  Future<bool> resetData({required String provider}) async {
    final String prefix = '$provider\u0000';
    _linkResults.removeWhere((String key, _) => key.startsWith(prefix));
    return true;
  }

  /// MOVEXA JavaScript providers have no native settings screen yet.
  Future<bool> hasSettings({required String provider}) async => false;

  Future<bool> openSettings({
    required String provider,
    String? title,
  }) async =>
      false;

  Future<String?> sourceUrl(String provider) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    return _serialized(() async {
      try {
        final Map<String, Object?> info = await _getInfoUnlocked(sourceId);
        return _text(info['baseUrl']) ?? _text(info['site']) ?? _text(info['url']);
      } catch (_) {
        return null;
      }
    });
  }

  Future<String?> sourceName(String provider) async {
    _ensureSupported();
    final String sourceId = _sourceIdOf(provider);
    return _serialized(() async {
      try {
        final Map<String, Object?> info = await _getInfoUnlocked(sourceId);
        return _text(info['name']) ?? sourceId;
      } catch (_) {
        return sourceId;
      }
    });
  }

  // -------------------------------------------------------------------------
  // Runtime wiring
  // -------------------------------------------------------------------------

  void _ensureSupported() {
    if (!supported) {
      throw UnsupportedError('MOVEXA providers run on Android only.');
    }
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _callQueue = _callQueue.then<void>((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  JavascriptRuntime _ensureRuntime() {
    final JavascriptRuntime? existing = _runtime;
    if (existing != null) return existing;
    final JavascriptRuntime rt = getJavascriptRuntime(xhr: false);
    for (final String channel in channels) {
      rt.onMessage(channel, (dynamic raw) {
        // Never do work re-entrantly inside sendMessage: the callback fires
        // while evaluate() still owns the JS engine lock.
        scheduleMicrotask(() => _onChannel(channel, raw));
      });
    }
    final JsEvalResult shim = rt.evaluate(kMovexaClearTimeoutShim);
    if (shim.isError) {
      rt.dispose();
      throw StateError('MOVEXA JS timer shim failed: ${shim.stringResult}');
    }
    final JsEvalResult boot = rt.evaluate(kMovexaJsBootstrap);
    if (boot.isError) {
      rt.dispose();
      throw StateError('MOVEXA JS bootstrap failed: ${boot.stringResult}');
    }
    _runtime = rt;
    return rt;
  }

  void _post(String js) {
    final JavascriptRuntime? rt = _runtime;
    if (rt == null) return;
    try {
      rt.evaluate(js);
    } catch (e) {
      debugPrint('[movexa-js] post failed: $e');
    }
  }

  void _onChannel(String channel, dynamic raw) {
    switch (channel) {
      case 'fetch':
        unawaited(_onFetch(raw));
        return;
      case 'console':
        _onConsole(raw);
        return;
      case 'crypto':
        _onCrypto(raw);
        return;
      case 'timer':
        _onTimer(raw);
        return;
    }
  }

  Future<List<ExtensionProvider>> _loadSource(
    String sourceId,
    String js,
    String path,
  ) {
    return _serialized(() async {
      final JavascriptRuntime rt = _ensureRuntime();
      final JsEvalResult result =
          rt.evaluate(wrapMovexaProviderSource(sourceId, js));
      if (result.isError) {
        throw StateError('Provider eval failed for $sourceId: '
            '${result.stringResult}');
      }
      _infoCache.remove(sourceId);
      final Map<String, Object?> info = await _getInfoUnlocked(sourceId);
      return <ExtensionProvider>[
        ExtensionProvider(
          name: providerToken(sourceId),
          pluginPath: path,
          mainUrl: _text(info['baseUrl']) ??
              _text(info['site']) ??
              _text(info['url']),
          lang: _text(info['lang']) ?? _text(info['language']),
          types: _types(info['type'] ?? info['types']),
        ),
      ];
    });
  }

  Future<Map<String, Object?>> _getInfoUnlocked(String sourceId) async {
    final Map<String, Object?>? cached = _infoCache[sourceId];
    if (cached != null) return cached;
    final Map<String, Object?> fallback = <String, Object?>{
      'name': sourceId,
    };
    String raw;
    try {
      raw = await _callUnlocked(
        sourceId,
        'getInfo',
        const <Object?>[],
        timeout: const Duration(seconds: 10),
      );
    } catch (e) {
      // Older/looser providers may omit getInfo, return nothing, or throw
      // from a half-implemented getInfo. The provider file itself evaluated
      // and registered fine, so keep the install usable with a shell instead
      // of failing the whole download.
      if (!_isMissingMethod(e, 'getInfo')) {
        debugPrint('[movexa] getInfo failed for $sourceId: $e');
      }
      _infoCache[sourceId] = fallback;
      return fallback;
    }
    Object? decoded;
    try {
      decoded = _decodeJson(raw);
    } catch (_) {
      decoded = null;
    }
    if (decoded is! Map) {
      _infoCache[sourceId] = fallback;
      return fallback;
    }
    final Map<String, Object?> info = decoded.map(
      (Object? key, Object? value) => MapEntry('$key', value),
    );
    _infoCache[sourceId] = info;
    return info;
  }

  /// Evaluates [expr] and, when it returns a JS Promise, waits for it while
  /// pumping QuickJS pending jobs.
  ///
  /// `flutter_js`'s own `handlePromise()` polls forever when a promise rejects
  /// with a non-`Future` error, leaking a 20 ms timer per failed provider call;
  /// QuickJS2 already exposes a JS Promise as a Dart Future, so we await that
  /// directly and pump jobs only until it settles or times out.
  Future<Object?> _awaitJsResult(String expr, Duration timeout) async {
    final JavascriptRuntime rt = _ensureRuntime();
    final JsEvalResult pending = rt.evaluate(expr);
    if (pending.isError) {
      throw StateError(_unwrapJsError(pending.stringResult));
    }
    final Object? raw = pending.rawResult;
    if (raw is! Future) return raw ?? pending.stringResult;
    final Timer pump = Timer.periodic(const Duration(milliseconds: 10), (_) {
      try {
        rt.executePendingJob();
      } catch (_) {}
    });
    try {
      return await raw.timeout(timeout);
    } finally {
      pump.cancel();
    }
  }

  Future<String> _callUnlocked(
    String sourceId,
    String method,
    List<Object?> args, {
    required Duration timeout,
  }) async {
    final String argsJson = jsonEncode(args);
    final String expr = '__callProviderT(${jsonEncode(sourceId)}, '
        '${jsonEncode(method)}, ${jsonEncode(argsJson)}, '
        '${timeout.inMilliseconds})';
    try {
      final Object? resolved = await _awaitJsResult(
        expr,
        timeout + const Duration(seconds: 2),
      );
      String value;
      if (resolved == null) {
        value = 'null';
      } else if (resolved is String) {
        value = resolved;
      } else {
        value = jsonEncode(resolved);
      }
      if (value.isEmpty || value == 'null') {
        throw StateError('$sourceId.$method returned null');
      }
      if (value.startsWith('"') && value.endsWith('"')) {
        try {
          final Object? unquoted = jsonDecode(value);
          if (unquoted is String) value = unquoted;
        } catch (_) {
          // Keep the raw string when it is not a JSON string literal.
        }
      }
      return value;
    } on TimeoutException {
      throw StateError('$method timed out after ${timeout.inSeconds}s');
    } on StateError {
      rethrow;
    } catch (error) {
      if (error is JsEvalResult) {
        throw StateError(_unwrapJsError(error.stringResult));
      }
      throw StateError(_cleanJsError('$error'));
    }
  }

  // -------------------------------------------------------------------------
  // Native channels
  // -------------------------------------------------------------------------

  Map<String, dynamic> _coerceMap(dynamic raw) {
    if (raw is String) {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    if (raw is Map) return Map<String, dynamic>.from(raw);
    throw FormatException(
      'Unexpected message payload type: ${raw.runtimeType}',
    );
  }

  Future<void> _onFetch(dynamic raw) async {
    String? id;
    HttpClient? client;
    try {
      final Map<String, dynamic> payload = _coerceMap(raw);
      id = payload['id'] as String?;
      final String urlText = '${payload['url'] ?? ''}';
      final Uri url = Uri.parse(urlText);
      if (url.scheme != 'http' && url.scheme != 'https') {
        throw FormatException('Unsupported URL scheme: ${url.scheme}');
      }
      final String method =
          ('${payload['method'] ?? 'GET'}').toUpperCase();
      final Map<String, String> headers = <String, String>{};
      final Object? rawHeaders = payload['headers'];
      if (rawHeaders is Map) {
        rawHeaders.forEach((Object? key, Object? value) {
          if (value != null) headers['$key'] = '$value';
        });
      }
      final Object? body = payload['body'];
      final int requestedMs = (payload['timeoutMs'] as num?)?.toInt() ?? 0;
      final int timeoutMs = requestedMs > 0
          ? requestedMs.clamp(1000, maxFetchTimeoutMs)
          : maxFetchTimeoutMs;
      final Duration timeout = Duration(milliseconds: timeoutMs);
      final bool follow = payload['followRedirects'] != false;

      final HttpClient http = HttpClient()
        ..connectionTimeout = timeout
        ..userAgent = _headerValue(headers, 'user-agent') ?? defaultUserAgent;
      client = http;
      final HttpClientRequest request =
          await http.openUrl(method, url).timeout(timeout);
      request.followRedirects = follow;
      request.maxRedirects = 6;
      headers.forEach((String key, String value) {
        final String lower = key.toLowerCase();
        if (lower == 'content-length' || lower == 'host') return;
        request.headers.set(key, value, preserveHeaderCase: true);
      });
      if (_headerValue(headers, 'user-agent') == null) {
        request.headers.set(
          HttpHeaders.userAgentHeader,
          defaultUserAgent,
          preserveHeaderCase: true,
        );
      }
      if (body != null) {
        final String encoded =
            body is String ? body : jsonEncode(body);
        final List<int> bytes = utf8.encode(encoded);
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final HttpClientResponse response =
          await request.close().timeout(timeout);
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response.timeout(timeout)) {
        builder.add(chunk);
        if (builder.length > maxFetchBytes) {
          throw StateError('Response is too large.');
        }
      }
      final String textBody =
          utf8.decode(builder.takeBytes(), allowMalformed: true);
      final Map<String, String> responseHeaders = <String, String>{};
      response.headers.forEach((String name, List<String> values) {
        responseHeaders[name] = values.join(', ');
      });
      final String finalUrl = _resolveRedirects(url, response.redirects);
      final String responseJson = jsonEncode(<String, Object?>{
        'status': response.statusCode,
        'statusText': response.reasonPhrase,
        'headers': responseHeaders,
        'url': finalUrl,
        'body': textBody,
      });
      _post('__resolveFetch(${jsonEncode(id)}, ${jsonEncode(responseJson)});');
    } catch (error) {
      debugPrint('[movexa-js] fetch failed: $error');
      if (id != null) {
        _post(
          '__rejectFetch(${jsonEncode(id)}, ${jsonEncode(_cleanJsError('$error'))});',
        );
      }
    } finally {
      client?.close(force: true);
    }
  }

  void _onCrypto(dynamic raw) {
    String? id;
    try {
      final Map<String, dynamic> payload = _coerceMap(raw);
      id = payload['id'] as String?;
      final String op = '${payload['op'] ?? ''}';
      final String result;
      if (op == 'sha256') {
        result = movexaSha256Hex('${payload['message'] ?? ''}');
      } else if (op == 'aesCtrDecrypt') {
        final List<int> data = base64Decode('${payload['dataB64'] ?? ''}');
        result = movexaAesCtrDecryptToString(
          keyHex: '${payload['keyHex'] ?? ''}',
          counterHex: '${payload['counterHex'] ?? ''}',
          data: Uint8List.fromList(data),
        );
      } else {
        throw FormatException('Unknown crypto op: $op');
      }
      _post('__resolveCrypto(${jsonEncode(id)}, ${jsonEncode(result)});');
    } catch (error) {
      if (id != null) {
        _post(
          '__rejectCrypto(${jsonEncode(id)}, ${jsonEncode(_cleanJsError('$error'))});',
        );
      }
    }
  }

  void _onTimer(dynamic raw) {
    try {
      final Map<String, dynamic> payload = _coerceMap(raw);
      final String id = '${payload['id']}';
      final int ms = (payload['ms'] as num?)?.toInt() ?? 0;
      Future<void>.delayed(
        Duration(milliseconds: ms < 0 ? 0 : ms),
        () => _post('__fireTimer(${jsonEncode(id)});'),
      );
    } catch (_) {}
  }

  void _onConsole(dynamic raw) {
    try {
      final Map<String, dynamic> map = _coerceMap(raw);
      final String src = '${map['__src'] ?? '?'}';
      final String level = '${map['level'] ?? 'log'}';
      final String message = '${map['message'] ?? ''}';
      debugPrint('[movexa/$src $level] $message');
    } catch (_) {}
  }

  Future<List<int>> _downloadProvider(Uri uri) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'MOVEXA/0.1 (Android provider download)';
    try {
      final HttpClientRequest request =
          await client.getUrl(uri).timeout(const Duration(seconds: 20));
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/javascript,text/javascript,text/plain,*/*',
      );
      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'Provider download returned HTTP ${response.statusCode}.',
        );
      }
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response.timeout(
        const Duration(seconds: 20),
      )) {
        builder.add(chunk);
        if (builder.length > maxProviderBytes) {
          throw StateError('Provider file is too large.');
        }
      }
      final List<int> bytes = builder.takeBytes();
      if (bytes.isEmpty) throw StateError('Provider download was empty.');
      return bytes;
    } on TimeoutException {
      throw StateError('Provider download timed out.');
    } on SocketException {
      throw StateError('Could not reach the provider repository.');
    } catch (error) {
      if (error is StateError) rethrow;
      throw StateError('Could not download provider: $error');
    } finally {
      client.close(force: true);
    }
  }

  Future<Directory> _providersDirectory() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(
      '${support.path}${Platform.pathSeparator}movexa'
      '${Platform.pathSeparator}providers',
    );
    await dir.create(recursive: true);
    return dir;
  }
}

// ---------------------------------------------------------------------------
// Pure helpers (also used by tests)
// ---------------------------------------------------------------------------

/// Lowercase hex SHA-256 of [message] (UTF-8), using PointyCastle.
String movexaSha256Hex(String message) =>
    movexaSha256Bytes(utf8.encode(message));

/// Lowercase hex SHA-256 of raw [bytes], using PointyCastle.
String movexaSha256Bytes(List<int> bytes) {
  final SHA256Digest digest = SHA256Digest();
  final Uint8List hash = digest.process(Uint8List.fromList(bytes));
  final StringBuffer out = StringBuffer();
  for (final int byte in hash) {
    out.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return out.toString();
}

Uint8List _hexToBytes(String hex) {
  final String clean = hex.trim();
  final Uint8List out = Uint8List(clean.length ~/ 2);
  for (int i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

/// AES-CTR decrypt [data] with [keyHex] and the initial [counterHex]; returns
/// the plaintext decoded as UTF-8. Matches OpenSSL/Node `aes-256-ctr`.
String movexaAesCtrDecryptToString({
  required String keyHex,
  required String counterHex,
  required Uint8List data,
}) {
  final CTRStreamCipher cipher = CTRStreamCipher(AESEngine())
    ..init(
      false,
      ParametersWithIV(
        KeyParameter(_hexToBytes(keyHex)),
        _hexToBytes(counterHex),
      ),
    );
  final List<int> out = cipher.process(data);
  return utf8.decode(out, allowMalformed: true);
}

/// Converts the JSON returned by a provider's `getHome()` into the
/// [ExtensionHomePage] shape shared with CloudStream providers.
ExtensionHomePage movexaParseHomePage(
  Object? decoded,
  String provider, {
  bool hasNext = false,
}) {
  List<Object?> rows = const <Object?>[];
  if (decoded is List) {
    rows = decoded;
  } else if (decoded is Map) {
    final Object? raw = decoded['sections'] ??
        decoded['lists'] ??
        decoded['rows'] ??
        decoded['items'];
    if (raw is List) rows = raw;
  }
  final List<Map<String, Object?>> lists = <Map<String, Object?>>[];
  for (final Object? rawRow in rows) {
    if (rawRow is! Map) continue;
    final String title =
        _text(rawRow['title']) ?? _text(rawRow['name']) ?? '';
    if (title.isEmpty) continue;
    final Object? rawItems =
        rawRow['items'] ?? rawRow['entries'] ?? rawRow['results'];
    if (rawItems is! List) continue;
    final List<Map<String, Object?>> items = <Map<String, Object?>>[];
    for (final Object? item in rawItems) {
      final Map<String, Object?>? parsed = _searchResultMap(item, provider);
      if (parsed != null) items.add(parsed);
    }
    if (items.isEmpty) continue;
    lists.add(<String, Object?>{'name': title, 'items': items});
  }
  return ExtensionHomePage.fromMap(<String, Object?>{
    'lists': lists,
    'hasNext': hasNext,
  });
}

/// Converts the JSON returned by `search()` into extension search rows.
List<ExtensionSearchResult> movexaParseSearchResults(
  Object? decoded,
  String provider,
) {
  Object? rows = decoded;
  if (decoded is Map) {
    rows = decoded['items'] ?? decoded['results'] ?? decoded['data'];
  }
  if (rows is! List) return const <ExtensionSearchResult>[];
  final List<ExtensionSearchResult> out = <ExtensionSearchResult>[];
  for (final Object? raw in rows) {
    final Map<String, Object?>? map = _searchResultMap(raw, provider);
    if (map == null) continue;
    final ExtensionSearchResult? result = ExtensionSearchResult.fromMap(map);
    if (result != null) out.add(result);
  }
  return out;
}

Map<String, Object?>? _searchResultMap(Object? raw, String provider) {
  if (raw is! Map) return null;
  final String? name = _text(raw['title']) ?? _text(raw['name']);
  final String? url =
      _text(raw['url']) ?? _text(raw['link']) ?? _text(raw['href']);
  if (name == null || url == null) return null;
  return <String, Object?>{
    'name': name,
    'url': url,
    'apiName': provider,
    'type': _text(raw['type']),
    'posterUrl': _text(raw['cover']) ??
        _text(raw['poster']) ??
        _text(raw['posterUrl']) ??
        _text(raw['image']) ??
        _text(raw['thumbnail']),
    'quality': _qualityText(raw['quality']) ?? _text(raw['quality']),
    'score': _text(raw['score']) ??
        _text(raw['rating']) ??
        _numberText(raw['score']),
  };
}

/// Converts a provider `getDetail()` payload (plus optional `getEpisodes()`
/// fallback) into the extension media shape shared with CloudStream.
ExtensionMedia movexaParseMedia(
  Object? decoded, {
  required String provider,
  required String url,
  String? name,
  Object? episodesFallback,
}) {
  final Map<Object?, Object?> map =
      decoded is Map ? decoded : const <Object?, Object?>{};
  final Object? rawEpisodes = map['episodes'] is List
      ? map['episodes']
      : (episodesFallback is Map && episodesFallback['episodes'] is List
          ? episodesFallback['episodes']
          : episodesFallback);
  final List<Map<String, Object?>> episodes = <Map<String, Object?>>[];
  if (rawEpisodes is List) {
    int index = 0;
    for (final Object? raw in rawEpisodes) {
      index += 1;
      final Map<String, Object?>? episode = _episodeMap(raw, index);
      if (episode != null) episodes.add(episode);
    }
  }
  final int? year = _year(map['year'] ?? map['releaseYear'] ?? map['released']);
  final Object? rawSub = map['subCount'];
  final Object? rawDub = map['dubCount'];
  final Map<String, Object?> media = <String, Object?>{
    'name': _text(map['title']) ?? _text(map['name']) ?? name ?? 'Untitled',
    'url': _text(map['url']) ?? url,
    'apiName': provider,
    'type': _text(map['type']),
    'posterUrl': _text(map['cover']) ??
        _text(map['poster']) ??
        _text(map['posterUrl']) ??
        _text(map['image']) ??
        _text(map['thumbnail']),
    'plot': _text(map['description']) ??
        _text(map['plot']) ??
        _text(map['synopsis']) ??
        _text(map['overview']),
    'year': year,
    'episodes': episodes,
    if (rawSub is num) 'subCount': rawSub.toInt(),
    if (rawDub is num) 'dubCount': rawDub.toInt(),
  };
  return ExtensionMedia.fromMap(media);
}

Map<String, Object?>? _episodeMap(Object? raw, int index) {
  if (raw is! Map) return null;
  final String? data = _text(raw['url']) ??
      _text(raw['link']) ??
      _text(raw['href']) ??
      _text(raw['data']);
  if (data == null) return null;
  final Object? number = raw['number'] ?? raw['episode'];
  final String? title = _text(raw['title']) ?? _text(raw['name']);
  final String name = title ??
      (number != null ? 'Episode ${_int(number) ?? number}' : 'Episode $index');
  return <String, Object?>{
    'name': name,
    'data': data,
    if (_int(raw['season']) != null) 'season': _int(raw['season']),
    'episode': _int(number) ?? index,
    'dub': _text(raw['dub']) ?? _text(raw['audio']),
    'description': _text(raw['description']) ?? _text(raw['plot']),
    'posterUrl': _text(raw['posterUrl']) ??
        _text(raw['cover']) ??
        _text(raw['image']) ??
        _text(raw['thumbnail']),
  };
}

/// Converts the JSON returned by `getVideoSources()` into playable links and
/// subtitles. Accepts either a list or `{sources: [], subtitles: []}`.
ExtensionLinks movexaParseLinks(Object? decoded) {
  Object? rawSources = decoded;
  Object? rawSubtitles;
  if (decoded is Map) {
    rawSources = decoded['sources'] ??
        decoded['links'] ??
        decoded['streams'] ??
        const <Object?>[];
    rawSubtitles = decoded['subtitles'] ?? decoded['tracks'];
  }
  final List<Map<String, Object?>> links = <Map<String, Object?>>[];
  if (rawSources is List) {
    for (final Object? raw in rawSources) {
      if (raw is! Map) continue;
      final String? linkUrl = _text(raw['url']) ??
          _text(raw['link']) ??
          _text(raw['file']) ??
          _text(raw['src']);
      if (linkUrl == null) continue;
      final String lower = linkUrl.toLowerCase();
      final bool playable = lower.startsWith('http://') ||
          lower.startsWith('https://') ||
          lower.startsWith('file:') ||
          lower.startsWith('content:');
      if (!playable) continue;
      final Map<String, Object?> headers = <String, Object?>{};
      final Object? rawHeaders = raw['headers'];
      if (rawHeaders is Map) {
        rawHeaders.forEach((Object? key, Object? value) {
          if (value != null) headers['$key'] = '$value';
        });
      }
      final String? referer = _text(raw['referer']) ??
          _text(raw['referrer']) ??
          _headerValue(headers, 'referer');
      final String? quality = _qualityText(raw['quality']) ??
          _text(raw['quality']) ??
          _qualityFromLabel(_text(raw['label']) ?? _text(raw['name']));
      final String urlPath = linkUrl.split('?').first.split('#').first;
      final bool inferredHls = urlPath.toLowerCase().endsWith('.m3u8');
      final bool inferredDash = urlPath.toLowerCase().endsWith('.mpd');
      links.add(<String, Object?>{
        'url': linkUrl,
        'name': _text(raw['name']) ??
            _text(raw['label']) ??
            _text(raw['server']) ??
            quality ??
            'Video',
        'isM3u8': raw['isM3u8'] == true ||
            raw['hls'] == true ||
            inferredHls,
        'source': _text(raw['source']) ??
            _text(raw['server']) ??
            _text(raw['sourceName']),
        'referer': referer,
        'quality': quality,
        'type': _text(raw['type']),
        'isDash': raw['isDash'] == true ||
            raw['dash'] == true ||
            inferredDash,
        'drmKid': _text(raw['drmKid']),
        'drmKey': _text(raw['drmKey']),
        'headers': headers,
      });
    }
  }
  final List<Map<String, Object?>> subtitles = <Map<String, Object?>>[];
  if (rawSubtitles is List) {
    for (final Object? raw in rawSubtitles) {
      if (raw is! Map) continue;
      final String? subUrl = _text(raw['url']) ??
          _text(raw['src']) ??
          _text(raw['file']) ??
          _text(raw['link']);
      if (subUrl == null) continue;
      subtitles.add(<String, Object?>{
        'url': subUrl,
        'lang': _text(raw['lang']) ??
            _text(raw['label']) ??
            _text(raw['srclang']) ??
            _text(raw['language']),
      });
    }
  }
  return ExtensionLinks.fromMap(<String, Object?>{
    'links': links,
    'subtitles': subtitles,
    'completed': true,
    'done': true,
  });
}

// ---------------------------------------------------------------------------
// Small utilities
// ---------------------------------------------------------------------------

String _fileStem(String fileName) {
  final String lower = fileName.toLowerCase();
  return lower.endsWith('.js')
      ? fileName.substring(0, fileName.length - 3)
      : fileName;
}

String _sanitizeId(String raw) {
  return raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9._-]'), '-')
      .replaceAll(RegExp(r'^[.\-]+|[.\-]+$'), '');
}

Object? _decodeJson(String raw) => jsonDecode(raw);

bool _isMissingMethod(Object error, String method) {
  return error.toString().contains('missing method: $method');
}

String _unwrapJsError(String raw) {
  String value = raw.trim();
  if (value.startsWith('"') && value.endsWith('"')) {
    try {
      final Object? decoded = jsonDecode(value);
      if (decoded is String) value = decoded;
    } catch (_) {}
  }
  if (value.startsWith('Error: ')) {
    value = value.substring('Error: '.length).trim();
  }
  return value.isEmpty ? 'Provider call failed' : value;
}

String _cleanJsError(String raw) {
  String value = raw.trim();
  if (value.startsWith('Exception: ')) {
    value = value.substring('Exception: '.length).trim();
  }
  return value;
}

String _resolveRedirects(Uri start, List<RedirectInfo> redirects) {
  Uri current = start;
  for (final RedirectInfo redirect in redirects) {
    try {
      current = current.resolve(redirect.location.toString());
    } catch (_) {
      break;
    }
  }
  return current.toString();
}

String? _headerValue(Map<String, Object?> headers, String lowerName) {
  for (final MapEntry<String, Object?> entry in headers.entries) {
    if (entry.key.toLowerCase() == lowerName && entry.value != null) {
      return '${entry.value}';
    }
  }
  return null;
}

String? _text(Object? value) {
  if (value is String) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is num) return value.toString();
  return null;
}

int? _int(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) {
    final Match? match = RegExp(r'\d+').firstMatch(value);
    if (match != null) return int.tryParse(match.group(0)!);
  }
  return null;
}

int? _year(Object? value) {
  if (value is num) {
    final int y = value.toInt();
    return y >= 1900 && y <= 2200 ? y : null;
  }
  if (value is String) {
    final Match? match = RegExp(r'(19|20)\d{2}').firstMatch(value);
    if (match != null) return int.tryParse(match.group(0)!);
  }
  return null;
}

String? _numberText(Object? value) {
  if (value is num && value > 0) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }
  return null;
}

String? _qualityText(Object? value) {
  if (value is num && value > 0) return '${value.toInt()}p';
  return null;
}

String? _qualityFromLabel(String? label) {
  if (label == null) return null;
  final Match? match = RegExp(r'(\d{3,4})p', caseSensitive: false)
      .firstMatch(label);
  return match == null ? null : '${match.group(1)}p';
}

List<String> _types(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return <String>[value.trim()];
  }
  if (value is List) {
    return <String>[
      for (final Object? item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
  return const <String>[];
}
