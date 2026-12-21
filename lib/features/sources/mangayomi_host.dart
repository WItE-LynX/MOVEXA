import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zangetsu_source_bridge/zangetsu_source_bridge.dart';

import 'extension_host.dart';
import 'mihon_host.dart' show SourcePage;

/// Dart host for Mangayomi sources (JavaScript and Dart).
///
/// Installed source code and `installed.json` live under the app support
/// directory at `mangayomi/sources/`. Each source runs in its own isolate via
/// [MangayomiRuntimeWorker]; provider tokens returned to the rest of the app
/// are the stable Mangayomi source keys (`mg:<repo-hash>:<type>:<lang>:<id>`).
class MangayomiHost {
  MangayomiHost._();

  static final MangayomiHost instance = MangayomiHost._();

  static const String providerPrefix = 'mg:';
  static const Duration callTimeout = Duration(seconds: 30);

  /// Stream resolution can be slower than listing calls: some sources wait
  /// for the provider to build/package a direct file on first play.
  static const Duration linksTimeout = Duration(seconds: 90);

  static bool get supported => debugSupported ?? Platform.isAndroid;

  /// Test seams.
  @visibleForTesting
  static bool? debugSupported;

  /// Overrides the directory that stores `installed.json` and `<hash>.source`.
  @visibleForTesting
  static Directory? debugDirectory;

  static bool isMangayomiProvider(String provider) =>
      provider.startsWith(providerPrefix);

  /// True for a code file stored by [MangayomiExtensionService].
  static bool isMangayomiPath(String path) {
    final String normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.endsWith('.source');
  }

  MangayomiExtensionService? _service;
  String? _serviceDirectory;
  Future<void> _queue = Future<void>.value();

  final Map<String, MangayomiSource> _sources = <String, MangayomiSource>{};
  final Map<String, InstalledMangayomiSource> _installed =
      <String, InstalledMangayomiSource>{};
  final Map<String, _WorkerEntry> _workers = <String, _WorkerEntry>{};
  final Map<String, Future<MangayomiRuntimeWorker>> _workerLoads =
      <String, Future<MangayomiRuntimeWorker>>{};
  final Map<String, Map<String, String>> _chapterNames =
      <String, Map<String, String>>{};

  void _ensureSupported() {
    if (!supported) {
      throw UnsupportedError('Mangayomi sources run on Android only.');
    }
  }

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

  Future<MangayomiExtensionService> _serviceInstance() async {
    final Directory dir = await _sourcesDirectory();
    final MangayomiExtensionService? existing = _service;
    if (existing != null && _serviceDirectory == dir.path) return existing;
    existing?.dispose();
    final MangayomiExtensionService service = MangayomiExtensionService(dir);
    _service = service;
    _serviceDirectory = dir.path;
    return service;
  }

  Future<Directory> _sourcesDirectory() async {
    final Directory? override = debugDirectory;
    if (override != null) {
      await override.create(recursive: true);
      return override;
    }
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(
      '${support.path}${Platform.pathSeparator}mangayomi'
      '${Platform.pathSeparator}sources',
    );
    await dir.create(recursive: true);
    return dir;
  }

  // -------------------------------------------------------------------------
  // Install / load / uninstall
  // -------------------------------------------------------------------------

  /// Downloads, stores and registers one Mangayomi source from its repository
  /// manifest row.
  Future<List<ExtensionProvider>> install({
    required String url,
    String? name,
    Map<String, dynamic>? manifest,
  }) async {
    _ensureSupported();
    if (manifest == null || manifest.isEmpty) {
      throw const FormatException(
        'This source is missing its repository metadata. Refresh the '
        'repository and try again.',
      );
    }
    final Map<String, dynamic> raw = Map<String, dynamic>.from(manifest);
    final String repositoryUrl = _repositoryOf(raw, url);
    final Map<String, dynamic> data = _manifestForBridge(raw, url);
    final MangayomiSource source =
        MangayomiSource.fromManifest(data, Uri.parse(repositoryUrl));
    return _serialized(() async {
      final MangayomiExtensionService service = await _serviceInstance();
      final InstalledMangayomiSource installed = await service.install(source);
      _installed[source.key] = installed;
      _sources[source.key] = source;
      _chapterNames[source.key] = <String, String>{};
      return <ExtensionProvider>[providerFor(installed)];
    });
  }

  /// Reloads metadata for an already installed code file so the source can be
  /// called without reinstalling after a restart.
  Future<List<ExtensionProvider>> load(String path) async {
    _ensureSupported();
    if (!isMangayomiPath(path)) {
      throw StateError('Not a Mangayomi source file.');
    }
    return _serialized(() async {
      final MangayomiExtensionService service = await _serviceInstance();
      final List<InstalledMangayomiSource> all = await service.installed();
      for (final InstalledMangayomiSource item in all) {
        _installed[item.source.key] = item;
        _sources[item.source.key] = item.source;
      }
      final String wanted = _normalizePath(path);
      InstalledMangayomiSource? match;
      for (final InstalledMangayomiSource item in all) {
        if (_normalizePath(item.codeFile.path) == wanted) {
          match = item;
          break;
        }
      }
      if (match == null) {
        throw StateError('This Mangayomi source is not installed.');
      }
      return <ExtensionProvider>[providerFor(match)];
    });
  }

  ExtensionProvider providerFor(InstalledMangayomiSource installed) {
    final MangayomiSource source = installed.source;
    return ExtensionProvider(
      name: source.key,
      pluginPath: installed.codeFile.path,
      mainUrl: source.baseUrl.toString(),
      lang: source.language,
      types: <String>[
        switch (source.contentType) {
          MangayomiContentType.manga => 'Manga',
          MangayomiContentType.video => 'Anime',
          MangayomiContentType.novel => 'Novel',
        },
      ],
    );
  }

  Future<void> uninstall(String path) async {
    _ensureSupported();
    await _serialized(() async {
      final MangayomiExtensionService service = await _serviceInstance();
      final String wanted = _normalizePath(path);
      String? key;
      for (final InstalledMangayomiSource item in (await service.installed())) {
        if (_normalizePath(item.codeFile.path) == wanted) {
          key = item.source.key;
          break;
        }
      }
      if (key == null) {
        final File file = File(path);
        if (await file.exists()) {
          try {
            await file.delete();
          } catch (_) {}
        }
        return;
      }
      await _dropWorker(key);
      await service.uninstall(key);
      _installed.remove(key);
      _sources.remove(key);
      _chapterNames.remove(key);
    });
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
    final int targetPage = page < 1 ? 1 : page;
    try {
      return await _run(provider, (MangayomiRuntimeWorker worker) async {
        final MangayomiSource? source = _sources[provider];
        MPages? popular;
        MPages? latest;
        Object? failure;
        StackTrace? failureTrace;
        await Future.wait<void>(<Future<void>>[
          worker.getPopular(targetPage).then<void>((MPages value) {
            popular = value;
          }).catchError((Object error, StackTrace stackTrace) {
            failure = error;
            failureTrace = stackTrace;
          }),
          worker.getLatestUpdates(targetPage).then<void>((MPages value) {
            latest = value;
          }).catchError((Object _) {}),
        ]);
        final List<ExtensionSearchResult> popularItems =
            _mapItems(source, popular?.list ?? const <MManga>[], provider);
        final List<ExtensionSearchResult> latestItems =
            _mapItems(source, latest?.list ?? const <MManga>[], provider);
        if (popularItems.isEmpty &&
            latestItems.isEmpty &&
            failure != null &&
            !silent) {
          Error.throwWithStackTrace(failure!, failureTrace!);
        }
        if (popularItems.isEmpty && latestItems.isEmpty) {
          return const ExtensionHomePage();
        }
        return ExtensionHomePage(
          lists: <ExtensionHomeList>[
            if (popularItems.isNotEmpty)
              ExtensionHomeList(name: 'Popular', items: popularItems),
            if (latestItems.isNotEmpty)
              ExtensionHomeList(name: 'Latest', items: latestItems),
          ],
          hasNext: (popular?.hasNextPage ?? false) ||
              (latest?.hasNextPage ?? false),
        );
      });
    } catch (_) {
      if (silent) return const ExtensionHomePage();
      rethrow;
    }
  }

  Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) async {
    _ensureSupported();
    return _run(provider, (MangayomiRuntimeWorker worker) async {
      // Mangayomi sources expect the current filter state (from
      // `getFilterList()`) on every search; e.g. Weeb Central indexes
      // `filters[0].values[filters[0].state]` and crashes on an empty list.
      List<dynamic> filters = const <dynamic>[];
      try {
        filters = await worker.getFilterList();
      } catch (_) {
        // Sources without filter support simply search with no filters.
      }
      final MPages result = await worker.search(query, 1, filters);
      return _mapItems(_sources[provider], result.list, provider);
    });
  }

  Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) async {
    _ensureSupported();
    try {
      return await _run(provider, (MangayomiRuntimeWorker worker) async {
        final MManga manga = await worker.getDetail(url);
        final MangayomiSource? source = _sources[provider];
        final List<MChapter> chapters =
            manga.chapters ?? const <MChapter>[];
        final List<ExtensionEpisode> episodes =
            _chaptersToEpisodes(source, chapters, provider);
        final String mediaName = (manga.name ?? '').trim();
        final String plot = (manga.description ?? '').trim();
        return ExtensionMedia(
          name: mediaName.isEmpty ? (name ?? 'Untitled') : mediaName,
          url: url,
          apiName: provider,
          type: _typeLabel(source),
          posterUrl: _resolveNullable(source, manga.imageUrl),
          plot: plot.isEmpty ? null : plot,
          episodes: episodes,
        );
      });
    } catch (_) {
      if (silent) return null;
      rethrow;
    }
  }

  Future<ExtensionLinks> links({
    required String provider,
    required String data,
    bool fast = false,
    bool silent = false,
  }) async {
    _ensureSupported();
    const ExtensionLinks empty = ExtensionLinks(
      links: <ExtensionLink>[],
      subtitles: <ExtensionSubtitle>[],
      completed: true,
      done: true,
    );
    try {
      return await _run(provider, (MangayomiRuntimeWorker worker) async {
        final List<MVideo> videos = await worker.getVideoList(
          data,
          timeout: linksTimeout,
        );
        final MangayomiSource? source = _sources[provider];
        final List<ExtensionLink> links = <ExtensionLink>[];
        final List<ExtensionSubtitle> subtitles = <ExtensionSubtitle>[];
        final Set<String> seenSubtitles = <String>{};
        for (final MVideo video in videos) {
          final String url = _resolve(source, video.url) ?? '';
          if (url.isEmpty) continue;
          final String quality = video.quality.trim();
          final Map<String, String> headers = _headersOf(video.headers);
          links.add(
            ExtensionLink(
              url: url,
              name: quality.isEmpty ? 'Video' : quality,
              isM3u8: _isHls(url),
              quality: quality.isEmpty ? null : quality,
              headers: headers,
            ),
          );
          for (final Track track in video.subtitles ?? const <Track>[]) {
            final String file = _resolve(source, track.file) ?? '';
            if (file.isEmpty) continue;
            final String label = (track.label ?? '').trim();
            if (!seenSubtitles.add('$file\u0000$label')) continue;
            subtitles.add(
              ExtensionSubtitle(url: file, lang: label.isEmpty ? null : label),
            );
          }
        }
        return ExtensionLinks(
          links: links,
          subtitles: subtitles,
          completed: true,
          done: true,
        );
      });
    } catch (_) {
      if (silent) return empty;
      rethrow;
    }
  }

  Future<ExtensionLinks> pollLinks({
    required String provider,
    required String data,
  }) {
    return links(provider: provider, data: data);
  }

  Future<List<SourcePage>> pages({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    return _run(provider, (MangayomiRuntimeWorker worker) async {
      final List<MPage> raw = await worker.getPageList(data);
      final MangayomiSource? source = _sources[provider];
      final List<SourcePage> result = <SourcePage>[];
      for (final MPage page in raw) {
        final String url = _resolve(source, page.url) ?? '';
        if (url.isEmpty) continue;
        result.add(
          SourcePage(
            index: result.length,
            url: url,
            headers: _headersOf(page.headers),
          ),
        );
      }
      return result;
    });
  }

  /// Fetches one chapter's HTML. [data] is the chapter `url` returned in the
  /// episodes of [loadMedia]; the chapter display name is remembered so
  /// sources that key chapters by name keep working.
  Future<String> chapterHtml({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    return _run(provider, (MangayomiRuntimeWorker worker) async {
      final String chapterName = _chapterNames[provider]?[data] ?? '';
      return worker.getHtmlContent(chapterName, data);
    });
  }

  Future<bool> hasSettings({required String provider}) async => false;

  Future<bool> openSettings({required String provider, String? title}) async =>
      false;

  Future<String?> sourceUrl(String provider) async {
    final MangayomiSource? source =
        _sources[provider] ?? await _lookupSource(provider);
    if (source == null) return null;
    return source.baseUrl.toString();
  }

  Future<String?> sourceName(String provider) async {
    final MangayomiSource? source =
        _sources[provider] ?? await _lookupSource(provider);
    return source?.name;
  }

  Future<bool> resetData({required String provider}) async => false;

  // -------------------------------------------------------------------------
  // Internals
  // -------------------------------------------------------------------------

  Future<MangayomiSource?> _lookupSource(String provider) async {
    if (!supported) return null;
    try {
      final MangayomiExtensionService service = await _serviceInstance();
      for (final InstalledMangayomiSource item in await service.installed()) {
        _installed[item.source.key] = item;
        _sources[item.source.key] = item.source;
      }
    } catch (_) {
      // A source that is not on disk simply has no site URL yet.
    }
    return _sources[provider];
  }

  Future<T> _run<T>(
    String provider,
    Future<T> Function(MangayomiRuntimeWorker worker) operation,
  ) async {
    final _WorkerEntry entry = await _workerEntry(provider);
    entry.active++;
    try {
      return await operation(entry.worker);
    } finally {
      entry.active--;
      await _trimWorkers();
    }
  }

  Future<_WorkerEntry> _workerEntry(String provider) async {
    final _WorkerEntry? existing = _workers.remove(provider);
    if (existing != null) {
      _workers[provider] = existing;
      return existing;
    }
    Future<MangayomiRuntimeWorker>? load = _workerLoads[provider];
    if (load == null) {
      load = _loadWorker(provider);
      _workerLoads[provider] = load;
    }
    final MangayomiRuntimeWorker worker;
    try {
      worker = await load;
    } catch (_) {
      _workerLoads.remove(provider);
      rethrow;
    }
    _workerLoads.remove(provider);
    return _workers.putIfAbsent(provider, () => _WorkerEntry(worker));
  }

  Future<MangayomiRuntimeWorker> _loadWorker(String provider) async {
    MangayomiExtensionService service = await _serviceInstance();
    InstalledMangayomiSource? item = _installed[provider];
    if (item == null) {
      for (final InstalledMangayomiSource candidate
          in await service.installed()) {
        _installed[candidate.source.key] = candidate;
        _sources[candidate.source.key] = candidate.source;
      }
      item = _installed[provider];
    }
    if (item == null) {
      throw StateError('This Mangayomi source is not installed.');
    }
    final String code = await item.codeFile.readAsString();
    return MangayomiRuntimeWorker(
      item.source.toRuntimeSource(),
      code,
      item.source.codeLanguage,
      callTimeout: callTimeout,
    );
  }

  Future<void> _trimWorkers() async {
    while (_workers.length > 2) {
      String? idleKey;
      for (final MapEntry<String, _WorkerEntry> entry in _workers.entries) {
        if (entry.value.active == 0) {
          idleKey = entry.key;
          break;
        }
      }
      if (idleKey == null) return;
      final _WorkerEntry entry = _workers.remove(idleKey)!;
      await entry.worker.dispose();
    }
  }

  Future<void> _dropWorker(String key) async {
    final Future<MangayomiRuntimeWorker>? load = _workerLoads.remove(key);
    final _WorkerEntry? entry = _workers.remove(key);
    if (entry != null) {
      await entry.worker.dispose();
    }
    if (load != null) {
      try {
        final MangayomiRuntimeWorker worker = await load;
        await worker.dispose();
      } catch (_) {}
    }
  }

  List<ExtensionSearchResult> _mapItems(
    MangayomiSource? source,
    List<MManga> list,
    String provider,
  ) {
    final List<ExtensionSearchResult> results = <ExtensionSearchResult>[];
    for (final MManga manga in list) {
      final String link = (manga.link ?? '').trim();
      if (link.isEmpty) continue;
      final String title = (manga.name ?? '').trim();
      results.add(
        ExtensionSearchResult(
          name: title.isEmpty ? 'Untitled' : title,
          url: link,
          apiName: provider,
          type: _typeLabel(source),
          posterUrl: _resolveNullable(source, manga.imageUrl),
        ),
      );
    }
    return results;
  }

  List<ExtensionEpisode> _chaptersToEpisodes(
    MangayomiSource? source,
    List<MChapter> chapters,
    String provider,
  ) {
    final Map<String, String> names = _chapterNames.putIfAbsent(
      provider,
      () => <String, String>{},
    );
    final List<_ChapterDraft> drafts = <_ChapterDraft>[];
    int ordinal = 0;
    for (final MChapter chapter in chapters) {
      final String url = (chapter.url ?? '').trim();
      if (url.isEmpty) continue;
      ordinal++;
      final String rawName = (chapter.name ?? '').trim();
      final String name = rawName.isEmpty ? 'Chapter $ordinal' : rawName;
      names[url] = name;
      final String? scanlator = (chapter.scanlator ?? '').trim().isEmpty
          ? null
          : chapter.scanlator!.trim();
      final String? date = _uploadDate(chapter.dateUpload);
      final String? description = scanlator == null
          ? date
          : (date == null ? scanlator : '$scanlator · $date');
      drafts.add(
        _ChapterDraft(
          name: name,
          url: url,
          number: _firstNumber(chapter.name),
          description: description,
        ),
      );
    }
    if (drafts.length >= 2 &&
        drafts.every((_ChapterDraft draft) => draft.number != null)) {
      drafts.sort(
        (_ChapterDraft a, _ChapterDraft b) => a.number!.compareTo(b.number!),
      );
    }
    final List<ExtensionEpisode> episodes = <ExtensionEpisode>[];
    for (int index = 0; index < drafts.length; index++) {
      final _ChapterDraft draft = drafts[index];
      final double? number = draft.number;
      final int? episodeNumber = number != null &&
              number > 0 &&
              number == number.roundToDouble()
          ? number.toInt()
          : null;
      episodes.add(
        ExtensionEpisode(
          name: draft.name,
          data: draft.url,
          episode: episodeNumber,
          description: draft.description,
        ),
      );
    }
    return episodes;
  }

  String? _typeLabel(MangayomiSource? source) {
    if (source == null) return null;
    return switch (source.contentType) {
      MangayomiContentType.manga => 'Manga',
      MangayomiContentType.video => 'Anime',
      MangayomiContentType.novel => 'Novel',
    };
  }

  String _repositoryOf(Map<String, dynamic> raw, String codeUrl) {
    final Object? repo = raw['_repository'];
    if (repo is String && repo.trim().isNotEmpty) return repo.trim();
    return codeUrl;
  }

  Map<String, dynamic> _manifestForBridge(
    Map<String, dynamic> raw,
    String fallbackCodeUrl,
  ) {
    final Map<String, dynamic> data = Map<String, dynamic>.from(raw);
    data.remove('_repository');
    final Object? code = data['sourceCodeUrl'];
    if ((code is! String || code.trim().isEmpty) &&
        fallbackCodeUrl.trim().isNotEmpty) {
      data['sourceCodeUrl'] = fallbackCodeUrl.trim();
    }
    String? optText(Object? value) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
      return null;
    }

    for (final String key in <String>[
      'dateFormat',
      'dateFormatLocale',
      'additionalParams',
      'notes',
      'appMinVerReq',
    ]) {
      data[key] = optText(data[key]);
    }
    for (final String key in <String>['isNsfw', 'hasCloudflare', 'isFullData']) {
      data[key] = raw[key] == true;
    }
    final Object? icon = raw['iconUrl'];
    data['iconUrl'] = icon is String ? icon : '';
    final Object? api = raw['apiUrl'];
    data['apiUrl'] = api is String ? api : '';
    return data;
  }

  Map<String, String> _headersOf(Map<String, String>? headers) {
    final Map<String, String> result = <String, String>{};
    if (headers == null) return result;
    headers.forEach((String key, String value) {
      final String trimmedKey = key.trim();
      if (trimmedKey.isEmpty || value.trim().isEmpty) return;
      result[trimmedKey] = value;
    });
    return result;
  }

  String? _resolve(MangayomiSource? source, String? value) {
    if (value == null || value.isEmpty) return value;
    final Uri? uri = Uri.tryParse(value);
    if (uri == null || uri.hasScheme || source == null) return value;
    return source.baseUrl.resolveUri(uri).toString();
  }

  String? _resolveNullable(MangayomiSource? source, String? value) {
    if (value == null || value.isEmpty) return null;
    return _resolve(source, value);
  }

  bool _isHls(String url) {
    final String path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return path.endsWith('.m3u8');
  }

  double? _firstNumber(String? name) {
    final RegExpMatch? match =
        RegExp(r'\d+(?:\.\d+)?').firstMatch(name ?? '');
    if (match == null) return null;
    return double.tryParse(match.group(0)!);
  }

  String? _uploadDate(String? value) {
    if (value == null) return null;
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final int? timestamp = int.tryParse(trimmed);
    if (timestamp == null || timestamp < 100000000) return trimmed;
    final int milliseconds =
        timestamp < 100000000000 ? timestamp * 1000 : timestamp;
    try {
      return DateTime.fromMillisecondsSinceEpoch(milliseconds)
          .toIso8601String();
    } on RangeError {
      return trimmed;
    }
  }

  static String _normalizePath(String path) =>
      path.replaceAll('\\', '/').toLowerCase();

  /// Disposes cached isolates and the service; used between host tests.
  @visibleForTesting
  Future<void> debugDispose() async {
    final List<_WorkerEntry> entries = _workers.values.toList();
    _workers.clear();
    _workerLoads.clear();
    for (final _WorkerEntry entry in entries) {
      try {
        await entry.worker.dispose();
      } catch (_) {}
    }
    _installed.clear();
    _sources.clear();
    _chapterNames.clear();
    _service?.dispose();
    _service = null;
    _serviceDirectory = null;
    _queue = Future<void>.value();
  }
}

class _WorkerEntry {
  _WorkerEntry(this.worker);

  final MangayomiRuntimeWorker worker;
  int active = 0;
}

class _ChapterDraft {
  const _ChapterDraft({
    required this.name,
    required this.url,
    required this.number,
    required this.description,
  });

  final String name;
  final String url;
  final double? number;
  final String? description;
}
