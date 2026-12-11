import 'dart:async';
import 'dart:convert';

import '../../core/content/content_type.dart';
import '../../core/content/title_language.dart';
import '../../core/settings/app_settings.dart';
import '../home/models/home_models.dart';
import 'extension_host.dart';
import 'source_auto_resolve.dart';
import 'source_capabilities.dart';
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
    this.maxSourcesPerTitle = 0,
    this.maxLinkProbesPerTitle = 0,
    this.maxTitlesPerSession = 120,
    this.maxConcurrent = 2,
    this.cooldown = const Duration(hours: 12),
  }) : _links = linksLoader ?? _hostLinks {
    _resolver = SourceAutoResolver(
      library: library,
      search: search,
      mediaLoader: mediaLoader,
      extensionLoader: extensionLoader,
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

  static const String _scanPrefix = 'sources.langscan.';

  final SourceLibrary library;
  final int maxSourcesPerTitle;
  final int maxLinkProbesPerTitle;
  final int maxTitlesPerSession;
  final int maxConcurrent;
  final Duration cooldown;
  final SourceLinksLoader _links;
  late final SourceAutoResolver _resolver;

  final List<_DetectJob> _queue = <_DetectJob>[];
  final Set<String> _known = <String>{};
  int _active = 0;
  int _started = 0;
  bool _disposed = false;

  /// Queues one poster's title. Cheap when the language is already proven, the
  /// result is fresh, no extension is installed, or the session scan budget is
  /// used up. The returned future completes when this title's sweep ends; the
  /// badge can ignore it.
  Future<void> scan(
    MediaTitle title,
    ContentType type, {
    String? language,
  }) async {
    if (_disposed || type.isReading) return;
    final String chosen = (language ?? library.settings.contentLanguage).trim();
    if (chosen.isEmpty || chosen.toLowerCase() == 'english') return;
    // The metadata list or an earlier source sweep already names this audio;
    // no source call can make the HINDI pill more true than it already is.
    final Set<String> alreadyObserved = <String>{
      ...library.capabilities.audioForTitle(title.id),
      ...library.capabilities.audioForTitle(title.title),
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
    if (_started >= maxTitlesPerSession) return;

    final List<SourceEntry> sources = <SourceEntry>[
      for (final SourceEntry source in library.resolveSources)
        if (source.kind == SourceKind.streaming &&
            !source.preview &&
            library.sourceEnabled(source) &&
            _resolver.isRunnable(source))
          source,
    ];
    if (sources.isEmpty) return;
    final int limit = maxSourcesPerTitle <= 0
        ? sources.length
        : (maxSourcesPerTitle < sources.length
            ? maxSourcesPerTitle
            : sources.length);
    final List<SourceEntry> sweep = sources.take(limit).toList(growable: false);

    _started++;
    _known.add(key);
    final _DetectJob job = _DetectJob(
      key: key,
      title: title,
      language: chosen,
      sources: sweep,
    );
    _queue.add(job);
    _pump();
    await job.done.future;
  }

  void _pump() {
    while (!_disposed && _active < maxConcurrent && _queue.isNotEmpty) {
      final _DetectJob job = _queue.removeAt(0);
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
    final SourceCapabilityStore store = library.capabilities;
    final Set<String> found = <String>{};
    int probes = 0;
    try {
      for (final SourceEntry source in job.sources) {
        if (_disposed) return;
        final SourceAutoMatch? match = await _match(source, job);
        if (match == null || match.media == null) continue;
        found.addAll(store.audioForTitle(job.title.id));
        found.addAll(store.audioForTitle(job.title.title));
        if (_has(found, job.language)) break;

        if (maxLinkProbesPerTitle <= 0 || probes < maxLinkProbesPerTitle) {
          probes++;
          final ExtensionEpisode episode = _probeEpisode(match.media!);
          final ExtensionLinks links =
              await _loadLinks(match.provider, episode.data);
          store.recordLinks(
            source,
            links.links,
            links.subtitles,
            titleId: job.title.id,
          );
          found.addAll(store.audioForTitle(job.title.id));
          found.addAll(store.audioForTitle(job.title.title));
          if (_has(found, job.language)) break;
        }
      }
      if (found.isNotEmpty) {
        // The badge checks both the metadata id and the display name, so both
        // spellings must carry the observation.
        store.recordTitleAudio(job.title.id, found);
        store.recordTitleAudio(job.title.title, found);
      }
    } catch (_) {
      // A broken/offline source is not a language miss. The cooldown below
      // still keeps it from being retried on every poster rebuild.
    } finally {
      _writeScan(job.key, found);
    }
  }

  Future<SourceAutoMatch?> _match(SourceEntry source, _DetectJob job) async {
    final SourceResolveRequest request = SourceResolveRequest(
      title: job.title.title,
      kind: SourceKind.streaming,
      year: DateTime.tryParse(job.title.releaseDate)?.year,
    );
    final SourceAutoMatch? saved = _resolver.cached(request);
    if (saved != null && saved.source.id == source.id) {
      final SourceAutoMatch? match = await _resolver.chooseResult(
        source,
        saved.result,
        query: saved.query,
        titleId: job.title.id,
      );
      if (match != null) return match;
    }
    for (final String query in request.queries.take(2)) {
      if (_disposed) return null;
      final List<ExtensionSearchResult> results =
          await _resolver.searchSource(source, query);
      final ExtensionSearchResult? hit = bestSearchMatch(results, request);
      if (hit == null) continue;
      final SourceAutoMatch? match = await _resolver.chooseResult(
        source,
        hit,
        query: query,
        titleId: job.title.id,
      );
      if (match != null) return match;
    }
    return null;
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
      return DateTime.now().difference(time) < cooldown;
    } catch (_) {
      return false;
    }
  }

  static String _languageScanKey(String titleKey, String language) {
    final String lang = normalizedTitleKey(language);
    return lang.isEmpty ? titleKey : '$titleKey.$lang';
  }

  void _writeScan(String key, Set<String> found) {
    library.settings.setPrefString(
      '$_scanPrefix$key',
      jsonEncode(<String, Object?>{
        'at': DateTime.now().millisecondsSinceEpoch,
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
    return ExtensionHost.links(provider: provider, data: data);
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
    required this.language,
    required this.sources,
  });

  final String key;
  final MediaTitle title;
  final String language;
  final List<SourceEntry> sources;
  final Completer<void> done = Completer<void>();
}
