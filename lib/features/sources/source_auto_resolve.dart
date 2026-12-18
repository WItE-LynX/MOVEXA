import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'extension_host.dart';
import 'source_capabilities.dart';
import 'source_host.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_season.dart';

typedef SourceSearch = Future<List<ExtensionSearchResult>> Function({
  required String provider,
  required String query,
});

typedef SourceMediaLoader = Future<ExtensionMedia?> Function({
  required String provider,
  required String url,
  String? name,
});

typedef SourceExtensionLoader = Future<List<ExtensionProvider>> Function(
  String path,
);

/// One title to look up on the installed sources.
class SourceResolveRequest {
  const SourceResolveRequest({
    required this.title,
    required this.kind,
    this.alternativeTitles = const <String>[],
    this.searchAliases = const <String>[],
    this.year,
  });

  final String title;
  final SourceKind kind;

  /// English, romaji and native spellings of the same work, tried after
  /// [title] and accepted as exact proof keys.
  final List<String> alternativeTitles;

  /// Low-confidence spellings (for example AniList synonyms) worth a search
  /// query but never proof that a result is this exact work.
  final List<String> searchAliases;
  final int? year;

  /// Distinct search queries, primary first. Metadata providers often know a
  /// title by a different name than a source uses. Five spellings are enough
  /// for one source sweep; more would multiply every search.
  ///
  /// A sequel spelling also contributes its base title, because providers
  /// usually catalogue `Mob Psycho 100 III` as `Mob Psycho 100 S1-S3`.
  List<String> get queries {
    final List<String> values = <String>[];
    final Set<String> seen = <String>{};
    void add(String candidate) {
      final String trimmed = candidate.trim();
      final String key = normalizedTitleKey(trimmed);
      if (trimmed.isEmpty || key.isEmpty || !seen.add(key)) return;
      values.add(trimmed);
    }

    for (final String candidate in <String>[
      title,
      ...alternativeTitles,
      ...searchAliases,
    ]) {
      add(candidate);
      final String base = baseTitleWithoutSeason(candidate);
      if (base != candidate.trim()) add(base);
      if (values.length >= 5) break;
    }
    return values;
  }

  /// Every key an exact source result may carry. Deliberately excludes
  /// [searchAliases]: a synonym can name a different work, so it cannot prove
  /// this title's audio.
  Set<String> get titleKeys {
    return <String>{
      for (final String candidate in <String>[title, ...alternativeTitles])
        if (normalizedTitleKey(candidate).isNotEmpty)
          normalizedTitleKey(candidate),
    };
  }

  /// The franchise season this title represents, when its spelling carries
  /// one. `Mob Psycho 100 III` is season 3 and may be satisfied by a provider
  /// pack titled `Mob Psycho 100 S1-S3`.
  int? get seasonNumber => seasonNumberFromTitles(<String?>[
        title,
        ...alternativeTitles,
      ]);

  /// Remembered matches are scoped by kind, title and year so a remake does
  /// not inherit the original's source.
  String get cacheKey {
    final String key = normalizedTitleKey(title);
    return 'sources.match.${kind.name}.'
        '${key.isEmpty ? 'unknown' : key}.${year ?? 'any'}';
  }
}

/// A source show that matched a metadata title.
class SourceAutoMatch {
  const SourceAutoMatch({
    required this.source,
    required this.provider,
    required this.result,
    required this.query,
    this.media,
    this.fromCache = false,
  });

  final SourceEntry source;
  final String provider;
  final ExtensionSearchResult result;
  final String query;

  /// Loaded episode list. Null only for a cache hit that has not been verified
  /// yet.
  final ExtensionMedia? media;
  final bool fromCache;

  SourceAutoMatch withMedia(ExtensionMedia value) {
    return SourceAutoMatch(
      source: source,
      provider: provider,
      result: result,
      query: query,
      media: value,
      fromCache: fromCache,
    );
  }
}

class SourceResolveProgress {
  const SourceResolveProgress({
    required this.sourceName,
    required this.current,
    required this.total,
  });

  final String sourceName;
  final int current;
  final int total;
}

/// One search attempt, keeping the difference between "the source answered
/// with no results" and "the source could not be asked". Only the first is a
/// language miss; an error, timeout or Cloudflare challenge must not start the
/// detector's miss cooldown.
class SourceSearchOutcome {
  const SourceSearchOutcome({
    this.results = const <ExtensionSearchResult>[],
    this.error,
    this.timedOut = false,
  });

  final List<ExtensionSearchResult> results;
  final Object? error;
  final bool timedOut;

  bool get failed => error != null || timedOut;
}

/// Finds the first installed extension that has [SourceResolveRequest.title].
///
/// The sweep follows the user's Source Priority order and stops at the first
/// provider whose search returns an exact title match with a usable episode
/// list. Failed and offline sources are skipped; the network is never asked
/// twice on this screen for a title that already matched.
class SourceAutoResolver {
  SourceAutoResolver({
    required this.library,
    SourceSearch? search,
    SourceMediaLoader? mediaLoader,
    SourceExtensionLoader? extensionLoader,
    bool silentLoads = false,
  })  : _search = search ?? _hostSearch,
        _mediaLoader =
            mediaLoader ?? (silentLoads ? _hostSilentMedia : _hostMedia),
        _extensionLoader = extensionLoader ??
            (SourceHost.supported ? SourceHost.load : _emptyLoader) {
    _canLoadExtensions = extensionLoader != null || SourceHost.supported;
  }

  final SourceLibrary library;
  final SourceSearch _search;
  final SourceMediaLoader _mediaLoader;
  final SourceExtensionLoader _extensionLoader;
  late final bool _canLoadExtensions;
  final Set<String> _ready = <String>{};

  static Future<List<ExtensionProvider>> _emptyLoader(String path) async {
    return const <ExtensionProvider>[];
  }

  static Future<List<ExtensionSearchResult>> _hostSearch({
    required String provider,
    required String query,
  }) {
    return SourceHost.search(provider: provider, query: query);
  }

  static Future<ExtensionMedia?> _hostMedia({
    required String provider,
    required String url,
    String? name,
  }) {
    return SourceHost.loadMedia(provider: provider, url: url, name: name);
  }

  static Future<ExtensionMedia?> _hostSilentMedia({
    required String provider,
    required String url,
    String? name,
  }) {
    return SourceHost.loadMedia(
      provider: provider,
      url: url,
      name: name,
      silent: true,
    );
  }

  /// Installed extensions that can actually be executed, in priority order.
  List<SourceEntry> candidates(SourceKind kind) {
    final List<SourceEntry> result = <SourceEntry>[];
    for (final SourceEntry source in _runnable(kind)) {
      result.add(source);
      if (result.length >= library.priorityLimit) break;
    }
    return result;
  }

  /// Every enabled, runnable extension for [kind], without the Auto Resolve
  /// priority cap. The manual "Wrong title?" sheet searches each installed
  /// ecosystem, so a source below the sweep cap must still be listed.
  List<SourceEntry> wrongTitleCandidates(SourceKind kind) =>
      _runnable(kind).toList(growable: false);

  Iterable<SourceEntry> _runnable(SourceKind kind) sync* {
    for (final SourceEntry source in library.resolveSources) {
      if (source.kind != kind || source.preview) continue;
      if (!library.sourceEnabled(source)) continue;
      if (!isRunnable(source)) continue;
      yield source;
    }
  }

  bool isRunnable(SourceEntry source) {
    if (source.preview) return false;
    final String? path = library.extensionPath(source);
    return path != null && path.isNotEmpty;
  }

  /// Makes sure the `.cs3` behind [source] is loaded in the native host.
  ///
  /// The host only keeps loaded plugins in memory, so an installed source is
  /// not searchable after a process restart until its file is loaded again.
  /// Returns the provider name to call, or an empty string when the file
  /// cannot be loaded.
  Future<String> ensureReady(SourceEntry source) async {
    final String path = library.extensionPath(source) ?? '';
    if (path.isEmpty) return '';
    String provider = library.extensionProvider(source);
    if (!_canLoadExtensions) return provider;
    final String key = '${source.id}\u0000$path';
    if (!_ready.contains(key)) {
      try {
        final List<ExtensionProvider> providers = await _extensionLoader(path);
        if (providers.isNotEmpty) provider = providers.first.name;
        _ready.add(key);
      } catch (_) {
        return '';
      }
    }
    if (provider.isNotEmpty && provider != library.extensionProvider(source)) {
      library.recordExtensionInstall(source, provider: provider, path: path);
    }
    return provider;
  }

  // -------------------------------------------------------------------------
  // Per-title source pin / match correction ("Wrong title?")
  // -------------------------------------------------------------------------

  String _pinSourceKey(SourceResolveRequest request) =>
      '${request.cacheKey}.pinSource';

  String _pinMatchKey(SourceResolveRequest request) =>
      '${request.cacheKey}.pinMatch';

  /// The source the user pinned for this title, or null when Auto Resolve is
  /// free to sweep every installed source. A stale pin (uninstalled, disabled
  /// or missing its extension file) reads as null; [resolve] drops it so the
  /// normal sweep can run again. This getter never writes prefs because the
  /// detail page reads it while building.
  String? pinnedSourceId(SourceResolveRequest request) {
    final String id =
        library.settings.getPref<String>(_pinSourceKey(request), '');
    if (id.isEmpty) return null;
    final SourceEntry? source = library.sourceById(id);
    final bool usable = source != null &&
        source.kind == request.kind &&
        library.sourceEnabled(source) &&
        isRunnable(source);
    return usable ? id : null;
  }

  /// Pins [request] to one source, or back to Auto Resolve with null.
  void pinSource(SourceResolveRequest request, String? sourceId) {
    library.settings
        .setPrefStringQuiet(_pinSourceKey(request), sourceId ?? '');
  }

  /// A manually corrected match ("Wrong title?"), when one is saved for this
  /// title. Returns null for a pin that no longer points at an installed,
  /// runnable source. Never writes prefs; the detail page reads this while
  /// building.
  SourceAutoMatch? pinnedMatch(SourceResolveRequest request) {
    final SourceAutoMatch? match = _decodeMatch(
      library.settings.getPref<String>(_pinMatchKey(request), ''),
      request,
    );
    if (match == null) return null;
    final bool usable = match.source.kind == request.kind &&
        library.sourceEnabled(match.source) &&
        isRunnable(match.source);
    return usable ? match : null;
  }

  void pinMatch(SourceResolveRequest request, SourceAutoMatch match) {
    library.settings.setPrefStringQuiet(
      _pinMatchKey(request),
      jsonEncode(_payload(match)),
    );
  }

  void clearPinnedMatch(SourceResolveRequest request) {
    library.settings.setPrefStringQuiet(_pinMatchKey(request), '');
  }

  SourceAutoMatch? _decodeMatch(String raw, SourceResolveRequest request) {
    if (raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final String? sourceId = decoded['sourceId'] as String?;
      final String? provider = decoded['provider'] as String?;
      final String? url = decoded['url'] as String?;
      final String? name = decoded['name'] as String?;
      if (sourceId == null ||
          provider == null ||
          provider.isEmpty ||
          url == null ||
          url.isEmpty ||
          name == null ||
          name.isEmpty) {
        return null;
      }
      final SourceEntry? source = library.sourceById(sourceId);
      if (source == null || source.kind != request.kind) return null;
      return SourceAutoMatch(
        source: source,
        provider: provider,
        result: ExtensionSearchResult(
          name: name,
          url: url,
          apiName: provider,
          type: decoded['type'] as String?,
          posterUrl: decoded['posterUrl'] as String?,
          quality: decoded['quality'] as String?,
        ),
        query: decoded['query'] as String? ?? request.title,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, Object?> _payload(SourceAutoMatch match) {
    return <String, Object?>{
      'sourceId': match.source.id,
      'provider': match.provider,
      'url': match.result.url,
      'name': match.result.name,
      'query': match.query,
      if (match.result.type != null) 'type': match.result.type,
      if (match.result.posterUrl != null) 'posterUrl': match.result.posterUrl,
      if (match.result.quality != null) 'quality': match.result.quality,
    };
  }

  /// Searches exactly [source] and preserves whether the call failed, so the
  /// detector never records a miss for an offline or challenged source.
  Future<SourceSearchOutcome> searchSourceOutcome(
    SourceEntry source,
    String query,
  ) async {
    if (!isRunnable(source)) {
      return const SourceSearchOutcome(error: 'Source is not runnable');
    }
    final String provider = await ensureReady(source);
    if (provider.isEmpty) {
      return const SourceSearchOutcome(error: 'Extension is not loaded');
    }
    try {
      return SourceSearchOutcome(
        results: await _search(provider: provider, query: query),
      );
    } catch (error) {
      return SourceSearchOutcome(error: error);
    }
  }

  /// Searches exactly [source] (used by the Wrong title sheet). Returns an
  /// empty list when the extension cannot be loaded or the query fails.
  Future<List<ExtensionSearchResult>> searchSource(
    SourceEntry source,
    String query,
  ) async {
    return (await searchSourceOutcome(source, query)).results;
  }

  /// Loads [result] from [source] and turns it into a match the detail page can
  /// play. This is the manual "Which one is it?" path; the exact title-match
  /// filter used by Auto Resolve deliberately does not run here.
  Future<SourceAutoMatch?> chooseResult(
    SourceEntry source,
    ExtensionSearchResult result, {
    String? query,
    String? titleId,
  }) async {
    if (!isRunnable(source)) return null;
    final String provider = await ensureReady(source);
    if (provider.isEmpty) return null;
    final ExtensionMedia? media =
        await _loadMedia(provider, result.url, name: result.name);
    if (media == null || !_hasEpisodes(media)) return null;
    library.capabilities.recordMedia(source, media, titleId: titleId);
    return SourceAutoMatch(
      source: source,
      provider: provider,
      result: result,
      query: query ?? result.name,
      media: media,
    );
  }

  /// A saved match, when it still points at an installed source. No network.
  SourceAutoMatch? cached(SourceResolveRequest request) {
    final String raw = library.settings.getPref<String>(request.cacheKey, '');
    if (raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final String? sourceId = decoded['sourceId'] as String?;
      final String? provider = decoded['provider'] as String?;
      final String? url = decoded['url'] as String?;
      final String? name = decoded['name'] as String?;
      if (sourceId == null ||
          provider == null ||
          provider.isEmpty ||
          url == null ||
          url.isEmpty ||
          name == null ||
          name.isEmpty) {
        return null;
      }
      final SourceEntry? source = library.sourceById(sourceId);
      if (source == null ||
          source.kind != request.kind ||
          !library.sourceEnabled(source) ||
          !isRunnable(source)) {
        return null;
      }
      return SourceAutoMatch(
        source: source,
        provider: provider,
        result: ExtensionSearchResult(
          name: name,
          url: url,
          apiName: provider,
          type: decoded['type'] as String?,
          posterUrl: decoded['posterUrl'] as String?,
          quality: decoded['quality'] as String?,
        ),
        query: decoded['query'] as String? ?? request.title,
        fromCache: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Searches the pinned source, or the priority sweep when none is pinned.
  ///
  /// A manually corrected match is verified first. The cached auto match is
  /// then verified by loading its episode list before it is trusted, so a
  /// source that changed its catalogue re-sweeps instead of showing a dead
  /// match.
  Future<SourceAutoMatch?> resolve(
    SourceResolveRequest request, {
    void Function(SourceResolveProgress progress)? onProgress,
    bool Function()? abandoned,
    String? onlySourceId,
  }) async {
    final List<SourceEntry> all = candidates(request.kind);
    final String? pinnedId = onlySourceId ?? pinnedSourceId(request);
    List<SourceEntry> sweep = pinnedId == null
        ? all
        : all
            .where((SourceEntry source) => source.id == pinnedId)
            .toList(growable: false);
    if (sweep.isEmpty && pinnedId != null && onlySourceId == null) {
      // The title was pinned to a source that has since been removed or
      // disabled. Drop the stale pin and fall back to the normal sweep.
      pinSource(request, null);
      sweep = all;
    }
    if (sweep.isEmpty) return null;

    // 1. The user's explicit correction wins over every learned match.
    final SourceAutoMatch? pinned = pinnedMatch(request);
    if (pinned != null &&
        (pinnedId == null || pinned.source.id == pinnedId) &&
        !(abandoned?.call() ?? false)) {
      onProgress?.call(
        SourceResolveProgress(
          sourceName: pinned.source.name,
          current: 1,
          total: sweep.length,
        ),
      );
      final String provider = await ensureReady(pinned.source);
      if (abandoned?.call() ?? false) return null;
      if (provider.isNotEmpty) {
        final ExtensionMedia? media = await _loadMedia(
          provider,
          pinned.result.url,
          name: pinned.result.name,
        );
        if (abandoned?.call() ?? false) return null;
        if (media != null && _hasEpisodes(media)) {
          library.capabilities.recordMedia(
            pinned.source,
            media,
            titleId: request.title,
          );
          return pinned.withMedia(media);
        }
      }
      clearPinnedMatch(request);
    }

    final SourceAutoMatch? saved = cached(request);
    for (int index = 0; index < sweep.length; index++) {
      if (abandoned?.call() ?? false) return null;
      final SourceEntry source = sweep[index];
      onProgress?.call(
        SourceResolveProgress(
          sourceName: source.name,
          current: index + 1,
          total: sweep.length,
        ),
      );
      if (saved != null && saved.source.id == source.id) {
        final String provider = await ensureReady(source);
        if (abandoned?.call() ?? false) return null;
        if (provider.isEmpty) {
          forget(request);
          continue;
        }
        final ExtensionMedia? media = await _loadMedia(
          provider,
          saved.result.url,
          name: saved.result.name,
        );
        if (media != null) {
          library.capabilities.recordMedia(
            source,
            media,
            titleId: request.title,
          );
        }
        if (abandoned?.call() ?? false) return null;
        if (media != null && _hasEpisodes(media)) {
          return saved.withMedia(media);
        }
        forget(request);
        continue;
      }
      final SourceAutoMatch? match =
          await _matchSource(source, request, abandoned);
      if (abandoned?.call() ?? false) return null;
      if (match == null) continue;
      _remember(request, match);
      return match;
    }
    return null;
  }

  Future<SourceAutoMatch?> _matchSource(
    SourceEntry source,
    SourceResolveRequest request,
    bool Function()? abandoned,
  ) async {
    final String provider = await ensureReady(source);
    if (abandoned?.call() ?? false) return null;
    if (provider.isEmpty) return null;
    for (final String query in request.queries) {
      if (abandoned?.call() ?? false) return null;
      final List<ExtensionSearchResult> results;
      try {
        results = await _search(provider: provider, query: query);
      } catch (_) {
        // A challenge or a broken provider is not a title miss, but asking it
        // two more times only makes the sweep slower.
        return null;
      }
      if (abandoned?.call() ?? false) return null;
      final ExtensionSearchResult? hit = bestSearchMatch(results, request);
      if (hit == null) continue;
      final ExtensionMedia? media =
          await _loadMedia(provider, hit.url, name: hit.name);
      if (media != null) {
        library.capabilities.recordMedia(
          source,
          media,
          titleId: request.title,
        );
      }
      if (abandoned?.call() ?? false) return null;
      if (media == null || !_hasEpisodes(media)) continue;
      return SourceAutoMatch(
        source: source,
        provider: provider,
        result: hit,
        query: query,
        media: media,
      );
    }
    return null;
  }

  Future<ExtensionMedia?> _loadMedia(
    String provider,
    String url, {
    String? name,
  }) async {
    try {
      return await _mediaLoader(provider: provider, url: url, name: name);
    } catch (_) {
      return null;
    }
  }

  bool _hasEpisodes(ExtensionMedia media) => media.episodes.isNotEmpty;

  void _remember(SourceResolveRequest request, SourceAutoMatch match) {
    library.settings.setPrefStringQuiet(
      request.cacheKey,
      jsonEncode(_payload(match)),
    );
  }

  void forget(SourceResolveRequest request) {
    library.settings.setPrefStringQuiet(request.cacheKey, '');
  }
}

/// Accepts only an exact normalized title match (after decorations such as
/// "Season 2", "(2024)" or "Hindi dubbed" are removed). A source's first
/// result is never trusted blindly.
///
/// Year and season guards keep a sequel/remake or an `S1-S5` catalogue entry
/// from proving the wrong title: when both sides carry a year they must agree,
/// and a movie can never be matched by a result that advertises seasons.
///
/// A roman-numeral sequel is the one exception: `Mob Psycho 100 III` may be
/// proved by `Mob Psycho 100 [Hindi] S1-S3` because the result's base title is
/// exact and its advertised season range covers season 3. That is how one
/// provider entry serves every season page.
ExtensionSearchResult? bestSearchMatch(
  List<ExtensionSearchResult> results,
  SourceResolveRequest request, {
  bool isMovie = false,
}) {
  final Set<String> wanted = request.titleKeys;
  if (wanted.isEmpty) return null;
  for (final ExtensionSearchResult result in results) {
    if (sourceResultMatchesTruth(
      name: result.name,
      titleKeys: wanted,
      year: request.year,
      season: request.seasonNumber,
      isMovie: isMovie,
    )) {
      return result;
    }
  }
  return null;
}

/// The first four-digit year in a source result name, if it advertises one.
int? sourceResultYear(String name) {
  final Match? match = RegExp(r'\b((?:19|20)\d{2})\b').firstMatch(name);
  return match == null ? null : int.tryParse(match.group(1) ?? '');
}

/// The season range a source result advertises, e.g. `S1-S5` or `Season 1-5`.
/// A single `S2` is returned as `2-2`.
({int start, int end})? sourceResultSeasonRange(String name) {
  final Match? range = RegExp(
    r'\b(?:s|season\s*)(\d{1,2})\s*[-–—~]\s*(?:s|season\s*)?(\d{1,2})\b',
    caseSensitive: false,
  ).firstMatch(name);
  if (range != null) {
    final int? start = int.tryParse(range.group(1) ?? '');
    final int? end = int.tryParse(range.group(2) ?? '');
    if (start != null && end != null) return (start: start, end: end);
  }
  final Match? single = RegExp(
    r'\b(?:s|season\s*)(\d{1,2})\b',
    caseSensitive: false,
  ).firstMatch(name);
  final int? season = int.tryParse(single?.group(1) ?? '');
  return season == null ? null : (start: season, end: season);
}

/// Exact title key plus the truth guards above. This is the only path allowed
/// to turn a `[Hindi]` tag into badge evidence.
bool sourceResultMatchesTruth({
  required String name,
  required Set<String> titleKeys,
  int? year,
  int? season,
  bool isMovie = false,
}) {
  if (titleKeys.isEmpty) return false;
  final String resultKey = normalizedTitleKey(name);
  final bool exact = titleKeys.contains(resultKey);
  bool franchise = false;
  if (!exact && season != null && season > 0) {
    final ({int start, int end})? range = sourceResultSeasonRange(name);
    if (range != null && season >= range.start && season <= range.end) {
      final String? suffix = romanSeasonSuffixes[season];
      franchise = suffix != null &&
          titleKeys.any(
            (String key) =>
                key.length > suffix.length &&
                key.endsWith(suffix) &&
                key.substring(0, key.length - suffix.length) == resultKey,
          );
    }
  }
  if (!exact && !franchise) return false;
  final int? resultYear = sourceResultYear(name);
  // A combined pack starts at season 1, so its year can predate the later
  // season page. The exact base title plus the covering range is proof
  // enough; the year guard only applies to plain exact matches.
  if (!franchise &&
      year != null &&
      year > 0 &&
      resultYear != null &&
      resultYear != year) {
    return false;
  }
  if (isMovie && sourceResultSeasonRange(name) != null) return false;
  return true;
}

final RegExp _titleDecorations = RegExp(
  r'\b(?:'
  r'(?:19|20)\d{2}'
  r'|s\d{1,2}(?:e\d{1,3})?'
  r'|season\s*\d+(?:\s*[-–—~]\s*\d+)?'
  r'|\d{1,2}(?:st|nd|rd|th)\s+season'
  r'|(?:first|second|third|fourth|fifth|final)\s+season'
  r'|part\s*\d+(?:\s*[-–—~]\s*\d+)?'
  r'|episode\s*\d+'
  r'|the\s*movie'
  r'|watch|online|full\s*movie|free'
  r'|dual\s*audio|multi\s*audio|dubbed|subbed'
  r'|\d{3,4}p|4k|uhd|hd|cam|hdrip|webrip|bluray'
  r')\b',
  caseSensitive: false,
);

/// Removes bracketed audio tags such as `[Hindi]`, `(Tamil Dub)` or
/// `[English + Hindi]` before titles are compared. MovieBox names a dubbed
/// show `Clayface [Hindi]`; that is the same title as `Clayface`, and only the
/// tag carries the language evidence.
final RegExp _bracketedAudioTag = RegExp(r'[\[\(\{]([^\]\)\}]*)[\]\)\}]');

const Map<String, String> _foldedLetters = <String, String>{
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'š': 's',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ž': 'z',
};

/// Lowercase, fold accents, spell out `&`, strip catalogue decorations and
/// remove punctuation, so "Pokémon: Indigo League (1997)" and "Pokemon Indigo
/// League" compare equal.
String normalizedTitleKey(String value) {
  String out = value.toLowerCase().replaceAll(RegExp('[&＆﹠]'), 'and');
  // `SPY×FAMILY` and `Spy x Family` are the same work. The multiplication
  // sign is punctuation to the final filter, so spell it as the letter first.
  out = out.replaceAll(RegExp('[×✕╳]'), 'x');
  _foldedLetters.forEach((String accented, String plain) {
    if (out.contains(accented)) out = out.replaceAll(accented, plain);
  });
  out = out.replaceAllMapped(
    _bracketedAudioTag,
    (Match match) =>
        taggedAudioLanguages(match.group(0)).isEmpty ? match.group(0)! : ' ',
  );
  final String stripped = out.replaceAll(_titleDecorations, ' ');
  final String key =
      stripped.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
  if (key.isNotEmpty) return key;
  return out.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
}

enum SourceAutoResolveStatus { idle, searching, matched, failed }

class SourceAutoResolveState {
  const SourceAutoResolveState({
    this.status = SourceAutoResolveStatus.idle,
    this.progress,
    this.match,
    this.candidates = 0,
  });

  final SourceAutoResolveStatus status;
  final SourceResolveProgress? progress;
  final SourceAutoMatch? match;
  final int candidates;

  bool get isSearching => status == SourceAutoResolveStatus.searching;
  bool get hasMatch => match != null;

  String get failureMessage {
    if (candidates == 0) {
      return 'No installed source can be searched. Add a CloudStream or '
          'Mihon extension in Sources.';
    }
    return 'No installed source matched this title.';
  }
}

/// Drives one title's Auto Resolve sweep for the detail screen.
class SourceAutoResolveController extends ChangeNotifier {
  SourceAutoResolveController({
    required this.resolver,
    required this.request,
  });

  final SourceAutoResolver resolver;
  final SourceResolveRequest request;

  SourceAutoResolveState _state = const SourceAutoResolveState();
  int _generation = 0;
  bool _disposed = false;

  SourceAutoResolveState get state => _state;

  /// Null means Auto Resolve; otherwise the source this title is pinned to.
  String? get pinnedSourceId => resolver.pinnedSourceId(request);

  bool get isAuto => pinnedSourceId == null;

  /// Pins the title to [sourceId], or clears the pin with null. A source
  /// change also drops a corrected match from another source, because that
  /// result would be meaningless there.
  Future<void> selectSource(String? sourceId) async {
    resolver.pinSource(request, sourceId);
    if (sourceId == null) {
      resolver.clearPinnedMatch(request);
    } else {
      final SourceAutoMatch? pinned = resolver.pinnedMatch(request);
      if (pinned != null && pinned.source.id != sourceId) {
        resolver.clearPinnedMatch(request);
      }
    }
    await run();
  }

  /// Applies the result picked in the Wrong title sheet. The match and its
  /// source stay pinned together, so the source pill names the source the
  /// corrected title actually came from.
  void applyMatch(SourceAutoMatch match) {
    resolver.pinSource(request, match.source.id);
    resolver.pinMatch(request, match);
    _emit(
      SourceAutoResolveState(
        status: SourceAutoResolveStatus.matched,
        match: match,
        candidates: resolver.candidates(request.kind).length,
      ),
    );
  }

  Future<void> run({String? onlySourceId}) async {
    final int generation = ++_generation;
    final int total = resolver.candidates(request.kind).length;
    _emit(
      SourceAutoResolveState(
        status: SourceAutoResolveStatus.searching,
        candidates: total,
      ),
    );
    final SourceAutoMatch? match = await resolver.resolve(
      request,
      onProgress: (SourceResolveProgress progress) {
        if (generation != _generation) return;
        _emit(
          SourceAutoResolveState(
            status: SourceAutoResolveStatus.searching,
            progress: progress,
            candidates: progress.total,
          ),
        );
      },
      abandoned: () => generation != _generation,
      onlySourceId: onlySourceId,
    );
    if (generation != _generation) return;
    _emit(
      SourceAutoResolveState(
        status: match == null
            ? SourceAutoResolveStatus.failed
            : SourceAutoResolveStatus.matched,
        match: match,
        candidates: total,
      ),
    );
  }

  void cancel() {
    _generation++;
    _emit(
      SourceAutoResolveState(
        status: _state.match == null
            ? SourceAutoResolveStatus.idle
            : SourceAutoResolveStatus.matched,
        match: _state.match,
        candidates: _state.candidates,
      ),
    );
  }

  @override
  void dispose() {
    _generation++;
    _disposed = true;
    super.dispose();
  }

  void _emit(SourceAutoResolveState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
