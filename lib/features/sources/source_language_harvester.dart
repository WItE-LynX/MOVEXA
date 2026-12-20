import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../home/models/home_models.dart';
import 'extension_host.dart';
import 'source_auto_resolve.dart';
import 'source_capabilities.dart';
import 'source_host.dart';
import 'source_language_detector.dart';
import 'source_language_index.dart';
import 'source_library.dart';
import 'source_models.dart';

/// Keeps a background, language-agnostic audio index for every installed
/// streaming extension.
///
/// The index is filled as soon as a source is installed, not when the viewer
/// first picks a content language. MovieBox runs first because its catalogue
/// explicitly classifies dubs; every other CloudStream extension contributes
/// the language tags in its own home rows, and every extension (including
/// Aniyomi) contributes per-title evidence through [SourceLanguageDetector].
///
/// Work is incremental and persisted:
/// - a source's home feed is scanned a few pages per cycle and marked done;
/// - a title is swept once per install epoch and language result;
/// - a run that finishes schedules the next one, so the index keeps growing
///   while the app is alive.
///
/// On a relaunch the stored entries are read synchronously by the badge, so a
/// previously learned HINDI (or any other language) is visible immediately;
/// the freshness checks skip the already-finished work.
class SourceLanguageHarvester {
  SourceLanguageHarvester({
    required this.library,
    SourceHomePageLoader? homePage,
    SourceExtensionLoader? extensionLoader,
    SourceLanguageDetector? detector,
    this.maxAge = const Duration(hours: 12),
    this.startDelay = const Duration(seconds: 6),
    this.retryDelay = const Duration(minutes: 10),
    this.homePagesPerRun = 8,
    this.homeSourcesPerRun = 2,
    this.titlesPerRun = 24,
    this.maxCatalogueTitles = 800,
    this.pageDelay = const Duration(milliseconds: 150),
    this.homeTimeout = const Duration(seconds: 30),
    this.runBudget = const Duration(minutes: 8),
  })  : _homePage = homePage ?? _hostHomePage,
        _extensionLoader = extensionLoader ?? SourceHost.load,
        _ownsDetector = detector == null,
        _detector =
            detector ?? SourceLanguageDetector.forSettings(library.settings) {
    SourceLibrary.revision.addListener(_onSourcesChanged);
  }

  static final Expando<SourceLanguageHarvester> _bySettings =
      Expando<SourceLanguageHarvester>('sourceLanguageHarvester');

  static SourceLanguageHarvester forSettings(AppSettingsController settings) {
    return _bySettings[settings] ??=
        SourceLanguageHarvester(library: SourceLibrary(settings));
  }

  static Future<ExtensionHomePage?> _hostHomePage({
    required String provider,
    required String data,
    required int page,
    bool silent = true,
  }) {
    return SourceHost.homePage(
      provider: provider,
      data: data,
      page: page,
      silent: silent,
    );
  }

  final SourceLibrary library;
  final SourceHomePageLoader _homePage;
  final SourceExtensionLoader _extensionLoader;
  final SourceLanguageDetector _detector;
  final bool _ownsDetector;

  /// A completed home scan or title sweep stays valid for this long.
  final Duration maxAge;
  final Duration startDelay;
  final Duration retryDelay;
  final int homePagesPerRun;
  final int homeSourcesPerRun;
  final int titlesPerRun;
  final int maxCatalogueTitles;
  final Duration pageDelay;

  /// Upper bound for loading one provider and reading one home page. A broken
  /// extension can block inside its own network call and ignore the native
  /// 25 s timeout; without this bound the whole harvest would never finish.
  final Duration homeTimeout;

  /// Upper bound for one background run. A stuck or very slow source must not
  /// hold the queue for its full per-title timeout on every title; unfinished
  /// work is persisted and picked up by the next run.
  final Duration runBudget;

  final Map<String, _HarvestTitle> _catalogue = <String, _HarvestTitle>{};
  int _catalogueCursor = 0;
  Timer? _timer;
  Future<void>? _running;
  bool _restartRequested = false;
  bool _disposed = false;

  // v3 retries the v2 "done" markers written when AllMovieLand received an
  // empty home data; the host now resolves that to the provider's first feed.
  static const String _homeStatePrefix = 'sources.langharvest.v3.home.';

  /// Remembers the current Home feed so the per-title sweep can run in the
  /// background even while the user is on Sources or Settings. Only the live
  /// process keeps this list; the learned languages are already persisted.
  void offerCatalogue(ContentType type, Iterable<MediaTitle> titles) {
    if (_disposed) return;
    for (final MediaTitle title in titles) {
      final String key = _catalogueKey(type, title);
      if (key.isEmpty) continue;
      _catalogue[key] = _HarvestTitle(title: title, type: type);
    }
    while (_catalogue.length > maxCatalogueTitles) {
      _catalogue.remove(_catalogue.keys.first);
    }
    if (_catalogue.isNotEmpty) {
      if (_running != null) {
        _restartRequested = true;
      } else {
        _schedule(const Duration(seconds: 2));
      }
    }
  }

  void start({bool immediate = false}) {
    if (_disposed || _running != null) return;
    _schedule(immediate ? const Duration(seconds: 1) : startDelay);
  }

  void _schedule(Duration delay) {
    if (_disposed || _running != null) return;
    _timer?.cancel();
    _timer = Timer(delay, () {
      unawaited(_run());
    });
  }

  Future<void> _run() async {
    if (_disposed || _running != null) return;
    final Future<void> run = _doRun().catchError((Object error) {
      debugPrint('MOVEXA_LANG_HARVEST error=$error');
    }).whenComplete(() {
      _running = null;
      if (!_disposed && _hasSources()) {
        // A source installed while this run was in flight is new evidence:
        // start again promptly instead of waiting out the retry interval.
        if (_restartRequested) {
          _restartRequested = false;
          _schedule(const Duration(seconds: 1));
        } else {
          _schedule(retryDelay);
        }
      }
    });
    _running = run;
    await run;
  }

  Future<void> _doRun() async {
    final List<SourceEntry> sources = _streamingSources();
    if (sources.isEmpty) return;
    final DateTime deadline = DateTime.now().add(runBudget);
    debugPrint(
      'MOVEXA_LANG_HARVEST start sources=${sources.length} '
      'catalogue=${_catalogue.length}',
    );

    // MovieBox's explicit Hindi-dub classifications are the richest and most
    // trustworthy evidence, so they always run before generic extension scans.
    try {
      await MovieBoxHindiIndex.forSettings(library.settings).refreshIfStale();
    } catch (error) {
      debugPrint('MOVEXA_LANG_HARVEST moviebox_index_error=$error');
    }

    int homeScanned = 0;
    for (final SourceEntry source in sources) {
      if (homeScanned >= homeSourcesPerRun) break;
      if (!DateTime.now().isBefore(deadline)) break;
      if (_isMovieBox(source) || !_isCloudStreamSource(source)) continue;
      if (_homeFresh(source)) continue;
      await _harvestHome(source, deadline);
      homeScanned++;
    }

    final int titles = await _harvestCatalogue(deadline);
    debugPrint(
      'MOVEXA_LANG_HARVEST done sources=${sources.length} '
      'home=$homeScanned titles=$titles '
      'catalogue=${_catalogue.length}',
    );
  }

  List<SourceEntry> _streamingSources() {
    final List<SourceEntry> result = <SourceEntry>[];
    for (final SourceEntry source in library.resolveSources) {
      if (source.kind != SourceKind.streaming || source.preview) continue;
      if (!library.sourceInstalled(source) || !library.sourceEnabled(source)) {
        continue;
      }
      final String path = library.extensionPath(source) ?? '';
      if (path.isEmpty) continue;
      result.add(source);
    }
    if (result.length < 2) return result;
    final Map<String, int> order = <String, int>{
      for (int index = 0; index < result.length; index++)
        result[index].id: index,
    };
    result.sort((SourceEntry a, SourceEntry b) {
      final int byMovieBox =
          (_isMovieBox(a) ? 0 : 1).compareTo(_isMovieBox(b) ? 0 : 1);
      if (byMovieBox != 0) return byMovieBox;
      return (order[a.id] ?? 0).compareTo(order[b.id] ?? 0);
    });
    return result;
  }

  bool _hasSources() => _streamingSources().isNotEmpty;

  bool _isMovieBox(SourceEntry source) {
    final String provider = library.extensionProvider(source).toLowerCase();
    final String haystack =
        '${source.name} ${source.internalName ?? ''} $provider'.toLowerCase();
    return haystack.contains('moviebox');
  }

  /// The generic home-page bridge belongs to the CloudStream host. Aniyomi and
  /// Mihon have no `getMainPage`; their evidence comes from the per-title
  /// sweep instead.
  bool _isCloudStreamSource(SourceEntry source) {
    final String provider = library.extensionProvider(source);
    if (SourceHost.isAniyomiProvider(provider) ||
        SourceHost.isMihonProvider(provider)) {
      return false;
    }
    final String ecosystem = library.ecosystemForSource(source)?.id ?? '';
    return ecosystem.isEmpty ||
        ecosystem == 'cloudstream' ||
        ecosystem == 'movexa';
  }

  Future<void> _harvestHome(SourceEntry source, DateTime deadline) async {
    final String provider = library.extensionProvider(source);
    final String path = library.extensionPath(source) ?? '';
    if (path.isEmpty || provider.isEmpty) return;
    try {
      await _extensionLoader(path).timeout(homeTimeout);
    } on TimeoutException {
      debugPrint('MOVEXA_LANG_HARVEST load_timeout=${source.name}');
      return;
    } catch (_) {
      // A cached provider may already be loaded even when reloading fails.
    }

    _HomeState state = _readHomeState(source);
    if (state.done && !_homeFresh(source)) {
      state = const _HomeState();
    }
    int page = state.page < 1 ? 1 : state.page;
    bool done = false;
    int requests = 0;
    final SourceLanguageIndex index = SourceLanguageIndex(library.settings);
    int recorded = 0;

    try {
      for (int step = 0; step < homePagesPerRun; step++) {
        if (!DateTime.now().isBefore(deadline)) break;
        requests++;
        final ExtensionHomePage? home = await _homePage(
          provider: provider,
          data: '',
          page: page,
          silent: true,
        ).timeout(homeTimeout);
        if (home == null || home.lists.isEmpty) {
          done = true;
          break;
        }
        final List<ExtensionSearchResult> rows = <ExtensionSearchResult>[
          for (final ExtensionHomeList list in home.lists) ...list.items,
        ];
        if (rows.isEmpty) {
          done = true;
          break;
        }
        final List<SourceIndexEntry> entries = <SourceIndexEntry>[];
        final Set<String> pageLanguages = <String>{};
        for (final ExtensionSearchResult row in rows) {
          final String name = row.name.trim();
          if (name.isEmpty) continue;
          final Set<String> tags = taggedAudioLanguages(name);
          if (tags.isEmpty) continue;
          pageLanguages.addAll(tags);
          final ({int start, int end})? seasons = sourceResultSeasonRange(name);
          final String type = (row.type ?? '').trim().toLowerCase();
          entries.add(
            SourceIndexEntry(
              name: name,
              languages: tags,
              source: '${source.name} • home',
              evidence: 'extension.tag',
              observedAt: DateTime.now(),
              year: _releaseYear(name),
              seasonStart: seasons?.start,
              seasonEnd: seasons?.end,
              kind: type.contains('movie')
                  ? 'movie'
                  : type.isEmpty
                      ? 'unknown'
                      : 'series',
            ),
          );
        }
        if (entries.isNotEmpty) {
          index.recordAll(entries);
          recorded += entries.length;
        }
        if (pageLanguages.isNotEmpty) {
          library.capabilities.write(
            source,
            library.capabilities.read(source).merge(
                  SourceCapability(audioLanguages: pageLanguages),
                ),
          );
        }
        page++;
        if (!home.hasNext) {
          done = true;
          break;
        }
        if (pageDelay > Duration.zero) {
          await Future<void>.delayed(pageDelay);
        }
      }
    } on TimeoutException {
      // A slow provider is not necessarily broken. Keep the cursor so the next
      // run resumes at the same page instead of hiding the source for [maxAge].
      debugPrint('MOVEXA_LANG_HARVEST home_timeout=${source.name} page=$page');
    } catch (error) {
      // Do not retry a broken home feed every cycle; the per-title sweep still
      // covers this source. A later app version or source update retries after
      // [maxAge].
      debugPrint('MOVEXA_LANG_HARVEST home_error=${source.name}: $error');
      done = true;
    }

    _writeHomeState(
      source,
      _HomeState(
        at: DateTime.now().millisecondsSinceEpoch,
        page: done ? 1 : page,
        done: done,
      ),
    );
    if (recorded > 0) {
      debugPrint(
        'MOVEXA_LANG_HARVEST home=${source.name} pages=$requests '
        'recorded=$recorded page=$page done=$done',
      );
    } else {
      debugPrint(
        'MOVEXA_LANG_HARVEST home=${source.name} pages=$requests '
        'recorded=0 page=$page done=$done',
      );
    }
  }

  Future<int> _harvestCatalogue(DateTime deadline) async {
    final List<_HarvestTitle> items = _catalogue.values.toList(growable: false);
    if (items.isEmpty) return 0;
    final int take = titlesPerRun <= 0
        ? items.length
        : (titlesPerRun < items.length ? titlesPerRun : items.length);
    final int start = _catalogueCursor % items.length;
    int scanned = 0;
    for (int offset = 0; offset < take; offset++) {
      if (_disposed || !DateTime.now().isBefore(deadline)) break;
      final _HarvestTitle item = items[(start + offset) % items.length];
      await _detector.harvest(item.title, item.type);
      scanned++;
      debugPrint(
        'MOVEXA_LANG_HARVEST title=${item.title.title} scanned=$scanned',
      );
      if (pageDelay > Duration.zero) {
        await Future<void>.delayed(pageDelay);
      }
    }
    _catalogueCursor = (start + scanned) % items.length;
    return scanned;
  }

  _HomeState _readHomeState(SourceEntry source) {
    final String raw = library.settings.getPref<String>(
      '$_homeStatePrefix${source.id}',
      '',
    );
    if (raw.isEmpty) return const _HomeState();
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return const _HomeState();
      final Object? at = decoded['at'];
      final Object? page = decoded['page'];
      return _HomeState(
        at: at is num ? at.toInt() : 0,
        page: page is num ? page.toInt() : 1,
        done: decoded['done'] == true,
      );
    } catch (_) {
      return const _HomeState();
    }
  }

  void _writeHomeState(SourceEntry source, _HomeState state) {
    library.settings.setPrefStringQuiet(
      '$_homeStatePrefix${source.id}',
      jsonEncode(<String, Object?>{
        'at': state.at,
        'page': state.page,
        'done': state.done,
      }),
    );
  }

  bool _homeFresh(SourceEntry source) {
    final _HomeState state = _readHomeState(source);
    if (!state.done || state.at <= 0) return false;
    final DateTime at = DateTime.fromMillisecondsSinceEpoch(state.at);
    return DateTime.now().difference(at) < maxAge;
  }

  void _onSourcesChanged() {
    if (_disposed) return;
    if (_running != null) {
      _restartRequested = true;
      return;
    }
    start(immediate: true);
  }

  static String _catalogueKey(ContentType type, MediaTitle title) {
    final String id = title.id.trim().isNotEmpty
        ? normalizedTitleKey(title.id)
        : normalizedTitleKey(title.title);
    if (id.isEmpty) return '';
    return '${type.name}:$id';
  }

  /// A release year only when the catalogue spells it as a decoration
  /// (`(2019)` or a trailing `2019`). A title like `1917` is not a year claim.
  static int? _releaseYear(String name) {
    final Match? match =
        RegExp(r'[\(\[]\s*((?:19|20)\d{2})\s*[\)\]]').firstMatch(name) ??
            RegExp(r'(?:^|\s)((?:19|20)\d{2})\s*$').firstMatch(name);
    return match == null ? null : int.tryParse(match.group(1) ?? '');
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    SourceLibrary.revision.removeListener(_onSourcesChanged);
    if (_ownsDetector) _detector.dispose();
  }

  /// Runs one harvest immediately. Tests use this instead of waiting out the
  /// background start delay.
  @visibleForTesting
  Future<void> runNow() => _run();
}

class _HarvestTitle {
  const _HarvestTitle({required this.title, required this.type});

  final MediaTitle title;
  final ContentType type;
}

class _HomeState {
  const _HomeState({this.at = 0, this.page = 1, this.done = false});

  final int at;
  final int page;
  final bool done;
}
