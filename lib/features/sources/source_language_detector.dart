import 'dart:async';
import 'dart:convert';

import '../../core/content/content_type.dart';
import '../../core/content/title_language.dart';
import '../../core/settings/app_settings.dart';
import '../home/models/home_models.dart';
import 'extension_host.dart';
import 'source_auto_resolve.dart';
import 'source_capabilities.dart';
import 'source_host.dart';
import 'source_language_index.dart';
import 'source_library.dart';
import 'source_models.dart';

typedef SourceLinksLoader = Future<ExtensionLinks> Function({
  required String provider,
  required String data,
});

/// Detects the audio languages metadata posters really have by asking the
/// installed streaming extensions for the title.
///
/// A badge is only worth drawing when both the metadata title and an installed
/// source agree that the language exists. This detector loads the matched
/// media, reads episode `dub` labels and probes the first playable links, then
/// records the result in [SourceCapabilityStore] under the metadata id. The
/// poster badge listens to [SourceCapabilityStore.revision], so HINDI appears
/// on a live TMDB/AniList poster only after a source actually reported Hindi
/// audio. Nothing is guessed from the title's original language.
class SourceLanguageDetector {
  SourceLanguageDetector({
    required this.library,
    SourceSearch? search,
    SourceMediaLoader? mediaLoader,
    SourceExtensionLoader? extensionLoader,
    SourceLinksLoader? linksLoader,
    this.maxSourcesPerTitle = 24,
    this.maxLinkProbesPerTitle = 6,
    this.maxTitlesPerSession = 600,
    this.maxConcurrent = 5,
    this.cooldown = const Duration(hours: 12),
    this.missCooldown = const Duration(minutes: 30),
    this.sourceTimeout = const Duration(seconds: 45),
    this.maxSourcesPerHarvest = 4,
    this.maxLinkProbesPerHarvest = 2,
    this.maxTitlesPerHarvestSession = 200,
    this.harvestCooldown = const Duration(hours: 24),
  }) : _links = linksLoader ?? _hostLinks {
    _resolver = SourceAutoResolver(
      library: library,
      search: search,
      mediaLoader: mediaLoader,
      extensionLoader: extensionLoader,
      // A poster scan is background work. Its detail loads must never open a
      // Cloudflare WebView or start a host's negative cache.
      silentLoads: true,
    );
  }

  /// One detector per settings controller. Expando keeps test-created
  /// controllers from leaking their detector after the test ends.
  static final Expando<SourceLanguageDetector> _bySettings =
      Expando<SourceLanguageDetector>('sourceLanguageDetector');

  static SourceLanguageDetector forSettings(AppSettingsController settings) {
    return _bySettings[settings] ??=
        SourceLanguageDetector(library: SourceLibrary(settings));
  }

  static const String _scanPrefix = 'sources.langscan.v3.';
  static const String _harvestPrefix = 'sources.langharvest.v1.';

  final SourceLibrary library;
  final int maxSourcesPerTitle;
  final int maxLinkProbesPerTitle;
  final int maxTitlesPerSession;
  final int maxConcurrent;
  final Duration cooldown;
  final Duration missCooldown;
  final Duration sourceTimeout;

  /// Background catalogue harvest. Unlike [scan], this mode has no target
  /// language: it asks each source for the title and stores every audio
  /// language the source actually reports, even when the viewer keeps English.
  final int maxSourcesPerHarvest;
  final int maxLinkProbesPerHarvest;
  final int maxTitlesPerHarvestSession;
  final Duration harvestCooldown;

  final SourceLinksLoader _links;
  late final SourceAutoResolver _resolver;

  final List<_DetectJob> _queue = <_DetectJob>[];
  final Set<String> _known = <String>{};
  int _active = 0;
  int _started = 0;
  int _harvestStarted = 0;
  late int _sourceEpoch = library.installEpoch;
  bool _disposed = false;

  /// Queues one poster's title. Cheap when the language is already proven, the
  /// result is fresh, no extension is installed, or the session scan budget is
  /// used up. The returned future completes when this title's sweep ends; the
  /// badge can ignore it.
  Future<void> scan(
    MediaTitle title,
    ContentType type, {
    String? language,
    bool visible = true,
  }) async {
    if (_disposed || type.isReading) return;
    // A newly installed source changes what a sweep can prove. Reset the
    // session budget so MovieBox is not stuck behind the previous cap, and let
    // the miss-cooldown check below see the new install epoch.
    final int epoch = library.installEpoch;
    if (epoch != _sourceEpoch) {
      _sourceEpoch = epoch;
      _started = 0;
      _harvestStarted = 0;
    }
    final String chosen = (language ?? library.settings.contentLanguage).trim();
    if (chosen.isEmpty || chosen.toLowerCase() == 'english') return;
    // The metadata list or an earlier source sweep already names this audio;
    // no source call can make the HINDI pill more true than it already is.
    final Set<String> alreadyObserved = <String>{
      ...library.capabilities.audioForTitle(title.id),
      ...library.capabilities.audioForTitle(title.title),
      ...SourceLanguageIndex(library.settings).languagesFor(title, type),
    };
    if (languageAvailableFor(
      title,
      type,
      chosen,
      observedAudio: alreadyObserved,
    )) {
      return;
    }

    final String titleKey = normalizedTitleKey(
      title.id.isNotEmpty ? title.id : title.title,
    );
    if (titleKey.isEmpty) return;
    // A sweep is proof for one language only. Learning that a source has no
    // Hindi must not stop a later Tamil check for the same poster.
    final String key = _languageScanKey(titleKey, chosen);
    if (_known.contains(key) || _fresh(key)) return;
    if (_started >= maxTitlesPerSession && !visible) {
      // A background catalogue scan gives way to visible posters. Returning
      // here means the next poster build asks again, which is the requeue.
      return;
    }

    final List<SourceEntry> sources = <SourceEntry>[
      for (final SourceEntry source in library.resolveSources)
        if (source.kind == SourceKind.streaming &&
            !source.preview &&
            library.sourceEnabled(source) &&
            _resolver.isRunnable(source))
          source,
    ];
    if (sources.isEmpty) return;
    final List<SourceEntry> ranked = _rankForLanguage(sources, chosen);
    final int limit = maxSourcesPerTitle <= 0
        ? ranked.length
        : (maxSourcesPerTitle < ranked.length
            ? maxSourcesPerTitle
            : ranked.length);
    final List<SourceEntry> sweep = ranked.take(limit).toList(growable: false);

    _started++;
    _known.add(key);
    final _DetectJob job = _DetectJob(
      key: key,
      title: title,
      type: type,
      language: chosen,
      sources: sweep,
      isMovie: _isMovie(title),
      visible: visible,
    );
    _queue.add(job);
    _pump();
    await job.done.future;
  }

  /// Language-agnostic sweep for the background catalogue harvester.
  ///
  /// It never uses the content-language setting: for each exact source result
  /// it records the result-name tags, the episode `dub` labels and the link
  /// names, so Hindi (or Tamil, Telugu, ...) evidence is stored while the user
  /// still has English selected. MovieBox runs first, but every installed
  /// streaming extension is eligible. A completed sweep is cached for
  /// [harvestCooldown], so an app relaunch reads the stored evidence instead of
  /// asking the sources again.
  Future<void> harvest(
    MediaTitle title,
    ContentType type, {
    bool visible = false,
  }) async {
    if (_disposed || type.isReading) return;
    final int epoch = library.installEpoch;
    if (epoch != _sourceEpoch) {
      _sourceEpoch = epoch;
      _started = 0;
      _harvestStarted = 0;
    }
    final String titleKey = normalizedTitleKey(
      title.id.isNotEmpty ? title.id : title.title,
    );
    if (titleKey.isEmpty) return;
    final String key = 'all.$titleKey';
    if (_known.contains(key) || _freshHarvest(key)) return;
    if (!visible && _harvestStarted >= maxTitlesPerHarvestSession) return;

    final List<SourceEntry> sources = _harvestSources();
    if (sources.isEmpty) return;
    _harvestStarted++;
    _known.add(key);
    final _DetectJob job = _DetectJob(
      key: key,
      title: title,
      type: type,
      language: '',
      sources: sources,
      isMovie: _isMovie(title),
      visible: visible,
      allLanguages: true,
    );
    _queue.add(job);
    _pump();
    await job.done.future;
  }

  /// Installed, enabled and runnable streaming sources, MovieBox first so its
  /// broad dub catalogue is learned before the smaller extensions.
  List<SourceEntry> _harvestSources() {
    final List<SourceEntry> sources = <SourceEntry>[
      for (final SourceEntry source in library.resolveSources)
        if (source.kind == SourceKind.streaming &&
            !source.preview &&
            library.sourceEnabled(source) &&
            _resolver.isRunnable(source))
          source,
    ];
    if (sources.isEmpty) return sources;
    final Map<String, int> order = <String, int>{
      for (int index = 0; index < sources.length; index++)
        sources[index].id: index,
    };
    bool movieBox(SourceEntry source) {
      final String haystack =
          '${source.name} ${source.internalName ?? ''}'.toLowerCase();
      return haystack.contains('moviebox');
    }

    sources.sort((SourceEntry a, SourceEntry b) {
      final int byMovieBox =
          (movieBox(a) ? 0 : 1).compareTo(movieBox(b) ? 0 : 1);
      if (byMovieBox != 0) return byMovieBox;
      return (order[a.id] ?? 0).compareTo(order[b.id] ?? 0);
    });
    final int limit = maxSourcesPerHarvest <= 0
        ? sources.length
        : (maxSourcesPerHarvest < sources.length
            ? maxSourcesPerHarvest
            : sources.length);
    return sources.take(limit).toList(growable: false);
  }

  void _pump() {
    while (!_disposed && _active < maxConcurrent && _queue.isNotEmpty) {
      // Visible posters are served before background catalogue work, while
      // preserving arrival order inside each priority.
      final int visibleAt = _queue.indexWhere((_DetectJob job) => job.visible);
      final _DetectJob job = _queue.removeAt(visibleAt < 0 ? 0 : visibleAt);
      _active++;
      unawaited(
        _run(job).whenComplete(() {
          _active--;
          _known.remove(job.key);
          if (!job.done.isCompleted) job.done.complete();
          _pump();
        }),
      );
    }
  }

  Future<void> _run(_DetectJob job) async {
    if (job.allLanguages) {
      await _runHarvest(job);
      return;
    }
    final SourceCapabilityStore store = library.capabilities;
    final Set<String> found = <String>{};
    int probes = 0;
    bool proven = false;
    bool failed = false;
    bool searched = false;

    void refresh() {
      found.addAll(store.audioForTitle(job.title.id));
      found.addAll(store.audioForTitle(job.title.title));
      found.addAll(
        SourceLanguageIndex(library.settings).languagesFor(
          job.title,
          job.type,
        ),
      );
    }

    // Records what one loaded (or tag-only) result proves. Returns true once
    // the chosen language is proven, so the sweep can stop.
    Future<bool> useMatch(SourceAutoMatch? match) async {
      if (match == null) return false;
      // MovieBox-style sources name the audio in the result itself
      // (`Clayface [Hindi]`, `Demon Slayer ... [Hindi] S1-S5`). That is a
      // real source observation and is enough to draw the badge; no media
      // load and no link probe are needed.
      final Set<String> tagged = taggedAudioLanguages(match.result.name);
      if (tagged.isNotEmpty) {
        store.recordTitleAudio(job.title.id, tagged);
        store.recordTitleAudio(job.title.title, tagged);
      }
      refresh();
      if (_has(found, job.language)) return true;

      final ExtensionMedia? media = match.media;
      if (media == null) return false;
      if (maxLinkProbesPerTitle <= 0 || probes < maxLinkProbesPerTitle) {
        probes++;
        final ExtensionEpisode episode = _probeEpisode(media);
        final ExtensionLinks links = await _loadLinks(
          match.provider,
          episode.data,
        );
        store.recordLinks(
          match.source,
          links.links,
          links.subtitles,
          titleId: job.title.id,
        );
        refresh();
        if (_has(found, job.language)) return true;
      }
      return false;
    }

    try {
      for (final SourceEntry source in job.sources) {
        if (_disposed) return;
        refresh();
        if (_has(found, job.language)) {
          proven = true;
          break;
        }

        final _DetectMatch attempt;
        try {
          attempt = await _match(source, job).timeout(sourceTimeout);
        } on TimeoutException {
          // A timeout is not an honest miss; leave the cooldown untouched.
          failed = true;
          continue;
        }
        if (attempt.failed) failed = true;
        if (attempt.searched) searched = true;
        if (await useMatch(attempt.match)) {
          proven = true;
          break;
        }
        // The plain query may have matched an untagged entry while the
        // language-tagged one sits further down the list (or behind a
        // `title + language` query). Retry when the source uses tags, when no
        // exact result was found, or when this source already proved the
        // chosen language for another title (MovieBox indexes dubs with tags).
        if (attempt.sawTagged ||
            attempt.match == null ||
            _tagFriendly(source, job.language)) {
          final _DetectMatch taggedAttempt;
          try {
            taggedAttempt = await _matchTagged(source, job).timeout(
              sourceTimeout,
            );
          } on TimeoutException {
            failed = true;
            continue;
          }
          if (taggedAttempt.failed) failed = true;
          if (taggedAttempt.searched) searched = true;
          if (await useMatch(taggedAttempt.match)) {
            proven = true;
            break;
          }
        }
      }
      if (found.isNotEmpty) {
        // The badge checks both the metadata id and the display name, so both
        // spellings must carry the observation.
        store.recordTitleAudio(job.title.id, found);
        store.recordTitleAudio(job.title.title, found);
      }
    } catch (_) {
      // A broken/offline source is not a language miss.
      failed = true;
    } finally {
      if (proven) {
        _writeScan(job.key, found, proven: true);
      } else if (!failed && searched) {
        // Only an honestly completed sweep records a miss. A source error,
        // timeout or Cloudflare challenge must not silence the next scan.
        _writeScan(job.key, found, proven: false);
      }
    }
  }

  /// The language-agnostic half of [harvest]. It walks the ranked sources,
  /// records name-tag evidence for every exact result, loads the first exact
  /// result for episode labels and probes one episode's link names, then keeps
  /// going so a later source can add another language.
  Future<void> _runHarvest(_DetectJob job) async {
    final SourceCapabilityStore store = library.capabilities;
    final Set<String> found = <String>{};
    int probes = 0;
    bool searched = false;
    bool failed = false;

    void refresh() {
      found.addAll(store.audioForTitle(job.title.id));
      found.addAll(store.audioForTitle(job.title.title));
      found.addAll(
        SourceLanguageIndex(library.settings).languagesFor(
          job.title,
          job.type,
        ),
      );
    }

    try {
      for (final SourceEntry source in job.sources) {
        if (_disposed) return;
        final _DetectMatch attempt;
        try {
          attempt = await _matchAny(source, job).timeout(sourceTimeout);
        } on TimeoutException {
          failed = true;
          continue;
        }
        if (attempt.failed) failed = true;
        if (attempt.searched) searched = true;
        final SourceAutoMatch? match = attempt.match;
        if (match == null) continue;

        final Set<String> tagged = taggedAudioLanguages(match.result.name);
        if (tagged.isNotEmpty) {
          store.recordTitleAudio(job.title.id, tagged);
          store.recordTitleAudio(job.title.title, tagged);
        }
        final ExtensionMedia? media = match.media;
        if (media != null && probes < maxLinkProbesPerHarvest) {
          probes++;
          final ExtensionEpisode episode = _probeEpisode(media);
          final ExtensionLinks links = await _loadLinks(
            match.provider,
            episode.data,
          );
          store.recordLinks(
            match.source,
            links.links,
            links.subtitles,
            titleId: job.title.id,
          );
        }
        refresh();
      }
      if (found.isNotEmpty) {
        store.recordTitleAudio(job.title.id, found);
        store.recordTitleAudio(job.title.title, found);
      }
    } catch (_) {
      failed = true;
    } finally {
      // A completed search with no language is a real miss and is cached for
      // the long cooldown as well; a total source failure is retried later.
      if (found.isNotEmpty || (searched && !failed)) {
        _writeHarvest(job.key, found);
      }
    }
  }

  /// Searches [source] once and returns its first exact result, after recording
  /// every explicit audio tag the result list carried. No target language is
  /// required, so an English-default install still learns Hindi/Tamil rows.
  Future<_DetectMatch> _matchAny(SourceEntry source, _DetectJob job) async {
    final SourceResolveRequest request = _request(job);
    bool sawTagged = false;
    bool searched = false;
    bool failed = false;
    for (final String query in request.queries.take(2)) {
      if (_disposed) return const _DetectMatch();
      final SourceSearchOutcome outcome =
          await _resolver.searchSourceOutcome(source, query);
      if (outcome.failed) {
        failed = true;
        continue;
      }
      searched = true;
      final List<ExtensionSearchResult> exact = <ExtensionSearchResult>[];
      for (final ExtensionSearchResult result in outcome.results) {
        if (!sourceResultMatchesTruth(
          name: result.name,
          titleKeys: request.titleKeys,
          year: request.year,
          season: request.seasonNumber,
          isMovie: job.isMovie,
        )) {
          continue;
        }
        final Set<String> tags = taggedAudioLanguages(result.name);
        if (tags.isNotEmpty) {
          sawTagged = true;
          library.capabilities.recordTitleAudio(job.title.id, tags);
          library.capabilities.recordTitleAudio(job.title.title, tags);
        }
        exact.add(result);
      }
      // Tagged exact rows go first: their own name is already evidence, and
      // loading the media is only needed for the remaining language detail.
      exact.sort((ExtensionSearchResult a, ExtensionSearchResult b) {
        final bool aTag = taggedAudioLanguages(a.name).isNotEmpty;
        final bool bTag = taggedAudioLanguages(b.name).isNotEmpty;
        if (aTag == bTag) return 0;
        return aTag ? -1 : 1;
      });
      final Set<String> tried = <String>{};
      for (final ExtensionSearchResult result in exact) {
        if (!tried.add(result.url)) continue;
        final SourceAutoMatch? match = await _resolver.chooseResult(
          source,
          result,
          query: query,
          titleId: job.title.id,
        );
        if (match != null) {
          return _DetectMatch(
            match: match,
            sawTagged: sawTagged,
            searched: true,
          );
        }
      }
    }
    return _DetectMatch(
      sawTagged: sawTagged,
      searched: searched,
      failed: failed && !searched,
    );
  }

  Future<_DetectMatch> _match(SourceEntry source, _DetectJob job) async {
    final SourceResolveRequest request = _request(job);
    final SourceAutoMatch? saved = _resolver.cached(request);
    if (saved != null && saved.source.id == source.id) {
      // The saved result's name can already carry the chosen tag. Prove it
      // before loading any media.
      final SourceAutoMatch? tagOnly =
          _tagOnlyMatch(source, saved.result, request, job, saved.query);
      if (tagOnly != null) {
        return _DetectMatch(match: tagOnly, searched: true);
      }
      final SourceAutoMatch? match = await _resolver.chooseResult(
        source,
        saved.result,
        query: saved.query,
        titleId: job.title.id,
      );
      if (match != null) return _DetectMatch(match: match, searched: true);
    }
    bool sawTagged = false;
    bool searched = false;
    bool failed = false;
    for (final String query in request.queries.take(2)) {
      if (_disposed) return const _DetectMatch();
      final SourceSearchOutcome outcome =
          await _resolver.searchSourceOutcome(source, query);
      if (outcome.failed) {
        failed = true;
        continue;
      }
      searched = true;
      final List<ExtensionSearchResult> results = outcome.results;
      sawTagged = sawTagged ||
          results.any(
            (ExtensionSearchResult result) =>
                taggedAudioLanguages(result.name).isNotEmpty,
          );
      final SourceAutoMatch? match = await _choose(
        source,
        results,
        request,
        job,
        query,
      );
      if (match != null) {
        return _DetectMatch(
          match: match,
          sawTagged: sawTagged,
          searched: true,
        );
      }
    }
    return _DetectMatch(
      sawTagged: sawTagged,
      searched: searched,
      failed: failed && !searched,
    );
  }

  /// Second chance for sources that name the dub in the result
  /// (`Clayface [Hindi]`). Only a result tagged with the chosen language is
  /// accepted, so an unrelated `[Tamil]` entry cannot prove Hindi. Tries the
  /// primary title and then the first alias, because AniList/TMDB and a source
  /// often spell an anime differently.
  Future<_DetectMatch> _matchTagged(
    SourceEntry source,
    _DetectJob job,
  ) async {
    if (_disposed) return const _DetectMatch();
    final SourceResolveRequest request = _request(job);
    bool sawTagged = false;
    bool searched = false;
    bool failed = false;
    for (final String base in request.queries.take(2)) {
      final String query = '$base ${job.language}'.trim();
      final SourceSearchOutcome outcome =
          await _resolver.searchSourceOutcome(source, query);
      if (outcome.failed) {
        failed = true;
        continue;
      }
      searched = true;
      final List<ExtensionSearchResult> tagged = <ExtensionSearchResult>[
        for (final ExtensionSearchResult result in outcome.results)
          if (taggedAudioLanguages(
            result.name,
          ).any((String value) =>
              value.toLowerCase() == job.language.toLowerCase()))
            result,
      ];
      if (tagged.isEmpty) continue;
      sawTagged = true;
      final SourceAutoMatch? match =
          await _choose(source, tagged, request, job, query);
      if (match != null) {
        return _DetectMatch(match: match, sawTagged: true, searched: true);
      }
    }
    return _DetectMatch(
      sawTagged: sawTagged,
      searched: searched,
      failed: failed && !searched,
    );
  }

  /// Picks an exact match. A result whose name already carries the chosen
  /// audio tag is immediate evidence: no `loadMedia`, no link probe. Only
  /// untagged (or wrongly tagged) exact results are loaded for their episode
  /// labels. Year and season guards run before either path.
  Future<SourceAutoMatch?> _choose(
    SourceEntry source,
    List<ExtensionSearchResult> results,
    SourceResolveRequest request,
    _DetectJob job,
    String query,
  ) async {
    final String wanted = job.language.toLowerCase();
    // 1. Tag-only evidence.
    for (final ExtensionSearchResult result in results) {
      final SourceAutoMatch? tagOnly =
          _tagOnlyMatch(source, result, request, job, query);
      if (tagOnly != null) return tagOnly;
    }
    // 2. Exact results without usable tag evidence still need their media
    // loaded so episode dub labels or links can prove the language.
    final List<ExtensionSearchResult> ordered = <ExtensionSearchResult>[
      for (final ExtensionSearchResult result in results)
        if (taggedAudioLanguages(result.name)
            .any((String value) => value.toLowerCase() == wanted))
          result,
      ...results,
    ];
    final Set<String> tried = <String>{};
    for (final ExtensionSearchResult result in ordered) {
      if (!tried.add(result.url)) continue;
      if (!sourceResultMatchesTruth(
        name: result.name,
        titleKeys: request.titleKeys,
        year: request.year,
        season: request.seasonNumber,
        isMovie: job.isMovie,
      )) {
        continue;
      }
      final SourceAutoMatch? match = await _resolver.chooseResult(
        source,
        result,
        query: query,
        titleId: job.title.id,
      );
      if (match != null) return match;
    }
    return null;
  }

  /// A tag-only match when the result is the exact title, passes the year and
  /// season guards, and names the chosen language.
  SourceAutoMatch? _tagOnlyMatch(
    SourceEntry source,
    ExtensionSearchResult result,
    SourceResolveRequest request,
    _DetectJob job,
    String query,
  ) {
    if (!sourceResultMatchesTruth(
      name: result.name,
      titleKeys: request.titleKeys,
      year: request.year,
      season: request.seasonNumber,
      isMovie: job.isMovie,
    )) {
      return null;
    }
    final String wanted = job.language.toLowerCase();
    final Set<String> tagged = taggedAudioLanguages(result.name);
    if (!tagged.any((String value) => value.toLowerCase() == wanted)) {
      return null;
    }
    return SourceAutoMatch(
      source: source,
      provider: library.extensionProvider(source),
      result: result,
      query: query,
    );
  }

  SourceResolveRequest _request(_DetectJob job) {
    return SourceResolveRequest(
      title: job.title.title,
      kind: SourceKind.streaming,
      alternativeTitles: job.title.alternativeTitles,
      searchAliases: job.title.searchAliases,
      year: job.title.year > 0
          ? job.title.year
          : DateTime.tryParse(job.title.releaseDate)?.year,
    );
  }

  static bool _isMovie(MediaTitle title) {
    final String type = title.type.trim().toLowerCase();
    return type.contains('movie') || type == 'film';
  }

  /// True when a source is known to advertise dubs as name tags, so a
  /// language-qualified search is worth one extra call even when the first
  /// result page showed no tag. MovieBox is the common case; any source that
  /// already proved the chosen language for another title counts too.
  bool _tagFriendly(SourceEntry source, String language) {
    if (source.name.toLowerCase().contains('moviebox')) return true;
    final String wanted = language.toLowerCase();
    return library.capabilities
        .read(source)
        .audioLanguages
        .any((String value) => value.toLowerCase() == wanted);
  }

  /// MovieBox-style sources are the broadest multi-language catalogue, and a
  /// source that already returned the chosen language is the best witness for
  /// the next poster. Both move ahead of the user's priority order.
  List<SourceEntry> _rankForLanguage(
    List<SourceEntry> sources,
    String language,
  ) {
    final String wanted = language.toLowerCase();
    final List<SourceEntry> base = library.resolveSources;
    int rank(SourceEntry source) {
      final Set<String> known =
          library.capabilities.read(source).audioLanguages;
      if (known.any((String value) => value.toLowerCase() == wanted)) return 0;
      if (source.name.toLowerCase().contains('moviebox')) return 1;
      return 2;
    }

    final List<SourceEntry> ranked = sources.toList();
    final Map<String, int> order = <String, int>{
      for (int index = 0; index < base.length; index++) base[index].id: index,
    };
    ranked.sort((SourceEntry a, SourceEntry b) {
      final int byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      return (order[a.id] ?? 1 << 20).compareTo(order[b.id] ?? 1 << 20);
    });
    return ranked;
  }

  ExtensionEpisode _probeEpisode(ExtensionMedia media) {
    for (final ExtensionEpisode episode in media.episodes) {
      if (audioLanguagesFromText(episode.dub).isNotEmpty) return episode;
    }
    return media.episodes.first;
  }

  Future<ExtensionLinks> _loadLinks(String provider, String data) async {
    try {
      return await _links(provider: provider, data: data);
    } catch (_) {
      return const ExtensionLinks(
        links: <ExtensionLink>[],
        subtitles: <ExtensionSubtitle>[],
      );
    }
  }

  bool _fresh(String key) {
    final String raw = library.settings.getPref<String>('$_scanPrefix$key', '');
    if (raw.isEmpty) return false;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return false;
      final Object? at = decoded['at'];
      if (at is! num) return false;
      final DateTime time = DateTime.fromMillisecondsSinceEpoch(at.toInt());
      final Duration age = DateTime.now().difference(time);
      // A proven language stays true for the long cooldown. A miss is only
      // valid while the installed-source set is unchanged, and then only for
      // the short miss cooldown so a temporary source failure heals quickly.
      if (decoded['hit'] == true) return age < cooldown;
      final Object? epoch = decoded['epoch'];
      if (epoch is num && epoch.toInt() != library.installEpoch) return false;
      return age < missCooldown;
    } catch (_) {
      return false;
    }
  }

  static String _languageScanKey(String titleKey, String language) {
    final String lang = normalizedTitleKey(language);
    return lang.isEmpty ? titleKey : '$titleKey.$lang';
  }

  bool _freshHarvest(String key) {
    final String raw =
        library.settings.getPref<String>('$_harvestPrefix$key', '');
    if (raw.isEmpty) return false;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return false;
      final Object? at = decoded['at'];
      if (at is! num) return false;
      final Object? epoch = decoded['epoch'];
      if (epoch is num && epoch.toInt() != library.installEpoch) return false;
      final DateTime time = DateTime.fromMillisecondsSinceEpoch(at.toInt());
      return DateTime.now().difference(time) < harvestCooldown;
    } catch (_) {
      return false;
    }
  }

  void _writeHarvest(String key, Set<String> found) {
    library.settings.setPrefStringQuiet(
      '$_harvestPrefix$key',
      jsonEncode(<String, Object?>{
        'at': DateTime.now().millisecondsSinceEpoch,
        'epoch': library.installEpoch,
        if (found.isNotEmpty) 'audio': found.toList()..sort(),
      }),
    );
  }

  void _writeScan(String key, Set<String> found, {required bool proven}) {
    library.settings.setPrefStringQuiet(
      '$_scanPrefix$key',
      jsonEncode(<String, Object?>{
        'at': DateTime.now().millisecondsSinceEpoch,
        'hit': proven,
        'epoch': library.installEpoch,
        if (found.isNotEmpty) 'audio': found.toList()..sort(),
      }),
    );
  }

  static bool _has(Set<String> values, String language) {
    final String needle = language.trim().toLowerCase();
    return values.any((String value) => value.toLowerCase() == needle);
  }

  static Future<ExtensionLinks> _hostLinks({
    required String provider,
    required String data,
  }) {
    return SourceHost.links(
      provider: provider,
      data: data,
      silent: true,
    );
  }

  void dispose() {
    _disposed = true;
    for (final _DetectJob job in _queue) {
      if (!job.done.isCompleted) job.done.complete();
    }
    _queue.clear();
    _known.clear();
  }
}

class _DetectJob {
  _DetectJob({
    required this.key,
    required this.title,
    required this.type,
    required this.language,
    required this.sources,
    required this.isMovie,
    required this.visible,
    this.allLanguages = false,
  });

  final String key;
  final MediaTitle title;
  final ContentType type;
  final String language;
  final List<SourceEntry> sources;

  /// Season-range results can never prove a movie.
  final bool isMovie;

  /// Visible posters outrank background catalogue scans in the queue.
  final bool visible;

  /// True for [SourceLanguageDetector.harvest]: collect every language instead
  /// of stopping at [language].
  final bool allLanguages;
  final Completer<void> done = Completer<void>();
}

/// What one source lookup found, including whether its result list showed any
/// bracketed audio tags. That flag decides whether a language-qualified search
/// is worth a second network call.
///
/// [searched] separates an honest empty answer (safe to record as a miss) from
/// [failed], where the source could not be asked at all. A failed lookup must
/// never start the miss cooldown.
class _DetectMatch {
  const _DetectMatch({
    this.match,
    this.sawTagged = false,
    this.searched = false,
    this.failed = false,
  });

  final SourceAutoMatch? match;
  final bool sawTagged;
  final bool searched;
  final bool failed;
}
