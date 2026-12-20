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
import 'source_library.dart';
import 'source_models.dart';

/// One real audio observation from a source catalogue listing.
///
/// The record is only ever created from an explicit language list ("Hindi
/// dub") or a `[Hindi]` result tag. It is never derived from a title's original
/// language, so a Japanese anime does not become HINDI without evidence.
class SourceIndexEntry {
  const SourceIndexEntry({
    required this.name,
    required this.languages,
    required this.source,
    required this.evidence,
    required this.observedAt,
    this.year,
    this.seasonStart,
    this.seasonEnd,
    this.kind = 'unknown',
  });

  /// The catalogue name the source used, e.g. `Demon Slayer (2019)`.
  final String name;
  final Set<String> languages;
  final String source;
  final String evidence;
  final DateTime observedAt;
  final int? year;

  /// `S1-S4` style range when the catalogue row advertises seasons.
  final int? seasonStart;
  final int? seasonEnd;

  /// `movie`, `series` or `unknown`, from the source result type.
  final String kind;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'name': name,
      'year': year,
      'seasonStart': seasonStart,
      'seasonEnd': seasonEnd,
      'kind': kind,
      'languages': languages.toList()..sort(),
      'source': source,
      'evidence': evidence,
      'at': observedAt.millisecondsSinceEpoch,
    };
  }

  static SourceIndexEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String? name = raw['name'] is String ? raw['name'] as String : null;
    if (name == null || name.trim().isEmpty) return null;
    final Set<String> languages = <String>{
      for (final Object? value in (raw['languages'] is List
          ? raw['languages'] as List<Object?>
          : const <Object?>[]))
        if (value is String && value.trim().isNotEmpty)
          value.trim().toLowerCase(),
    };
    if (languages.isEmpty) return null;
    return SourceIndexEntry(
      name: name,
      languages: languages,
      source: raw['source'] is String ? raw['source'] as String : '',
      evidence: raw['evidence'] is String ? raw['evidence'] as String : '',
      observedAt: DateTime.fromMillisecondsSinceEpoch(
        raw['at'] is num ? (raw['at'] as num).toInt() : 0,
      ),
      year: raw['year'] is num ? (raw['year'] as num).toInt() : null,
      seasonStart: raw['seasonStart'] is num
          ? (raw['seasonStart'] as num).toInt()
          : null,
      seasonEnd:
          raw['seasonEnd'] is num ? (raw['seasonEnd'] as num).toInt() : null,
      kind: raw['kind'] is String ? raw['kind'] as String : 'unknown',
    );
  }
}

/// Diagnostic mode for the chosen-language badge. Build with
/// `--dart-define=MOVEXA_LANGUAGE_AUDIT=true` to log every poster whose chosen
/// language has no evidence (with a reason and near-match key), and to let
/// Search rows run one silent per-title sweep. Normal builds keep the instant,
/// index-only Search behaviour.
const bool kLanguageAuditEnabled =
    bool.fromEnvironment('MOVEXA_LANGUAGE_AUDIT');

/// Persistent audio evidence harvested from a source's own language lists.
///
/// The MovieBox Hindi index is one writer. Reads run through truth guards:
/// exact normalized title key, a year guard, and a movie/series guard, so a
/// sequel, remake or unrelated row cannot paint a poster HINDI.
class SourceLanguageIndex {
  const SourceLanguageIndex(this.settings);

  final AppSettingsController settings;

  static const String _prefix = 'sources.langindex.v1.';
  static const String entryPrefix = '${_prefix}entry.';
  static const String updatedAtKey = '${_prefix}updatedAt';
  static const String attemptAtKey = '${_prefix}attemptAt';
  static const String feedVersionKey = '${_prefix}feedVersion';

  /// The feed version + MovieBox source set of the last attempt. It lets a
  /// just-changed configuration bypass the attempt cooldown exactly once, so a
  /// failed or empty run cannot spin on every poster build.
  static const String attemptSetKey = '${_prefix}attemptSet';

  /// Installed MovieBox source ids and versions at the last successful run.
  /// A new or updated MovieBox build forces one fresh catalogue harvest; other
  /// extensions installing or updating do not.
  static const String sourceSetKey = '${_prefix}sourceSet';
  static const int maxRecordsPerTitle = 12;

  /// Parsed entry lists keyed by the exact stored JSON. Poster badges ask for
  /// the same title keys on every rebuild; decoding each one again was visible
  /// on low-end devices while scrolling. A changed pref is a new raw string
  /// and therefore a natural cache miss.
  static final Map<String, List<SourceIndexEntry>> _entryCache =
      <String, List<SourceIndexEntry>>{};

  /// Every language the index has for this exact metadata title.
  Set<String> languagesFor(MediaTitle title, ContentType type) {
    if (type.isReading) return <String>{};
    final bool isMovie = _isMovieTitle(title);
    final Set<String> result = <String>{};
    for (final String key in _keysFor(title)) {
      for (final SourceIndexEntry entry in _read(key)) {
        if (!_matches(entry, title.year, isMovie)) continue;
        result.addAll(entry.languages);
      }
    }
    return result;
  }

  /// Why [wanted] is absent for [title]. Used only by the diagnostic audit
  /// build; normal badge reads stay on [languagesFor].
  String auditReason(
    MediaTitle title,
    ContentType type, {
    String wanted = 'hindi',
  }) {
    if (type.isReading) return 'reading';
    final String needle = wanted.trim().toLowerCase();
    final bool isMovie = _isMovieTitle(title);
    final Set<String> otherLanguages = <String>{};
    bool sawEntry = false;
    bool guardKind = false;
    bool guardYear = false;
    bool guardSeason = false;
    for (final String key in _keysFor(title)) {
      for (final SourceIndexEntry entry in _read(key)) {
        sawEntry = true;
        final String? reject = _rejectReason(entry, title.year, isMovie);
        if (reject == null) {
          if (needle.isEmpty || entry.languages.contains(needle)) {
            return 'index_hit';
          }
          otherLanguages.addAll(entry.languages);
        } else if (reject == 'kind') {
          guardKind = true;
        } else if (reject == 'year') {
          guardYear = true;
        } else if (reject == 'season') {
          guardSeason = true;
        }
      }
    }
    if (otherLanguages.isNotEmpty) {
      return 'other_language:${(otherLanguages.toList()..sort()).join(',')}';
    }
    final String? near = _nearKey(_keysFor(title));
    if (near != null) return 'alias_near_miss:$near';
    if (guardKind) return 'kind_reject';
    if (guardSeason) return 'season_reject';
    if (guardYear) return 'year_reject';
    return sawEntry ? 'index_hit_guard_unknown' : 'index_miss';
  }

  Set<String> _keysFor(MediaTitle title) {
    final Set<String> keys = <String>{};
    for (final String candidate in <String>[
      title.title,
      ...title.alternativeTitles,
    ]) {
      final String key = normalizedTitleKey(candidate);
      if (key.isNotEmpty) keys.add(key);
    }
    return keys;
  }

  /// Records a batch from one harvest. Keys are written once and duplicate
  /// rows (same title/year/kind) merge their languages instead of piling up.
  void recordAll(Iterable<SourceIndexEntry> entries) {
    final Map<String, SourceIndexEntry> incoming = <String, SourceIndexEntry>{};
    for (final SourceIndexEntry entry in entries) {
      final String key = normalizedTitleKey(entry.name);
      if (key.isEmpty) continue;
      final String dedupe = _recordKey(entry);
      final SourceIndexEntry? existing = incoming[dedupe];
      incoming[dedupe] = existing == null
          ? entry
          : SourceIndexEntry(
              name: existing.name,
              languages: <String>{...existing.languages, ...entry.languages},
              source: existing.source,
              evidence: existing.evidence,
              observedAt: existing.observedAt.isAfter(entry.observedAt)
                  ? existing.observedAt
                  : entry.observedAt,
              year: existing.year,
              seasonStart: existing.seasonStart,
              seasonEnd: existing.seasonEnd,
              kind: existing.kind,
            );
    }
    if (incoming.isEmpty) return;

    final Map<String, List<SourceIndexEntry>> byKey =
        <String, List<SourceIndexEntry>>{};
    for (final SourceIndexEntry entry in incoming.values) {
      byKey
          .putIfAbsent(
              normalizedTitleKey(entry.name), () => <SourceIndexEntry>[])
          .add(entry);
    }

    bool changed = false;
    for (final MapEntry<String, List<SourceIndexEntry>> group
        in byKey.entries) {
      final List<SourceIndexEntry> merged =
          List<SourceIndexEntry>.of(_read(group.key));
      for (final SourceIndexEntry entry in group.value) {
        final int index = merged.indexWhere(
          (SourceIndexEntry existing) =>
              _recordKey(existing) == _recordKey(entry),
        );
        if (index < 0) {
          merged.add(entry);
          changed = true;
          continue;
        }
        final SourceIndexEntry existing = merged[index];
        final Set<String> languages = <String>{
          ...existing.languages,
          ...entry.languages,
        };
        if (setEquals(existing.languages, languages)) continue;
        merged[index] = SourceIndexEntry(
          name: existing.name,
          languages: languages,
          source: existing.source,
          evidence: existing.evidence,
          observedAt: existing.observedAt.isAfter(entry.observedAt)
              ? existing.observedAt
              : entry.observedAt,
          year: existing.year,
          seasonStart: existing.seasonStart,
          seasonEnd: existing.seasonEnd,
          kind: existing.kind,
        );
        changed = true;
      }
      if (merged.isEmpty) continue;
      merged.sort((SourceIndexEntry a, SourceIndexEntry b) {
        final int byTime = b.observedAt.compareTo(a.observedAt);
        if (byTime != 0) return byTime;
        return a.name.compareTo(b.name);
      });
      final List<SourceIndexEntry> capped = merged.length <= maxRecordsPerTitle
          ? merged
          : merged.sublist(0, maxRecordsPerTitle);
      // Badges listen to SourceCapabilityStore.revision below; the index
      // writes are bookkeeping and must not rebuild every settings dependent.
      settings.setPrefStringQuiet(
        '$entryPrefix${group.key}',
        jsonEncode(<Map<String, Object?>>[
          for (final SourceIndexEntry entry in capped) entry.toJson(),
        ]),
      );
    }
    if (changed) SourceCapabilityStore.revision.value++;
  }

  List<SourceIndexEntry> _read(String key) {
    final String raw = settings.getPref<String>('$entryPrefix$key', '');
    if (raw.isEmpty) return const <SourceIndexEntry>[];
    final List<SourceIndexEntry>? cached = _entryCache[raw];
    if (cached != null) return cached;
    List<SourceIndexEntry> result;
    try {
      final Object? decoded = jsonDecode(raw);
      final List<SourceIndexEntry> parsed = <SourceIndexEntry>[];
      if (decoded is List) {
        for (final Object? item in decoded) {
          final SourceIndexEntry? entry = SourceIndexEntry.fromJson(item);
          if (entry != null) parsed.add(entry);
        }
      }
      result = List<SourceIndexEntry>.unmodifiable(parsed);
    } catch (_) {
      result = const <SourceIndexEntry>[];
    }
    if (_entryCache.length >= 512) _entryCache.clear();
    _entryCache[raw] = result;
    return result;
  }

  bool _matches(SourceIndexEntry entry, int titleYear, bool isMovie) {
    return _rejectReason(entry, titleYear, isMovie) == null;
  }

  /// Null when the row may prove the poster, otherwise the guard that rejected
  /// it. Movies and series never cross-prove each other.
  static String? _rejectReason(
    SourceIndexEntry entry,
    int titleYear,
    bool isMovie,
  ) {
    if (isMovie) {
      // A movie poster must never inherit a series row's seasons.
      if (entry.seasonStart != null || entry.seasonEnd != null) return 'season';
      if (entry.kind == 'series') return 'kind';
    } else if (entry.kind == 'movie') {
      // A show must not borrow a same-named movie's dub.
      return 'kind';
    }
    if (entry.year != null && titleYear > 0 && entry.year != titleYear) {
      // A multi-season listing's decorated year is its latest season, not the
      // show's first air year. Estimate the first season from the range and
      // allow the poster only inside that span (plus one year of slack). A
      // same-name remake more than a few years apart still stays rejected.
      if (isMovie || !_seasonRangeCoversYear(entry, titleYear)) {
        return 'year';
      }
    }
    return null;
  }

  static bool _seasonRangeCoversYear(SourceIndexEntry entry, int titleYear) {
    final int? start = entry.seasonStart;
    final int? end = entry.seasonEnd;
    final int? year = entry.year;
    if (start == null || end == null || year == null || end <= start) {
      return false;
    }
    if (titleYear > year) return false;
    final int impliedFirst = year - (end - start);
    return titleYear >= impliedFirst - 2;
  }

  static bool _isMovieTitle(MediaTitle title) {
    final String type = title.type.trim().toLowerCase();
    return type.contains('movie') || type == 'film';
  }

  static String _recordKey(SourceIndexEntry entry) {
    return '${normalizedTitleKey(entry.name)}|${entry.year ?? ''}|'
        '${entry.seasonStart ?? ''}-${entry.seasonEnd ?? ''}|${entry.kind}';
  }

  /// One stored key that is a single edit away from a queried key, or
  /// `ambiguous` when several are. Audit-only: it never feeds a badge.
  String? _nearKey(Set<String> queryKeys) {
    final String storedPrefix = 'settings_prefs.$entryPrefix';
    final List<String> stored = settings.prefKeys(storedPrefix);
    if (stored.isEmpty) return null;
    String? found;
    for (final String storedKey in stored) {
      final String candidate = storedKey.substring(storedPrefix.length);
      if (candidate.length < 5) continue;
      for (final String key in queryKeys) {
        if (key.length < 5) continue;
        if (_editDistance(key, candidate, max: 1) < 0) continue;
        if (found != null && found != candidate) return 'ambiguous';
        found = candidate;
        break;
      }
    }
    return found;
  }

  /// Banded Levenshtein distance, or `-1` when it exceeds [max].
  static int _editDistance(String a, String b, {required int max}) {
    if ((a.length - b.length).abs() > max) return -1;
    List<int> previous = List<int>.generate(b.length + 1, (int i) => i);
    for (int i = 1; i <= a.length; i++) {
      final List<int> current = List<int>.filled(b.length + 1, 0);
      current[0] = i;
      int rowMin = i;
      for (int j = 1; j <= b.length; j++) {
        final int cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        int value = previous[j - 1] + cost;
        if (previous[j] + 1 < value) value = previous[j] + 1;
        if (current[j - 1] + 1 < value) value = current[j - 1] + 1;
        current[j] = value;
        if (value < rowMin) rowMin = value;
      }
      if (rowMin > max) return -1;
      previous = current;
    }
    return previous[b.length] <= max ? previous[b.length] : -1;
  }
}

typedef SourceHomePageLoader = Future<ExtensionHomePage?> Function({
  required String provider,
  required String data,
  required int page,
  bool silent,
});

/// One MovieBox catalogue feed that explicitly advertises Hindi audio, or a
/// generic catalogue section scanned for rows whose own name carries an audio
/// tag.
class MovieBoxHindiFeed {
  const MovieBoxHindiFeed({
    required this.label,
    required this.data,
    this.pages = 10,
    this.taggedOnly = false,
  });

  final String label;

  /// `<type>|<channelId>;classify=Hindi dub`, the MovieBox provider's own
  /// list syntax (the same one its homepage sections use).
  final String data;
  final int pages;

  /// A generic section (`country=Japan`, channel 1006) is not a Hindi list.
  /// Only rows with a real `[Hindi]`/`(Tamil Dub)` tag are evidence.
  final bool taggedOnly;
}

/// Bump when the feed set changes so an installed app harvests the new lists
/// immediately even when the previous successful run is less than [maxAge] old.
const int kMovieBoxHindiFeedVersion = 3;

const List<MovieBoxHindiFeed> kMovieBoxHindiFeeds = <MovieBoxHindiFeed>[
  // The provider's own "Anime (Series)" filter is channel 2, country Japan.
  // `genre=Animation` made the mobile API return an empty page for this
  // combination, so the feed leaves genre at "All" and the explicit
  // `classify=Hindi dub` list stays the evidence.
  MovieBoxHindiFeed(
    label: 'Anime series (Japan) — Hindi dub',
    data: '2|2;classify=Hindi dub;country=Japan',
    pages: 12,
  ),
  // Anime movies: channel 1, country Japan.
  MovieBoxHindiFeed(
    label: 'Anime movies (Japan) — Hindi dub',
    data: '1|1;classify=Hindi dub;country=Japan',
    pages: 8,
  ),
  // The mixed Anime channel, restricted to Japan.
  MovieBoxHindiFeed(
    label: 'Anime channel (Japan) — Hindi dub',
    data: '1|1006;classify=Hindi dub;country=Japan',
    pages: 16,
  ),
  // Animation series without the country restriction catches anime that
  // MovieBox files as Chinese/other origin.
  MovieBoxHindiFeed(
    label: 'Animation series — Hindi dub',
    data: '2|2;classify=Hindi dub;genre=Animation',
    pages: 6,
  ),
  // The mixed Anime channel without a country restriction.
  MovieBoxHindiFeed(
    label: 'Anime channel — Hindi dub',
    data: '1|1006;classify=Hindi dub',
    pages: 8,
  ),
  MovieBoxHindiFeed(
    label: 'Movies — Hindi dub',
    data: '1|1;classify=Hindi dub',
    pages: 4,
  ),
  MovieBoxHindiFeed(
    label: 'Series — Hindi dub',
    data: '1|2;classify=Hindi dub',
    pages: 4,
  ),
  // The provider's own genre-specific Hindi lists. Deep pages of the broad
  // lists repeat, while these narrower sections surface different dubs.
  MovieBoxHindiFeed(
    label: 'Movies — Hindi dub (Action)',
    data: '1|1;classify=Hindi dub;genre=Action',
    pages: 5,
  ),
  MovieBoxHindiFeed(
    label: 'Movies — Hindi dub (Crime)',
    data: '1|1;classify=Hindi dub;genre=Crime',
    pages: 5,
  ),
  MovieBoxHindiFeed(
    label: 'Movies — Hindi dub (Comedy)',
    data: '1|1;classify=Hindi dub;genre=Comedy',
    pages: 5,
  ),
  MovieBoxHindiFeed(
    label: 'Series — Hindi dub (Crime)',
    data: '1|2;classify=Hindi dub;genre=Crime',
    pages: 5,
  ),
  MovieBoxHindiFeed(
    label: 'Series — Hindi dub (Comedy)',
    data: '1|2;classify=Hindi dub;genre=Comedy',
    pages: 5,
  ),
  // Generic catalogue sections: these are not Hindi-only lists. The harvest
  // records a row only when its name carries a real audio tag, which is the
  // owner-approved tag-only evidence rule.
  MovieBoxHindiFeed(
    label: 'Anime series (Japan) — tag scan',
    data: '2|2;country=Japan;genre=Animation',
    pages: 16,
    taggedOnly: true,
  ),
  MovieBoxHindiFeed(
    label: 'Japan movies — tag scan',
    data: '1|1;country=Japan',
    pages: 10,
    taggedOnly: true,
  ),
  MovieBoxHindiFeed(
    label: 'Japan series — tag scan',
    data: '1|2;country=Japan',
    pages: 10,
    taggedOnly: true,
  ),
  MovieBoxHindiFeed(
    label: 'Anime channel — tag scan',
    data: '1|1006',
    pages: 16,
    taggedOnly: true,
  ),
  MovieBoxHindiFeed(
    label: 'India movies — tag scan',
    data: '1|1;country=India',
    pages: 8,
    taggedOnly: true,
  ),
  MovieBoxHindiFeed(
    label: 'India series — tag scan',
    data: '1|2;country=India',
    pages: 8,
    taggedOnly: true,
  ),
];

/// Harvests MovieBox's explicit Hindi-dub lists into [SourceLanguageIndex].
///
/// Runs silently at low priority: pages are fetched through the extension
/// host's `homePage` bridge with `silent: true`, which keeps the Cloudflare
/// solver from opening a WebView. Detail pages and links are never loaded.
class MovieBoxHindiIndex {
  MovieBoxHindiIndex({
    required this.library,
    SourceHomePageLoader? homePage,
    SourceExtensionLoader? extensionLoader,
    this.maxPagesPerFeed = 0,
    this.maxAge = const Duration(hours: 20),
    this.attemptCooldown = const Duration(minutes: 10),
    this.pageDelay = const Duration(milliseconds: 120),
  })  : _homePage = homePage ?? _hostHomePage,
        _extensionLoader = extensionLoader ?? SourceHost.load;

  static final Expando<MovieBoxHindiIndex> _bySettings =
      Expando<MovieBoxHindiIndex>('movieBoxHindiIndex');

  static MovieBoxHindiIndex forSettings(AppSettingsController settings) {
    return _bySettings[settings] ??=
        MovieBoxHindiIndex(library: SourceLibrary(settings));
  }

  final SourceLibrary library;
  final SourceHomePageLoader _homePage;
  final SourceExtensionLoader _extensionLoader;

  /// Zero keeps each feed's own `pages` value.
  final int maxPagesPerFeed;
  final Duration maxAge;
  final Duration attemptCooldown;
  final Duration pageDelay;

  Future<int>? _running;

  SourceLanguageIndex get index => SourceLanguageIndex(library.settings);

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

  /// Starts a harvest only when the last good run is older than [maxAge].
  /// Concurrent callers share one run, so many poster builds are harmless.
  Future<int> refreshIfStale({bool force = false}) {
    final Future<int>? running = _running;
    if (running != null) return running;
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int feedVersion = library.settings.getPref<int>(
      SourceLanguageIndex.feedVersionKey,
      0,
    );
    final bool feedsChanged = feedVersion != kMovieBoxHindiFeedVersion;
    final String sourceSet = _sourceSet();
    final String storedSourceSet = library.settings.getPref<String>(
      SourceLanguageIndex.sourceSetKey,
      '',
    );
    final bool sourcesChanged = sourceSet != storedSourceSet;
    final String attemptSet = '$kMovieBoxHindiFeedVersion|$sourceSet';
    final String lastAttemptSet = library.settings.getPref<String>(
      SourceLanguageIndex.attemptSetKey,
      '',
    );
    final bool attemptIsCurrent = lastAttemptSet == attemptSet;
    final int attemptAt =
        library.settings.getPref<int>(SourceLanguageIndex.attemptAtKey, 0);
    if (!force &&
        attemptIsCurrent &&
        now - attemptAt < attemptCooldown.inMilliseconds &&
        attemptAt > 0) {
      return Future<int>.value(0);
    }
    final int updatedAt =
        library.settings.getPref<int>(SourceLanguageIndex.updatedAtKey, 0);
    if (!force &&
        !feedsChanged &&
        !sourcesChanged &&
        now - updatedAt < maxAge.inMilliseconds &&
        updatedAt > 0) {
      return Future<int>.value(0);
    }
    final Future<int> run = _refresh();
    _running = run;
    return run.whenComplete(() {
      _running = null;
    });
  }

  /// Runs the harvest now. Returns the number of catalogue rows recorded.
  Future<int> refresh() {
    final Future<int>? running = _running;
    if (running != null) return running;
    final Future<int> run = _refresh();
    _running = run;
    return run.whenComplete(() {
      _running = null;
    });
  }

  Future<int> _refresh() async {
    final List<SourceEntry> sources = _movieBoxSources();
    if (sources.isEmpty) return 0;
    final String sourceSet = _sourceSet();

    library.settings.setPrefIntQuiet(
      SourceLanguageIndex.attemptAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    library.settings.setPrefStringQuiet(
      SourceLanguageIndex.attemptSetKey,
      '$kMovieBoxHindiFeedVersion|$sourceSet',
    );
    int recorded = 0;
    int taggedRecorded = 0;
    int rowsSeen = 0;
    bool anyPage = false;
    final Map<String, int> perFeed = <String, int>{};
    final Map<String, int> perFeedSeen = <String, int>{};

    for (final SourceEntry source in sources) {
      final String provider = library.extensionProvider(source);
      final String? path = library.extensionPath(source);
      if (path == null || path.isEmpty) continue;
      try {
        await _extensionLoader(path);
      } catch (_) {
        // A cached provider may already be loaded even when reloading fails.
      }
      for (final MovieBoxHindiFeed feed in kMovieBoxHindiFeeds) {
        final int pages = maxPagesPerFeed > 0 ? maxPagesPerFeed : feed.pages;
        final Set<String> seenRows = <String>{};
        int stalePages = 0;
        for (int page = 1; page <= pages; page++) {
          ExtensionHomePage? home;
          try {
            home = await _homePage(
              provider: provider,
              data: feed.data,
              page: page,
              silent: true,
            );
          } catch (_) {
            break;
          }
          if (home == null) break;
          final List<ExtensionSearchResult> rows = <ExtensionSearchResult>[
            for (final ExtensionHomeList list in home.lists) ...list.items,
          ];
          if (rows.isEmpty) break;
          anyPage = true;
          rowsSeen += rows.length;
          perFeedSeen[feed.label] =
              (perFeedSeen[feed.label] ?? 0) + rows.length;
          int newRows = 0;
          final List<SourceIndexEntry> entries = <SourceIndexEntry>[];
          for (final ExtensionSearchResult row in rows) {
            final String rowKey = row.url.isNotEmpty ? row.url : row.name;
            if (rowKey.isNotEmpty && seenRows.add(rowKey)) newRows++;
            final SourceIndexEntry? entry = _entryFor(row, feed);
            if (entry != null) entries.add(entry);
          }
          if (entries.isNotEmpty) {
            index.recordAll(entries);
            recorded += entries.length;
            if (feed.taggedOnly) taggedRecorded += entries.length;
            perFeed[feed.label] = (perFeed[feed.label] ?? 0) + entries.length;
          }
          // Deep pages of MovieBox lists repeat the same rows. Four unchanged
          // pages mean this feed has plateaued; stop instead of fetching more.
          if (newRows == 0) {
            stalePages++;
            if (stalePages >= 4) break;
          } else {
            stalePages = 0;
          }
          if (pageDelay > Duration.zero) {
            await Future<void>.delayed(pageDelay);
          }
        }
      }
    }

    if (anyPage) {
      library.settings.setPrefIntQuiet(
        SourceLanguageIndex.updatedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      library.settings.setPrefIntQuiet(
        SourceLanguageIndex.feedVersionKey,
        kMovieBoxHindiFeedVersion,
      );
      library.settings.setPrefStringQuiet(
        SourceLanguageIndex.sourceSetKey,
        sourceSet,
      );
    }

    if (recorded > 0) {
      debugPrint(
        'MOVEXA_HINDI_INDEX recorded=$recorded tagged=$taggedRecorded '
        'rows=$rowsSeen sources=${sources.length} feeds=$perFeed '
        'seen=$perFeedSeen',
      );
    }
    return recorded;
  }

  List<SourceEntry> _movieBoxSources() {
    final List<SourceEntry> result = <SourceEntry>[];
    for (final SourceEntry source in library.resolveSources) {
      if (source.kind != SourceKind.streaming || source.preview) continue;
      if (!library.sourceInstalled(source) || !library.sourceEnabled(source)) {
        continue;
      }
      final String provider = library.extensionProvider(source);
      final String? path = library.extensionPath(source);
      if (path == null || path.isEmpty) continue;
      final String haystack =
          '${source.name} ${source.internalName ?? ''} $provider'.toLowerCase();
      if (!haystack.contains('moviebox')) continue;
      result.add(source);
    }
    return result;
  }

  int? _sourceSetRevision;
  String? _sourceSetValue;

  /// A stable fingerprint of the installed MovieBox builds. A reinstall,
  /// update or re-enable changes it and forces one real harvest even when the
  /// 20-hour freshness window or the feed version would otherwise skip it.
  ///
  /// Poster badges call [refreshIfStale] while scrolling; cache this scan
  /// against [SourceLibrary.revision] so a grid of badges does not walk every
  /// source and pref on each mount.
  String _sourceSet() {
    final int revision = SourceLibrary.revision.value;
    final String? cached = _sourceSetValue;
    if (cached != null && _sourceSetRevision == revision) return cached;
    final List<String> parts = <String>[
      for (final SourceEntry source in _movieBoxSources())
        '${source.id}@${library.sourceVersion(source)}',
    ]..sort();
    final String value = parts.join(',');
    _sourceSetRevision = revision;
    _sourceSetValue = value;
    return value;
  }

  SourceIndexEntry? _entryFor(
    ExtensionSearchResult row,
    MovieBoxHindiFeed feed,
  ) {
    final String name = row.name.trim();
    if (name.isEmpty) return null;
    final ({int start, int end})? seasons = sourceResultSeasonRange(name);
    final String type = (row.type ?? '').trim().toLowerCase();
    final String kind = type == 'movie'
        ? 'movie'
        : type.isEmpty
            ? 'unknown'
            : 'series';
    if (feed.taggedOnly) {
      final Set<String> tagged = taggedAudioLanguages(name);
      if (tagged.isEmpty) return null;
      return SourceIndexEntry(
        name: name,
        languages: tagged,
        source: 'MovieBox • ${feed.label}',
        evidence: 'moviebox.tag',
        observedAt: DateTime.now(),
        year: _releaseYear(name),
        seasonStart: seasons?.start,
        seasonEnd: seasons?.end,
        kind: kind,
      );
    }
    return SourceIndexEntry(
      name: name,
      languages: <String>{
        // The list itself is the evidence: MovieBox only returns a title in
        // its `classify=Hindi dub` feed when that dub exists. Any explicit
        // language tag the extension left in the name is additional evidence.
        'hindi',
        ...taggedAudioLanguages(name),
      },
      source: 'MovieBox • ${feed.label}',
      evidence: 'moviebox.classify.hindi',
      observedAt: DateTime.now(),
      year: _releaseYear(name),
      seasonStart: seasons?.start,
      seasonEnd: seasons?.end,
      kind: kind,
    );
  }

  /// A release year only when the catalogue spells it as a decoration
  /// (`(2019)` or a trailing `2019`). A title like `1917` is not a year claim.
  static int? _releaseYear(String name) {
    final Match? match =
        RegExp(r'[\(\[]\s*((?:19|20)\d{2})\s*[\)\]]').firstMatch(name) ??
            RegExp(r'(?:^|\s)((?:19|20)\d{2})\s*$').firstMatch(name);
    return match == null ? null : int.tryParse(match.group(1) ?? '');
  }
}
