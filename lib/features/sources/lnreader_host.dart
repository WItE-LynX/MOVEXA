import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:path_provider/path_provider.dart';

import 'extension_host.dart';
import 'mihon_host.dart' show SourcePage;
import 'movexa_host.dart' show movexaSha256Bytes;

/// A single HTTP response as seen by an LNReader plugin's fetchApi/@libs/fetch.
class LnReaderHttpResponse {
  const LnReaderHttpResponse({
    required this.status,
    required this.body,
    required this.url,
    this.headers = const <String, String>{},
  });

  final int status;
  final String body;
  final String url;
  final Map<String, String> headers;
}

/// Isolated, lazily-built QuickJS runtime that runs LNReader (CommonJS)
/// novel-source plugins on top of the bundled cheerio + require() harness.
///
/// flutter_js's JS<->Dart message channel only works on a real device, not the
/// host QuickJS FFI runtime used by `flutter test`. The harness therefore pushes
/// requests into a JS-side outbox and this driver polls it, runs [fetch] for
/// each request, and feeds the result back with `__resolveFetch`, repeating
/// until the call's result lands.
class LnReaderRuntime {
  LnReaderRuntime({
    required Future<LnReaderHttpResponse> Function(String url, Map init) fetch,
    this.callTimeout = const Duration(seconds: 30),
  }) : _fetch = fetch;

  final Future<LnReaderHttpResponse> Function(String url, Map init) _fetch;
  final Duration callTimeout;

  JavascriptRuntime? _rt;
  bool _disposed = false;
  int _callSeq = 0;
  Future<void>? _readyFuture;

  /// Builds the engine and evaluates the cheerio bundle + harness on first
  /// call; a no-op on every call after. Concurrent first-callers share one
  /// in-flight build instead of each constructing (and leaking) their own
  /// runtime.
  Future<void> ensureReady() {
    if (_rt != null) return Future<void>.value();
    return _readyFuture ??= _build();
  }

  Future<void> _build() async {
    try {
      final JavascriptRuntime rt = getJavascriptRuntime(xhr: false);
      final String cheerio = await rootBundle.loadString(
        'assets/js/lnreader_cheerio.js',
      );
      final String harness = await rootBundle.loadString(
        'assets/js/lnreader_harness.js',
      );
      final JsEvalResult cheerioResult = rt.evaluate(cheerio);
      if (cheerioResult.isError) {
        rt.dispose();
        throw StateError(
          'lnreader cheerio bundle failed: ${cheerioResult.stringResult}',
        );
      }
      final JsEvalResult harnessResult = rt.evaluate(harness);
      if (harnessResult.isError) {
        rt.dispose();
        throw StateError(
          'lnreader harness failed: ${harnessResult.stringResult}',
        );
      }
      _disposed = false;
      _rt = rt;
    } catch (_) {
      // Don't cache a failed build forever — the next ensureReady() should
      // retry instead of replaying the same rejected future.
      _readyFuture = null;
      rethrow;
    }
  }

  /// Loads a CommonJS plugin source under [pluginId]. Returns the plugin's
  /// `name`, or throws if it fails to evaluate / has no default export.
  Future<String> loadPlugin(String pluginId, String jsSource) async {
    await ensureReady();
    final JsEvalResult r = _rt!.evaluate(
      '__loadPlugin(${jsonEncode(pluginId)}, ${jsonEncode(jsSource)})',
    );
    if (r.isError) {
      throw StateError(
        'lnreader loadPlugin($pluginId) failed: ${r.stringResult}',
      );
    }
    return r.stringResult;
  }

  /// Reads a loaded plugin's `{name, site, version, filters}`. Must be
  /// called after [loadPlugin] has resolved for [pluginId].
  Map<String, dynamic> pluginInfo(String pluginId) {
    final JavascriptRuntime? rt = _rt;
    if (rt == null) {
      throw StateError('lnreader runtime not ready — call loadPlugin() first');
    }
    final JsEvalResult r = rt.evaluate('__pluginInfo(${jsonEncode(pluginId)})');
    if (r.isError) {
      throw StateError(
        'lnreader pluginInfo($pluginId) failed: ${r.stringResult}',
      );
    }
    return jsonDecode(r.stringResult) as Map<String, dynamic>;
  }

  /// Calls `plugin[method](...args)` and returns the JSON-decoded result.
  Future<dynamic> call(
    String pluginId,
    String method,
    List<Object?> args,
  ) async {
    await ensureReady();
    final JavascriptRuntime rt = _rt!;
    final int id = ++_callSeq;
    rt.evaluate(
      'globalThis.__calls=globalThis.__calls||{}; '
      'globalThis.__calls[$id]={done:false,result:null};'
      ' __callPlugin(${jsonEncode(pluginId)},${jsonEncode(method)},'
      '${jsonEncode(jsonEncode(args))}).then('
      ' function(r){globalThis.__calls[$id]={done:true,result:r};},'
      ' function(e){globalThis.__calls[$id]={done:true,result:'
      'JSON.stringify({__error:String((e&&e.message)||e)})};});',
    );
    final Stopwatch sw = Stopwatch()..start();
    final List<Future<void>> pendingFetches = <Future<void>>[];
    while (sw.elapsed < callTimeout) {
      // Fire plugin timers (AbortController deadlines, retry back-offs) before
      // draining microtasks so their promise resolutions run in the same pass.
      rt.evaluate('__runTimers(${DateTime.now().millisecondsSinceEpoch})');
      rt.executePendingJob();
      final String drained = rt.evaluate('__drainOutbox()').stringResult;
      final Object? decodedOutbox = jsonDecode(drained);
      if (decodedOutbox is List) {
        for (final Object? entry in decodedOutbox) {
          if (entry is! Map) continue;
          final Object? reqId = entry['id'];
          final String url = '${entry['url'] ?? ''}';
          final Map<Object?, Object?> init = entry['init'] is Map
              ? (entry['init'] as Map).cast<Object?, Object?>()
              : const <Object?, Object?>{};
          // Fire-and-forget: whichever later loop iteration is running when
          // this future completes drains the resolve/reject back into the
          // runtime. A rejection must reach the JS side too — otherwise a real
          // network failure leaves the pending promise hanging until the
          // timeout instead of surfacing the actual error.
          pendingFetches.add(
            _fetch(url, init).then<void>(
              (LnReaderHttpResponse resp) {
                if (_disposed || _rt != rt) return;
                rt.evaluate(
                  '__resolveFetch(${jsonEncode(reqId)}, '
                  '${jsonEncode(jsonEncode(<String, Object?>{
                        'status': resp.status,
                        'body': resp.body,
                        'url': resp.url,
                        'headers': resp.headers,
                      }))});',
                );
              },
              onError: (Object e) {
                if (_disposed || _rt != rt) return;
                rt.evaluate(
                  '__rejectFetch(${jsonEncode(reqId)}, '
                  '${jsonEncode(e.toString())});',
                );
              },
            ),
          );
        }
      }
      final String doneFlag = rt
          .evaluate(
            '(globalThis.__calls[$id]&&globalThis.__calls[$id].done)?"1":"0"',
          )
          .stringResult;
      if (doneFlag == '1') {
        final String raw =
            rt.evaluate('globalThis.__calls[$id].result').stringResult;
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map && decoded['__error'] != null) {
          throw StateError(decoded['__error'].toString());
        }
        return decoded;
      }
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    throw TimeoutException('lnreader call timed out');
  }

  /// Evicts a loaded plugin from the runtime so a later [loadPlugin] with
  /// different JS for the same id isn't shadowed by the old instance.
  void unloadPlugin(String pluginId) {
    final JavascriptRuntime? rt = _rt;
    if (rt == null) return;
    rt.evaluate('__unloadPlugin(${jsonEncode(pluginId)})');
  }

  void dispose() {
    _disposed = true;
    _rt?.dispose();
    _rt = null;
    _readyFuture = null;
  }
}

/// Stored metadata for one installed LNReader plugin.
class LnReaderPluginMeta {
  const LnReaderPluginMeta({
    required this.id,
    required this.name,
    required this.site,
    required this.lang,
    required this.version,
    required this.url,
    this.iconUrl,
  });

  final String id;
  final String name;
  final String site;
  final String lang;
  final String version;
  final String url;
  final String? iconUrl;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'site': site,
        'lang': lang,
        'version': version,
        'url': url,
        if (iconUrl != null) 'iconUrl': iconUrl,
      };

  static LnReaderPluginMeta? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String? id = _text(raw['id']);
    if (id == null) return null;
    return LnReaderPluginMeta(
      id: id,
      name: _text(raw['name']) ?? id,
      site: _text(raw['site']) ?? '',
      lang: _text(raw['lang']) ?? '',
      version: _text(raw['version']) ?? '',
      url: _text(raw['url']) ?? '',
      iconUrl: _text(raw['iconUrl']),
    );
  }
}

/// Dart host for LNReader novel plugins.
///
/// One shared QuickJS runtime runs installed CommonJS plugins as
/// `globalThis.__lnplugins[<id>]`. Plugin JS and a JSON metadata sidecar live
/// under the app support directory at `lnreader/plugins/<id>.js` and
/// `<id>.json`; provider tokens returned to the rest of the app have the form
/// `lnr:<pluginId>`.
class LnReaderHost {
  LnReaderHost._();

  static final LnReaderHost instance = LnReaderHost._();

  static const String providerPrefix = 'lnr:';
  static const int maxPluginBytes = 4 * 1024 * 1024;
  static const int maxFetchBytes = 12 * 1024 * 1024;
  static const Duration fetchTimeout = Duration(seconds: 25);

  static const Map<String, String> _browserHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept': '*/*',
    'Accept-Language': 'en-US,en;q=0.9',
    'Sec-Fetch-Mode': 'cors',
    'Connection': 'keep-alive',
    'Cache-Control': 'max-age=0',
  };

  // A plain client profile used when a site's Cloudflare edge rejects the
  // browser-like defaults above. Claiming to be Chrome from Dart's TLS stack
  // can trip the "Just a moment..." challenge even when the page itself is
  // reachable without a User-Agent (for example novelfull.com).
  static const Map<String, String> _plainFetchHeaders = <String, String>{
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  static bool get supported => debugSupported ?? Platform.isAndroid;

  /// Test seams: allow exercising the QuickJS runtime and on-disk store on a
  /// host test runner without touching the Android-only gate.
  @visibleForTesting
  static bool? debugSupported;

  @visibleForTesting
  static Directory? debugDirectory;

  @visibleForTesting
  static LnReaderRuntime? debugRuntime;

  static String providerToken(String pluginId) => '$providerPrefix$pluginId';

  static bool isLnReaderProvider(String provider) =>
      provider.startsWith(providerPrefix);

  static String pluginIdOf(String provider) => provider.startsWith(providerPrefix)
      ? provider.substring(providerPrefix.length)
      : provider;

  /// True when [path] points at a plugin file inside `lnreader/plugins/`.
  static bool isLnReaderPath(String path) {
    final String normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.endsWith('.js') &&
        (normalized.contains('/lnreader/plugins/') ||
            normalized.startsWith('lnreader/plugins/'));
  }

  LnReaderRuntime? _runtime;
  Future<void> _queue = Future<void>.value();
  final Map<String, LnReaderPluginMeta> _metas = <String, LnReaderPluginMeta>{};
  final Set<String> _loaded = <String>{};
  final Map<String, Map<String, dynamic>> _infoCache =
      <String, Map<String, dynamic>>{};

  Future<T> _serialized<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  void _ensureSupported() {
    if (!supported) {
      throw UnsupportedError('LNReader novel sources run on Android only.');
    }
  }

  LnReaderRuntime _runtimeInstance() {
    final LnReaderRuntime? override = debugRuntime;
    if (override != null) return override;
    return _runtime ??= LnReaderRuntime(fetch: _fetch);
  }

  // -------------------------------------------------------------------------
  // Install / load / uninstall
  // -------------------------------------------------------------------------

  /// Downloads, verifies, stores and registers one LNReader plugin.
  Future<List<ExtensionProvider>> install({
    required String url,
    String? sha256,
    String? name,
    String? pluginId,
    String? site,
    String? lang,
    String? version,
    String? iconUrl,
    String? manifestName,
  }) async {
    _ensureSupported();
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const FormatException('Plugin URL must be a full http(s) URL.');
    }
    String id = _sanitizeId(pluginId ?? name ?? '');
    if (id.isEmpty) {
      id = _sanitizeId(_fileStem(uri.pathSegments.isEmpty ? '' : uri.pathSegments.last));
    }
    if (id.isEmpty) {
      throw const FormatException('The LNReader plugin id is missing.');
    }
    final List<int> bytes = await _downloadPlugin(uri);
    final String? expected = sha256?.trim();
    if (expected != null && expected.isNotEmpty) {
      final String want = expected
          .toLowerCase()
          .replaceFirst(RegExp(r'^sha256-'), '')
          .trim();
      final String actual = movexaSha256Bytes(bytes);
      if (want.isNotEmpty && want != actual) {
        throw StateError('Plugin checksum did not match.');
      }
    }
    final String js = utf8.decode(bytes, allowMalformed: true);
    final LnReaderPluginMeta meta = LnReaderPluginMeta(
      id: id,
      name: manifestName?.trim().isNotEmpty == true
          ? manifestName!.trim()
          : (name?.trim().isNotEmpty == true ? name!.trim() : id),
      site: site?.trim() ?? '',
      lang: lang?.trim() ?? '',
      version: version?.trim() ?? '',
      url: url.trim(),
      iconUrl: iconUrl?.trim().isEmpty == true ? null : iconUrl?.trim(),
    );
    final Directory dir = await _pluginsDirectory();
    final String jsPath = '${dir.path}${Platform.pathSeparator}$id.js';
    final String metaPath = '${dir.path}${Platform.pathSeparator}$id.json';
    await _writeAtomic(File(jsPath), bytes);
    await _writeAtomic(
      File(metaPath),
      utf8.encode(jsonEncode(meta.toJson())),
    );
    try {
      await _serialized(() async {
        await _ensureLoadedUnlocked(meta, js);
      });
    } catch (_) {
      _loaded.remove(id);
      _infoCache.remove(id);
      _metas.remove(id);
      await _deleteQuietly(File(jsPath));
      await _deleteQuietly(File(metaPath));
      rethrow;
    }
    _metas[id] = meta;
    return <ExtensionProvider>[
      ExtensionProvider(
        name: providerToken(id),
        pluginPath: jsPath,
        mainUrl: meta.site.isEmpty ? null : meta.site,
        lang: meta.lang.isEmpty ? null : meta.lang,
        types: const <String>['novel'],
      ),
    ];
  }

  /// Loads metadata for a stored plugin file without building the runtime.
  Future<List<ExtensionProvider>> load(String path) async {
    _ensureSupported();
    if (!isLnReaderPath(path)) {
      throw StateError('Not an LNReader plugin file.');
    }
    final LnReaderPluginMeta meta = await _readMeta(path);
    _metas[meta.id] = meta;
    return <ExtensionProvider>[
      ExtensionProvider(
        name: providerToken(meta.id),
        pluginPath: path,
        mainUrl: meta.site.isEmpty ? null : meta.site,
        lang: meta.lang.isEmpty ? null : meta.lang,
        types: const <String>['novel'],
      ),
    ];
  }

  Future<void> uninstall(String path) async {
    final String normalized = path.replaceAll('\\', '/');
    final String file = normalized.split('/').last;
    String? id;
    if (file.toLowerCase().endsWith('.js')) {
      id = _sanitizeId(file.substring(0, file.length - 3));
    } else if (file.toLowerCase().endsWith('.json')) {
      id = _sanitizeId(file.substring(0, file.length - 5));
    }
    if (id == null || id.isEmpty) return;
    _metas.remove(id);
    _loaded.remove(id);
    _infoCache.remove(id);
    if (_runtime != null) {
      try {
        _runtime!.unloadPlugin(id);
      } catch (_) {}
    }
    await _deleteQuietly(File(path));
    final String base = path.replaceAll(RegExp(r'\.(js|json)$', caseSensitive: false), '');
    await _deleteQuietly(File('$base.js'));
    await _deleteQuietly(File('$base.json'));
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
    final String id = pluginIdOf(provider);
    return _serialized(() async {
      final LnReaderPluginMeta? meta = _metas[id];
      try {
        final int targetPage = page < 1 ? 1 : page;
        final Map<String, dynamic> filters = await _filtersUnlocked(id);
        final Object? raw = await _callUnlocked(id, 'popularNovels', <Object?>[
          targetPage,
          <String, Object?>{'showLatestNovels': false, 'filters': filters},
        ]);
        final List<ExtensionSearchResult> items = _mapNovelList(
          raw,
          provider: provider,
          meta: meta,
        );
        if (items.isEmpty) return const ExtensionHomePage();
        return ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(name: 'Popular', items: items),
          ],
          hasNext: items.length >= 20,
        );
      } catch (error) {
        if (!silent) rethrow;
        return const ExtensionHomePage();
      }
    });
  }

  Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) async {
    _ensureSupported();
    final String id = pluginIdOf(provider);
    return _serialized(() async {
      final LnReaderPluginMeta? meta = _metas[id];
      final Object? raw = await _callUnlocked(id, 'searchNovels', <Object?>[
        query,
        1,
      ]);
      return _mapNovelList(raw, provider: provider, meta: meta);
    });
  }

  Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) async {
    _ensureSupported();
    final String id = pluginIdOf(provider);
    return _serialized(() async {
      final LnReaderPluginMeta? meta = _metas[id];
      Object? raw;
      try {
        raw = await _callUnlocked(id, 'parseNovel', <Object?>[url]);
      } catch (error) {
        if (silent) return null;
        rethrow;
      }
      if (raw is! Map) {
        if (silent) return null;
        throw StateError(
          'Could not load this title from ${meta?.name ?? 'the source'}.',
        );
      }
      final Map<String, dynamic> j = Map<String, dynamic>.from(raw);
      final String site = meta?.site ?? '';
      final List<ExtensionEpisode> episodes = _chaptersFromNovel(j);
      return ExtensionMedia(
        name: (j['name'] as String?)?.trim().isNotEmpty == true
            ? (j['name'] as String).trim()
            : (name ?? 'Untitled'),
        url: url,
        apiName: provider,
        type: 'Novel',
        posterUrl: _resolve(site, j['cover'] as String?),
        plot: (j['summary'] as String?)?.trim().isEmpty == true
            ? null
            : (j['summary'] as String?)?.trim(),
        episodes: episodes,
      );
    });
  }

  /// Reading sources have no playable video links.
  Future<ExtensionLinks> links({
    required String provider,
    required String data,
    bool fast = false,
    bool silent = false,
  }) async {
    return const ExtensionLinks(
      links: <ExtensionLink>[],
      subtitles: <ExtensionSubtitle>[],
      completed: true,
      done: true,
    );
  }

  /// LNReader is novel-only: it has no page images.
  Future<List<SourcePage>> pages({
    required String provider,
    required String data,
  }) async {
    return const <SourcePage>[];
  }

  /// Runs `parseChapter(chapterPath)` and returns the chapter HTML.
  ///
  /// Throws when the plugin call fails or returns anything other than a
  /// String, so the reader can show its error/retry state instead of an empty
  /// chapter. An empty String from a working plugin is returned as-is.
  Future<String> chapterHtml({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    final String id = pluginIdOf(provider);
    return _serialized(() async {
      final LnReaderPluginMeta? meta = _metas[id];
      Object? raw;
      try {
        raw = await _callUnlocked(id, 'parseChapter', <Object?>[data]);
      } catch (_) {
        raw = null;
      }
      if (raw is! String) {
        throw StateError(
          'Could not load this chapter from ${meta?.name ?? 'the source'}.',
        );
      }
      return raw;
    });
  }

  Future<bool> hasSettings({required String provider}) async => false;

  Future<bool> openSettings({required String provider, String? title}) async =>
      false;

  Future<String?> sourceUrl(String provider) async {
    final LnReaderPluginMeta? meta = _metas[pluginIdOf(provider)];
    if (meta == null || meta.site.isEmpty) return null;
    return meta.site;
  }

  Future<String?> sourceName(String provider) async {
    return _metas[pluginIdOf(provider)]?.name;
  }

  Future<bool> resetData({required String provider}) async => false;

  // -------------------------------------------------------------------------
  // Internals
  // -------------------------------------------------------------------------

  Future<void> _ensureLoadedUnlocked(
    LnReaderPluginMeta meta,
    String? jsOverride,
  ) async {
    if (_loaded.contains(meta.id) && jsOverride == null) return;
    final String js = jsOverride ?? await _readPluginJs(meta);
    final LnReaderRuntime runtime = _runtimeInstance();
    runtime.unloadPlugin(meta.id);
    await runtime.loadPlugin(meta.id, js);
    _loaded.add(meta.id);
    _infoCache.remove(meta.id);
  }

  Future<String> _readPluginJs(LnReaderPluginMeta meta) async {
    final Directory dir = await _pluginsDirectory();
    final String jsPath =
        '${dir.path}${Platform.pathSeparator}${meta.id}.js';
    final File file = File(jsPath);
    if (!await file.exists()) {
      throw StateError('LNReader plugin "${meta.id}" is not installed.');
    }
    return file.readAsString();
  }

  Future<Map<String, dynamic>> _filtersUnlocked(String id) async {
    final LnReaderPluginMeta? meta = _metas[id];
    if (meta == null) {
      throw StateError('lnreader plugin "$id" is not installed');
    }
    await _ensureLoadedUnlocked(meta, null);
    Map<String, dynamic>? info = _infoCache[id];
    if (info == null) {
      try {
        info = _runtimeInstance().pluginInfo(id);
      } catch (_) {
        info = const <String, dynamic>{};
      }
      _infoCache[id] = info;
    }
    final Object? filters = info['filters'];
    return filters is Map
        ? Map<String, dynamic>.from(filters)
        : <String, dynamic>{};
  }

  Future<Object?> _callUnlocked(
    String id,
    String method,
    List<Object?> args,
  ) async {
    final LnReaderPluginMeta? meta = _metas[id];
    if (meta == null) {
      throw StateError('lnreader plugin "$id" is not installed');
    }
    await _ensureLoadedUnlocked(meta, null);
    return _runtimeInstance().call(id, method, args);
  }

  List<ExtensionSearchResult> _mapNovelList(
    Object? raw, {
    required String provider,
    LnReaderPluginMeta? meta,
  }) {
    if (raw is! List) return const <ExtensionSearchResult>[];
    final String site = meta?.site ?? '';
    final List<ExtensionSearchResult> results = <ExtensionSearchResult>[];
    for (final Object? entry in raw) {
      if (entry is! Map) continue;
      final String path = '${entry['path'] ?? ''}'.trim();
      if (path.isEmpty) continue;
      final String rawName = '${entry['name'] ?? ''}'.trim();
      results.add(
        ExtensionSearchResult(
          name: rawName.isEmpty ? 'Untitled' : rawName,
          url: path,
          apiName: provider,
          type: 'novel',
          posterUrl: _resolve(site, entry['cover'] as String?),
        ),
      );
    }
    return results;
  }

  List<ExtensionEpisode> _chaptersFromNovel(Map<String, dynamic> j) {
    final Object? chaptersRaw = j['chapters'];
    if (chaptersRaw is! List) return const <ExtensionEpisode>[];
    final List<ExtensionEpisode> episodes = <ExtensionEpisode>[];
    for (final Object? entry in chaptersRaw) {
      if (entry is! Map) continue;
      final String path = '${entry['path'] ?? ''}'.trim();
      if (path.isEmpty) continue;
      final int ordinal = episodes.length + 1;
      final Object? number = entry['chapterNumber'];
      final double? chapterNumber = number is num
          ? number.toDouble()
          : double.tryParse('${number ?? ''}');
      final String rawName = '${entry['name'] ?? ''}'.trim();
      final String? release = entry['releaseTime'] is String &&
              (entry['releaseTime'] as String).trim().isNotEmpty
          ? (entry['releaseTime'] as String).trim()
          : null;
      final String? scanlator = entry['scanlator'] is String &&
              (entry['scanlator'] as String).trim().isNotEmpty
          ? (entry['scanlator'] as String).trim()
          : null;
      final int displayEpisode =
          chapterNumber != null &&
                  chapterNumber > 0 &&
                  chapterNumber == chapterNumber.roundToDouble()
              ? chapterNumber.toInt()
              : ordinal;
      episodes.add(
        ExtensionEpisode(
          name: rawName.isEmpty ? 'Chapter $ordinal' : rawName,
          data: path,
          episode: displayEpisode,
          description: scanlator ?? release,
        ),
      );
    }
    return episodes;
  }

  String? _resolve(String site, String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final String value = path.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (site.isEmpty) return value;
    try {
      return Uri.parse(site).resolve(value).toString();
    } catch (_) {
      return value;
    }
  }

  Future<LnReaderPluginMeta> _readMeta(String path) async {
    final String normalized = path.replaceAll('\\', '/');
    final String file = normalized.split('/').last;
    final String stem = file.toLowerCase().endsWith('.js')
        ? file.substring(0, file.length - 3)
        : file.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');
    final String id = _sanitizeId(stem);
    final String base = path.replaceAll(RegExp(r'\.(js|json)$', caseSensitive: false), '');
    final File metaFile = File('$base.json');
    if (await metaFile.exists()) {
      try {
        final Object? decoded = jsonDecode(await metaFile.readAsString());
        final LnReaderPluginMeta? meta = LnReaderPluginMeta.fromJson(decoded);
        if (meta != null) {
          if (meta.id == id) return meta;
          return LnReaderPluginMeta(
            id: id,
            name: meta.name,
            site: meta.site,
            lang: meta.lang,
            version: meta.version,
            url: meta.url,
            iconUrl: meta.iconUrl,
          );
        }
      } catch (_) {
        // A damaged sidecar falls back to the basic metadata below.
      }
    }
    return LnReaderPluginMeta(
      id: id,
      name: id,
      site: '',
      lang: '',
      version: '',
      url: '',
    );
  }

  Future<Directory> _pluginsDirectory() async {
    final Directory? override = debugDirectory;
    if (override != null) {
      await override.create(recursive: true);
      return override;
    }
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(
      '${support.path}${Platform.pathSeparator}lnreader'
      '${Platform.pathSeparator}plugins',
    );
    await dir.create(recursive: true);
    return dir;
  }

  Future<List<int>> _downloadPlugin(Uri uri) async {
    final HttpClient client = _newClient();
    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 20));
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/javascript,text/javascript,text/plain,*/*',
      );
      final HttpClientResponse response = await request
          .close()
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>().catchError((Object _) {});
        throw HttpException(
          'Download failed (${response.statusCode})',
          uri: uri,
        );
      }
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response.timeout(fetchTimeout)) {
        builder.add(chunk);
        if (builder.length > maxPluginBytes) {
          throw const FormatException('Plugin file is too large.');
        }
      }
      List<int> bytes = builder.takeBytes();
      if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
        try {
          bytes = gzip.decode(bytes);
        } catch (_) {
          // Not actually gzip despite the magic; keep raw bytes.
        }
      }
      if (bytes.isEmpty) {
        throw const FormatException('The plugin file is empty.');
      }
      return bytes;
    } on SocketException {
      throw const SocketException('Could not reach the plugin host.');
    } finally {
      client.close(force: true);
    }
  }

  /// Test seam for exercising the native fetch bridge against a local server.
  @visibleForTesting
  Future<LnReaderHttpResponse> debugFetch(
    String url,
    Map<Object?, Object?> init,
  ) => _fetch(url, init);

  /// `fetch(url, init)` implementation forwarded into the JS harness.
  ///
  /// Merges browser-like defaults under the plugin's own headers (plugin wins),
  /// never throws on non-2xx statuses (fetch resolves with the response so the
  /// plugin can inspect it), follows redirects and reports the final URL, gzip
  /// decodes, and returns lowercased headers joined the way HTTP does.
  ///
  /// When the response is a Cloudflare/anti-bot challenge, the request is
  /// retried once without a browser User-Agent: Dart's TLS fingerprint does not
  /// match Chrome's, so a browser UA on the first attempt can trigger a
  /// challenge on sites that answer a plain client normally.
  Future<LnReaderHttpResponse> _fetch(String url, Map init) async {
    final Uri? parsed = Uri.tryParse(url.trim());
    if (parsed == null ||
        parsed.host.isEmpty ||
        (parsed.scheme != 'https' && parsed.scheme != 'http')) {
      throw ArgumentError.value(url, 'url', 'Unsupported fetch URL');
    }
    final Map<String, String> pluginHeaders = <String, String>{};
    final Object? rawHeaders = init['headers'];
    if (rawHeaders is Map) {
      rawHeaders.forEach((Object? key, Object? value) {
        if (key == null || value == null) return;
        pluginHeaders['$key'] = '$value';
      });
    }
    final Map<String, String> headers = <String, String>{..._browserHeaders};
    pluginHeaders.forEach((String name, String value) {
      // Replace any default header whose name matches case-insensitively so
      // a plugin's 'User-Agent' wins instead of riding next to the default.
      String? existing;
      for (final String candidate in headers.keys) {
        if (candidate.toLowerCase() == name.toLowerCase()) {
          existing = candidate;
          break;
        }
      }
      if (existing != null) headers.remove(existing);
      headers[name] = value;
    });
    final String method =
        '${init['method'] ?? 'GET'}'.trim().toUpperCase().isEmpty
            ? 'GET'
            : '${init['method'] ?? 'GET'}'.trim().toUpperCase();
    final Object? body = init['body'];
    final LnReaderHttpResponse first = await _send(
      parsed,
      method,
      headers,
      body,
    );
    if (!_isChallengeResponse(first)) return first;
    final Map<String, String> plain = <String, String>{..._plainFetchHeaders};
    pluginHeaders.forEach((String name, String value) {
      final String lower = name.toLowerCase();
      if (lower == 'user-agent' ||
          lower == 'accept' ||
          lower == 'accept-language' ||
          lower == 'accept-encoding' ||
          lower == 'connection' ||
          lower == 'cache-control' ||
          lower == 'pragma' ||
          lower == 'upgrade-insecure-requests' ||
          lower.startsWith('sec-fetch-')) {
        return;
      }
      for (final String candidate in plain.keys) {
        if (candidate.toLowerCase() == lower) plain.remove(candidate);
      }
      plain[name] = value;
    });
    return _send(parsed, method, plain, body);
  }

  static bool _isChallengeResponse(LnReaderHttpResponse response) {
    final int status = response.status;
    final bool retryableStatus =
        status == 403 ||
        status == 429 ||
        status == 503 ||
        (status == 400 && response.body.isEmpty);
    if (!retryableStatus) return false;
    final String body = response.body;
    if (body.isEmpty) return true;
    final String lower = body.toLowerCase();
    return lower.contains('just a moment') ||
        lower.contains('cf-chl') ||
        lower.contains('challenge-platform') ||
        lower.contains('__cf_chl') ||
        lower.contains('attention required! | cloudflare') ||
        lower.contains('checking your browser') ||
        lower.contains('enable javascript and cookies to continue');
  }

  Future<LnReaderHttpResponse> _send(
    Uri parsed,
    String method,
    Map<String, String> headers,
    Object? body,
  ) async {
    final HttpClient client = _newClient();
    try {
      final HttpClientRequest request = await client
          .openUrl(method, parsed)
          .timeout(const Duration(seconds: 20));
      request.followRedirects = true;
      request.maxRedirects = 5;
      headers.forEach((String name, String value) {
        request.headers.set(name, value);
      });
      if (body != null && method != 'GET' && method != 'HEAD') {
        if (body is String) {
          final List<int> bytes = utf8.encode(body);
          request.contentLength = bytes.length;
          request.add(bytes);
        } else if (body is List<int>) {
          request.contentLength = body.length;
          request.add(body);
        } else {
          final List<int> bytes = utf8.encode('$body');
          request.contentLength = bytes.length;
          request.add(bytes);
        }
      }
      final HttpClientResponse response = await request
          .close()
          .timeout(fetchTimeout);
      final BytesBuilder builder = BytesBuilder(copy: false);
      await for (final List<int> chunk in response.timeout(fetchTimeout)) {
        builder.add(chunk);
        if (builder.length > maxFetchBytes) {
          throw const FormatException('Response is too large.');
        }
      }
      List<int> bytes = builder.takeBytes();
      if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
        try {
          bytes = gzip.decode(bytes);
        } catch (_) {
          // Leave raw bytes when the gzip stream is incomplete/damaged.
        }
      }
      final Map<String, String> responseHeaders = <String, String>{};
      response.headers.forEach((String name, List<String> values) {
        responseHeaders[name.toLowerCase()] = values.join(', ');
      });
      String finalUrl = parsed.toString();
      if (response.redirects.isNotEmpty) {
        final Uri last = response.redirects.last.location;
        finalUrl = parsed.resolveUri(last).toString();
      }
      return LnReaderHttpResponse(
        status: response.statusCode,
        body: utf8.decode(bytes, allowMalformed: true),
        url: finalUrl,
        headers: responseHeaders,
      );
    } finally {
      client.close(force: true);
    }
  }

  HttpClient _newClient() {
    return HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 5);
  }

  Future<void> _writeAtomic(File target, List<int> bytes) async {
    final File tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    try {
      await tmp.rename(target.path);
    } catch (_) {
      if (await target.exists()) await target.delete();
      await tmp.rename(target.path);
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  String _sanitizeId(String value) {
    final String cleaned = value.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '');
    final String trimmed = cleaned.replaceAll(RegExp(r'^\.+'), '');
    if (trimmed.isEmpty) return '';
    return trimmed.length > 96 ? trimmed.substring(0, 96) : trimmed;
  }

  String _fileStem(String file) {
    final String lower = file.toLowerCase();
    if (lower.endsWith('.js')) return file.substring(0, file.length - 3);
    return file;
  }
}

String? _text(Object? value) {
  if (value is String) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}
