import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/content/content_type.dart';
import '../../core/content/title_language.dart';
import '../../core/library/library_models.dart';
import '../../core/network/artwork_cache.dart';
import '../../core/network/network_allowlist.dart';
import '../../core/progress/progress_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/settings/title_alerts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/poster_badges.dart';
import '../../core/ui/press_scale.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/title_resolver.dart';
import '../comments/comments_section.dart';
import '../downloads/download_playback.dart';
import '../downloads/download_service.dart';
import '../home/models/home_models.dart';
import '../library/save_to_list_sheet.dart';
import '../likes/like_service.dart';
import '../metadata/data/anilist_models.dart';
import '../metadata/data/metadata_mapping.dart';
import '../metadata/data/metadata_service.dart';
import '../metadata/data/title_artwork.dart';
import '../metadata/data/tmdb_mapping.dart';
import '../metadata/data/tmdb_models.dart';
import '../reader/chapter_downloads_screen.dart';
import '../reader/manga_reader_screen.dart';
import '../reader/novel_reader_screen.dart';
import '../player/local_video_player_screen.dart';
import '../player/playback_source.dart';
import '../player/player_episode.dart';
import '../player/player_settings.dart';
import '../sources/extension_host.dart';
import '../sources/providers_hub_screen.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_capabilities.dart';
import '../sources/source_host.dart';
import '../sources/source_language_index.dart';
import '../sources/source_library.dart';
import '../sources/source_match_line.dart';
import '../sources/source_models.dart';
import '../sources/source_picker_sheet.dart';
import '../sources/source_playback.dart';
import '../sources/source_widgets.dart';
import '../sources/stream_quality_probe.dart';
import '../sources/wrong_title_sheet.dart';
import 'download_sheet.dart';
import 'season_mapping.dart';
import 'title_hero_trailer.dart';
import 'trailer_screen.dart';

/// S29 - Title detail for all four v1 content types.
///
/// AniList titles load the CR-51 metadata bundle through [MetadataService];
/// the local catalogue still renders every screen offline. Playback resolves
/// the requested episode from installed sources and comments are CR-52.
class TitleDetailScreen extends StatefulWidget {
  const TitleDetailScreen({
    super.key,
    required this.entry,
    this.heroTag,
    this.resumeProgress,
    this.metadataBundle,
    this.likeService,
    this.initialTab = 0,
    this.seasonLoader,
    this.franchiseLoader,
    this.autoResolver,
  });

  final CatalogueEntry entry;

  /// Set only when the detail was opened from the Home hero. Enables the
  /// CR-13 shared-element transition without clashing with poster rails.
  final String? heroTag;

  /// CR-28 saved position. The reader resumes at the stored chapter/page and
  /// the primary action becomes `Resume`.
  final ProgressEntry? resumeProgress;

  /// CR-51 test seam. Production leaves this null and loads through the
  /// metadata service; a supplied bundle skips the network entirely.
  final TitleMetadataBundle? metadataBundle;

  /// CR-62 test seam. Production resolves the local/demo service from settings.
  final LikeService? likeService;

  /// Opens a section directly (device deep checks and widget tests).
  final int initialTab;

  /// CR-75 test seam. Production resolves episodes through [MetadataService];
  /// a supplied loader keeps widget tests away from the network.
  final Future<TmdbSeasonDetails?> Function(String id, int seasonNumber)?
      seasonLoader;

  /// Test seam for the season-name pills above the Language & Season row.
  /// Production resolves related AniList entries through [MetadataService] so
  /// sequels of sequels (Naruto → Shippuden → Boruto) can be listed together.
  final Future<TitleMetadataBundle?> Function(String id)? franchiseLoader;

  /// Test seam for Auto Resolve. Production builds the resolver from saved
  /// Source Priority and the installed CloudStream extensions.
  final SourceAutoResolver? autoResolver;

  @override
  State<TitleDetailScreen> createState() => _TitleDetailScreenState();
}

class _TitleDetailScreenState extends State<TitleDetailScreen> {
  int _tab = 0;
  final ScrollController _scroll = ScrollController();
  bool _heroVisible = true;
  double _heroParallax = 0;
  TitleMetadataBundle? _bundle;
  CatalogueEntry? _liveEntry;
  bool _bundleLoading = false;
  bool _bundleFailed = false;
  bool _loadStarted = false;

  SourceAutoResolveController? _autoResolve;
  Timer? _autoResolveDelay;
  bool _sourceOpening = false;
  bool _playWhenResolved = false;
  int _pendingUnit = 1;
  int? _pendingSeason;
  CatalogueEntry? _pendingEntry;
  bool _synopsisExpanded = false;
  bool _notifyOn = false;

  /// Title art. TMDB's logo is the colourful name that belongs
  /// to the artwork; the gradient text title is the offline fallback.
  String? _titleLogo;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _scroll.addListener(_onScroll);
    _bundle = widget.metadataBundle;
    _syncEntryFromBundle();
    unawaited(_loadTitleLogo());
    TitleAlertStore.instance.load().then((_) {
      if (!mounted) return;
      setState(() => _notifyOn = TitleAlertStore.instance.isOn(entry.id));
    });
  }

  @override
  void didUpdateWidget(TitleDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entry.title.id != oldWidget.entry.title.id) {
      _titleLogo = null;
      unawaited(_loadTitleLogo());
    }
  }

  Future<void> _loadTitleLogo() async {
    final String id = entry.title.id;
    final TitleArtwork? artwork =
        await MetadataService.instance.titleArtwork(entry.title);
    if (!mounted || entry.title.id != id) return;
    final String? logo = artwork?.logoUrl;
    if (logo == null || logo.isEmpty || logo == _titleLogo) return;
    setState(() => _titleLogo = logo);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted) return;
    _loadStarted = true;
    if (_bundle == null &&
        (NetworkAllowlist.isAniListId(widget.entry.id) ||
            NetworkAllowlist.isTmdbId(widget.entry.id))) {
      _loadBundle();
    } else {
      _startAutoResolve();
    }
  }

  /// CR-75: the list payload is sparse. Once TMDB details arrive, the title
  /// page renders the details values and the hero can hand over to the
  /// official trailer.
  void _syncEntryFromBundle() {
    final TmdbTitleDetails? tmdb = _bundle?.tmdb;
    if (tmdb == null) {
      _liveEntry = null;
      return;
    }
    _liveEntry = CatalogueEntry(
      contentType: ContentType.movieTv,
      title: mapTmdbDetailsToMediaTitle(widget.entry.title, tmdb),
    );
  }

  Future<void> _loadBundle() async {
    setState(() => _bundleLoading = true);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool kidsMode = settings?.profileKidsMode ?? false;
    final bool adultMode = settings?.showsAdultContent ?? false;
    final TitleMetadataBundle? bundle = await MetadataService.instance
        .details(widget.entry.id, kidsMode: kidsMode, adultMode: adultMode);
    if (!mounted) return;
    setState(() {
      _bundle = bundle;
      _bundleLoading = false;
      _bundleFailed = bundle == null;
      _syncEntryFromBundle();
    });
    unawaited(_loadTitleLogo());
    _startAutoResolve();
  }

  /// Starts the background sweep a moment after the page opens. The delay lets
  /// the metadata bundle arrive and gives the viewer a chance to back out
  /// before any provider is contacted; [dispose] cancels a pending sweep.
  void _startAutoResolve() {
    if (_autoResolve != null || _autoResolveDelay != null) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final SourceLibrary library = SourceLibrary(settings);
    final bool autoOnOpen = library.autoResolveOnOpen;
    if (!autoOnOpen && !isReading) return;
    final SourceAutoResolveController? controller = _newAutoResolveController();
    if (controller == null) return;
    _autoResolve = controller;
    if (!autoOnOpen) return;
    // A sweep with no runnable source would only flash a failure. Keep the
    // resolver card idle until a reading extension is installed.
    if (isReading &&
        controller.resolver.candidates(controller.request.kind).isEmpty) {
      return;
    }
    _autoResolveDelay = Timer(const Duration(milliseconds: 350), () {
      _autoResolveDelay = null;
      if (mounted) unawaited(controller.run());
    });
  }

  /// Builds a resolver only when at least one installed source can be asked.
  /// The background sweep and an explicit Play share this, so a title tap and
  /// the page-open sweep always search the same source list.
  SourceAutoResolveController? _newAutoResolveController() {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final SourceLibrary library = SourceLibrary(settings);
    final SourceAutoResolver resolver =
        widget.autoResolver ?? SourceAutoResolver(library: library);
    final SourceResolveRequest request = _resolveRequest();
    final bool searchable = resolver.candidates(request.kind).isNotEmpty;
    // Reading shelves keep the resolver card even without a runnable
    // extension so the source row stays in parity with Movies and Anime.
    if (!searchable && !isReading) return null;
    return SourceAutoResolveController(resolver: resolver, request: request)
      ..addListener(_onAutoResolveChanged);
  }

  /// Play is an explicit request: it may search even when the automatic
  /// on-open sweep is turned off in Settings.
  SourceAutoResolveController? _resolverForPlay() {
    final SourceAutoResolveController? existing = _autoResolve;
    if (existing != null) return existing;
    final SourceAutoResolveController? created = _newAutoResolveController();
    if (created == null) return null;
    setState(() => _autoResolve = created);
    return created;
  }

  /// The source this title is pinned to, or null for Auto Resolve.
  SourceEntry? get _pinnedSource {
    final SourceAutoResolveController? controller = _autoResolve;
    final String? id = controller?.pinnedSourceId;
    if (controller == null || id == null) return null;
    return controller.resolver.library.sourceById(id);
  }

  Future<void> _pickSource() async {
    final SourceAutoResolveController? controller = _autoResolve;
    if (controller == null) return;
    final SourcePickerResult? picked = await showSourcePickerSheet(
      context,
      sources: controller.resolver.candidates(controller.request.kind),
      pinnedSourceId: controller.pinnedSourceId,
      library: controller.resolver.library,
      emptyMessage: isReading
          ? (type == ContentType.manga
              ? 'No runnable manga source yet. In Sources, open the Mihon '
                  'ecosystem and tap each installed manga source once to '
                  'download its extension file. Until then Read opens the '
                  'built-in sample reader.'
              : 'No runnable novel source yet. In Sources, open the LNReader '
                  'or Mangayomi ecosystem, install a novel source and tap it '
                  'once to download its code. Until then Read opens the '
                  'built-in sample reader.')
          : null,
    );
    if (!mounted || picked == null) return;
    if (picked.sourceId == controller.pinnedSourceId) return;
    await controller.selectSource(picked.sourceId);
  }

  /// Title correction: search one source for the real title, then
  /// keep the result the viewer picks as this title's pinned match.
  Future<void> _openWrongTitle() async {
    final SourceAutoResolveController? controller = _autoResolve;
    if (controller == null) return;
    final SourceAutoMatch? match = controller.state.match;
    final SourceAutoMatch? pinned =
        controller.resolver.pinnedMatch(controller.request);
    final List<SourceEntry> sources =
        controller.resolver.wrongTitleCandidates(controller.request.kind);
    if (sources.isEmpty) {
      _snack('No installed source can be searched for this title yet.');
      return;
    }
    final SourceEntry source = match?.source ?? pinned?.source ?? sources.first;
    final SourceAutoMatch? corrected = await showWrongTitleSheet(
      context,
      resolver: controller.resolver,
      request: controller.request,
      source: source,
      // Start from the corrected name when one is already pinned so the
      // CURRENT result is visible in the grid.
      initialQuery: pinned?.result.name,
    );
    if (!mounted || corrected == null) return;
    controller.applyMatch(corrected);
    _snack('Pinned “${corrected.result.name}” from ${corrected.source.name}.');
  }

  /// Resolver overflow menu: Cloudflare, sign-in and settings for
  /// the source that is currently matched or pinned to this title.
  Future<void> _openSourceMenu(SourceMenuAction action) async {
    final SourceAutoResolveController? controller = _autoResolve;
    if (controller == null) return;
    final SourceAutoMatch? match = controller.state.match;
    final SourceEntry? source = match?.source ?? _pinnedSource;
    if (source == null) return;
    final SourceLibrary library = controller.resolver.library;
    final String provider = match != null && match.source.id == source.id
        ? match.provider
        : library.extensionProvider(source);
    if (provider.isEmpty) {
      _snack(
        'Open ${source.name} in Sources once so its extension is ready.',
      );
      return;
    }

    if (action == SourceMenuAction.sourceSettings) {
      bool opened = false;
      try {
        opened = await SourceHost.hasSettings(provider: provider) &&
            await SourceHost.openSettings(
              provider: provider,
              title: source.name,
            );
      } catch (_) {
        opened = false;
      }
      if (!mounted) return;
      if (!opened) {
        // Sources without a native screen still get MOVEXA's local language,
        // quality and adult-filter preferences.
        await showSourcePrefsSheet(
          context,
          library: library,
          source: source,
        );
      }
      return;
    }

    String? url;
    try {
      url = await SourceHost.sourceUrl(provider);
    } catch (_) {
      url = null;
    }
    if (!mounted) return;
    if (url == null || url.isEmpty) {
      _snack('${source.name} does not expose a site URL.');
      return;
    }

    final bool closed = await SourceHost.openWebView(
      url: url,
      provider: provider,
      title: action == SourceMenuAction.solveCloudflare
          ? 'Solve Cloudflare'
          : 'Sign in',
      // A challenge screen closes itself once cf_clearance lands; a sign-in
      // screen belongs to the viewer.
      stayOpen: action != SourceMenuAction.solveCloudflare,
    );
    if (!mounted || !closed) return;
    _snack('Returned from ${source.name}. Checking it again…');
    unawaited(controller.run());
  }

  /// `(CS · CineStream)`-style label for the resolver card.
  String? _sourceTagFor(SourceEntry? source) {
    if (source == null) return null;
    final SourceAutoResolveController? controller = _autoResolve;
    if (controller == null) return null;
    final SourceEcosystem? ecosystem =
        controller.resolver.library.ecosystemForSource(source);
    final String? code = switch (ecosystem?.id) {
      'cloudstream' => 'CS',
      'mihon' => 'MH',
      'aniyomi' => 'Ani',
      _ => null,
    };
    if (code == null) {
      // A pinned pill already shows the source name; only Auto Resolve needs
      // the fallback label for a source whose repo is not in a known shelf.
      return _pinnedSource?.id == source.id ? null : source.name;
    }
    return '($code · ${source.name})';
  }

  /// Resolves the requested episode, then opens it once a source matches.
  /// There is deliberately no local-file fallback here: Play on a catalogue
  /// title must never open the device picker.
  ///
  /// [season] is the TMDB season or the AniList franchise season the page is
  /// showing. Provider packs can hold several seasons, so the unit alone is
  /// ambiguous once a match spans more than one season.
  void _requestPlay(int unit, CatalogueEntry target, {int? season}) {
    _rememberTitle();
    final SourceAutoResolveController? ready = _autoResolve;
    if (ready != null && ready.state.hasMatch) {
      unawaited(_playMatchedSource(unit, target, season: season));
      return;
    }
    final SourceAutoResolveController? controller = _resolverForPlay();
    if (controller == null) {
      unawaited(_showNoSourcesDialog());
      return;
    }
    _pendingUnit = unit;
    _pendingSeason = season;
    _pendingEntry = target;
    _playWhenResolved = true;
    _autoResolveDelay?.cancel();
    _autoResolveDelay = null;
    if (controller.state.isSearching) {
      _snack('Searching installed sources — playback starts when one matches.');
      return;
    }
    _snack('Searching installed sources for episode $unit…');
    unawaited(controller.run());
  }

  /// The episode list only has the resolve callback; returning true keeps its
  /// rows from falling back to a local file.
  Future<bool> _requestPlayFromList(
    int unit,
    CatalogueEntry target, {
    int? season,
  }) async {
    _requestPlay(unit, target, season: season);
    return true;
  }

  Future<void> _showNoSourcesDialog() async {
    final SourceLibrary library = SourceLibrary(AppSettingsScope.of(context));
    final List<SourceEntry> installed = library.installedSources
        .where(
          (SourceEntry source) =>
              source.kind == SourceKind.streaming && !source.preview,
        )
        .toList(growable: false);
    final bool needsDownload = installed.isNotEmpty &&
        installed.any(
          (SourceEntry source) => (library.extensionPath(source) ?? '').isEmpty,
        );
    final bool open = await showAppDialog(
      context,
      title: installed.isEmpty ? 'No source installed' : 'Source needs setup',
      message: installed.isEmpty
          ? 'Play needs a streaming source. Add a CloudStream extension in '
              'Sources, then press Play again.'
          : 'Your source is installed, but its extension file is not ready. '
              'Open Sources and tap the source once to finish the download.',
      confirmLabel: 'Open Sources',
      cancelLabel: 'Not now',
    );
    if (!mounted || !open) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProvidersHubScreen(),
      ),
    );
    if (!mounted || !needsDownload) return;
    _snack('Tap the installed source in Sources to finish its download.');
  }

  Future<void> _showNoMatchDialog() async {
    final bool retry = await showAppDialog(
      context,
      title: 'No source matched',
      message: 'None of the installed sources found this title. Add another '
          'source or try again.',
      confirmLabel: 'Try again',
      cancelLabel: 'Close',
    );
    if (!mounted || !retry) return;
    _playWhenResolved = true;
    unawaited(_autoResolve?.run() ?? Future<void>.value());
  }

  void _onAutoResolveChanged() {
    if (!mounted) return;
    setState(() {});
    final SourceAutoResolveController? controller = _autoResolve;
    if (!_playWhenResolved || controller == null) return;
    final SourceAutoResolveState state = controller.state;
    if (state.hasMatch) {
      _playWhenResolved = false;
      final int unit = _pendingUnit;
      final int? season = _pendingSeason;
      final CatalogueEntry target = _pendingEntry ?? entry;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_playMatchedSource(unit, target, season: season));
        }
      });
    } else if (state.status == SourceAutoResolveStatus.failed) {
      _playWhenResolved = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_showNoMatchDialog());
      });
    }
  }

  SourceResolveRequest _resolveRequest() {
    final int? fallbackYear = entry.title.year > 0 ? entry.title.year : null;
    final SourceKind kind = _resolveKind;
    final TmdbTitleDetails? tmdb = _bundle?.tmdb;
    if (tmdb != null) {
      final String date = tmdb.date;
      final int? year =
          date.length >= 4 ? int.tryParse(date.substring(0, 4)) : fallbackYear;
      return SourceResolveRequest(
        title: tmdb.title,
        kind: kind,
        alternativeTitles: <String>[
          if (tmdb.originalTitle != null) tmdb.originalTitle!,
          entry.title.title,
        ],
        year: year,
      );
    }
    final AniListMedia? media = _bundle?.media;
    if (media != null) {
      final String primary = media.title.preferred.isEmpty
          ? entry.title.title
          : media.title.preferred;
      return SourceResolveRequest(
        title: primary,
        kind: kind,
        alternativeTitles: <String>[
          if (media.title.romaji != null) media.title.romaji!,
          if (media.title.english != null) media.title.english!,
          if (media.title.native != null) media.title.native!,
          entry.title.title,
        ],
        // AniList synonyms are search hints only; a synonym may name a
        // different work and must not prove this title's audio.
        searchAliases: media.synonyms,
        year: media.seasonYear ?? media.startDate?.year ?? fallbackYear,
      );
    }
    return SourceResolveRequest(
      title: entry.title.title,
      kind: kind,
      year: fallbackYear,
    );
  }

  /// Opens the matching source for [unit]. Returns false only when no match is
  /// available yet; callers must not substitute a local file.
  Future<bool> _playMatchedSource(
    int unit,
    CatalogueEntry target, {
    int? season,
  }) async {
    if (_sourceOpening) return true;
    setState(() => _sourceOpening = true);
    try {
      final PlayerEpisodePlayback? playback =
          await _loadEpisodePlayback(unit, target, season: season);
      if (!mounted) return true;
      if (playback == null) {
        _snack('Could not resolve a playable link for this episode.');
        return true;
      }
      final ExtensionMedia? media = _autoResolve?.state.match?.media;
      final int current = media == null
          ? unit
          : (_playerEpisodeNumber(media, unit, season: season) ?? unit);
      final List<PlayerEpisode> resolvedEpisodes = media == null
          ? const <PlayerEpisode>[]
          : _playerEpisodes(media, target, season: season);
      // The player's Videos panel must stay reachable for single videos too
      // (movies, or packs without a parsed episode list): fall back to a row
      // for the video that is playing right now.
      final List<PlayerEpisode> episodes = resolvedEpisodes.isNotEmpty
          ? resolvedEpisodes
          : <PlayerEpisode>[
              PlayerEpisode(
                number: current,
                name: playback.title,
                posterUrl: target.title.posterUrl,
              ),
            ];
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 's31Player'),
          builder: (_) => LocalVideoPlayerScreen(
            entry: target,
            title: playback.title,
            sources: playback.sources,
            initialSourceIndex: playback.initialSourceIndex,
            subtitles: playback.subtitles,
            episodes: episodes,
            currentEpisode: current,
            onLoadEpisode: (int nextUnit) => _loadEpisodePlayback(
              nextUnit,
              target,
              season: season,
            ),
          ),
        ),
      );
      return true;
    } catch (error) {
      if (mounted) {
        final SourceAutoMatch? match = _autoResolve?.state.match;
        _snack(
          'Could not open ${match?.source.name ?? 'the source'}: '
          '${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
      return true;
    } finally {
      if (mounted) setState(() => _sourceOpening = false);
    }
  }

  /// Resolves one episode into the player's source model. The player calls this
  /// again from its episode panel, so the whole link ladder and subtitle list
  /// arrive in one result and playback swaps in place.
  Future<PlayerEpisodePlayback?> _loadEpisodePlayback(
    int unit,
    CatalogueEntry target, {
    int? season,
  }) async {
    final SourceAutoMatch? match = _autoResolve?.state.match;
    final ExtensionMedia? media = match?.media;
    if (match == null || media == null) return null;
    if (kDebugMode || kProfileMode) {
      debugPrint(
        'MOVEXA_SEASON unit=$unit season=${season ?? '-'} '
        'match=${media.name} '
        'episodes=${media.episodes.map(
          (ExtensionEpisode episode) =>
              '${episode.season ?? '-'}:${episode.episode ?? '-'}',
        ).join(',')}',
      );
    }
    if (season != null &&
        media.episodes.isNotEmpty &&
        (seasonEpisodes(media, season)?.isEmpty ?? false)) {
      throw StateError('this source pack has no Season $season episodes.');
    }
    final ExtensionEpisode? episode = _episodeFor(media, unit, season: season);
    if (episode == null) return null;
    final String provider =
        await (_autoResolve?.resolver.ensureReady(match.source) ??
            Future<String>.value(match.provider));
    if (provider.isEmpty) return null;
    final ExtensionLinks links = await SourceHost.links(
      provider: provider,
      data: episode.data,
    );
    if (!mounted) return null;
    final List<ExtensionLink> honest =
        await StreamQualityProbe.relabel(links.links);
    if (!mounted) return null;
    if (kDebugMode || kProfileMode) {
      // Signed stream URLs must never reach a release log.
      for (final ExtensionLink link in honest) {
        debugPrint(
          'MOVEXA_LINK q=${link.quality ?? '?'} dash=${link.isDash} '
          'hls=${link.isM3u8} url=${link.url}',
        );
      }
    }
    SourceLibrary(AppSettingsScope.of(context)).capabilities.recordLinks(
          match.source,
          honest,
          links.subtitles,
          titleId: target.title.id,
        );
    final List<ExtensionLink> playable = <ExtensionLink>[
      for (final ExtensionLink link in honest)
        if (link.isPlayable) link,
    ];
    if (playable.isEmpty) return null;
    final List<PlaybackSource> sources = playbackSourcesFromLinks(playable);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final String quality = PlayerSettings.defaultQuality(settings);
    // The audio pill stores the viewer's explicit choice for this title.
    // `Original` is a real choice, so it must not fall back to the app-wide
    // default dub preference on the next episode.
    final String pinnedLanguage =
        settings.getPref<String>('detail.audio.${target.title.id}', '').trim();
    final String audio = pinnedLanguage.isNotEmpty
        ? pinnedLanguage
        : PlayerSettings.defaultAudio(settings);
    final String? audioFilter =
        audio.isEmpty || audio == 'Auto' || audio == 'Original' ? null : audio;
    final int initial = PlaybackSource.bestMatchIndex(
      sources,
      quality: quality == 'Auto' ? null : quality,
      audio: audioFilter,
    );
    final String seasonPrefix = season == null ? '' : 'S$season · ';
    final String title = season == null && media.episodes.length == 1
        ? media.name
        : '$seasonPrefix${episode.name} · ${media.name}';
    return PlayerEpisodePlayback(
      title: title,
      sources: sources,
      subtitles: playbackSubtitlesFromLinks(links.subtitles),
      initialSourceIndex: initial < 0 ? 0 : initial,
    );
  }

  List<PlayerEpisode> _playerEpisodes(
    ExtensionMedia media,
    CatalogueEntry target, {
    int? season,
  }) {
    final List<ExtensionEpisode> episodes =
        seasonEpisodes(media, season) ?? media.episodes;
    return <PlayerEpisode>[
      for (int index = 0; index < episodes.length; index++)
        PlayerEpisode(
          number: episodes[index].episode ?? index + 1,
          name: episodes[index].name,
          description: episodes[index].description,
          posterUrl: episodes[index].posterUrl ??
              media.posterUrl ??
              target.title.posterUrl,
        ),
    ];
  }

  int? _playerEpisodeNumber(ExtensionMedia media, int unit, {int? season}) {
    final ExtensionEpisode? episode =
        _episodeFor(media, unit, season: season);
    if (episode == null) return null;
    final List<ExtensionEpisode> episodes =
        seasonEpisodes(media, season) ?? media.episodes;
    final int index = episodes.indexOf(episode);
    return episode.episode ?? (index >= 0 ? index + 1 : unit);
  }

  ExtensionEpisode? _episodeFor(
    ExtensionMedia media,
    int unit, {
    int? season,
  }) {
    final List<ExtensionEpisode> episodes =
        seasonEpisodes(media, season) ?? media.episodes;
    if (season == null) {
      // A Season 0 special can share Episode 1 with the regular premiere.
      // Prefer the regular episode when the pack does not name a season.
      for (final ExtensionEpisode episode in episodes) {
        if (episode.episode == unit && episode.season != 0) return episode;
      }
    }
    for (final ExtensionEpisode episode in episodes) {
      if (episode.episode == unit) return episode;
    }
    if (unit >= 1 && unit <= episodes.length) {
      return episodes[unit - 1];
    }
    return episodes.length == 1 ? episodes.first : null;
  }

  int _resumeUnit(ProgressEntry? progress) {
    final RegExpMatch? match =
        RegExp(r'(\d+)\s*$').firstMatch(progress?.unit ?? '');
    return int.tryParse(match?.group(1) ?? '') ?? 1;
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final double progress =
        (_scroll.offset / AppSizes.detailHeroHeight).clamp(0.0, 1.0);
    final bool visible = _scroll.offset < AppSizes.detailHeroHeight * 0.85;
    if (progress == _heroParallax && visible == _heroVisible) return;
    setState(() {
      _heroParallax = progress;
      _heroVisible = visible;
    });
  }

  @override
  void dispose() {
    _autoResolveDelay?.cancel();
    _autoResolve
      ?..removeListener(_onAutoResolveChanged)
      ..dispose();
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  CatalogueEntry get entry => _liveEntry ?? widget.entry;
  ContentType get type => entry.contentType;
  bool get isReading => type.isReading;

  /// Persists a local snapshot of this provider/source-backed title before the
  /// viewer saves, plays or reads it, so My List, History and Continue rows can
  /// resolve it after a restart without any seeded demo rows.
  void _rememberTitle() {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    settings?.rememberTitle(entry.id, entry.contentType, entry.title.toJson());
  }

  /// The source shelf Auto Resolve searches for this title.
  SourceKind get _resolveKind => switch (type) {
        ContentType.manga => SourceKind.manga,
        ContentType.novel => SourceKind.novel,
        _ => SourceKind.streaming,
      };

  List<String> get _tabs => <String>[
        isReading ? 'Chapters' : (isMovie ? 'Movie' : 'Episodes'),
        'Comments',
        'Cast',
        'Relations',
        'Details',
      ];

  bool get isMovie {
    final TmdbTitleDetails? tmdb = _bundle?.tmdb;
    if (tmdb != null) return tmdb.isMovie;
    return entry.title.format == 'Movie';
  }

  Future<void> _toggleList() async {
    final bool changed = await showSaveToListSheet(context, entry);
    if (!mounted || !changed) return;
    setState(() {});
  }

  void _openPrimary() {
    _rememberTitle();
    final ProgressEntry? resume = widget.resumeProgress;
    if (type == ContentType.manga) {
      final SourceAutoResolveController? controller = _autoResolve;
      // Read is an explicit request for real chapters, so it may start a
      // sweep even if the page's opening sweep found no runnable source.
      // Installed sources can arrive while this page is still mounted.
      if (controller != null && controller.state.match == null) {
        unawaited(_openMangaAfterResolve(controller, resume));
        return;
      }
      _openMangaReader(controller?.state.match, resume);
      return;
    }
    if (type == ContentType.novel) {
      final SourceAutoResolveController? controller = _autoResolve;
      // Like manga, Read is an explicit request for real chapters and may wait
      // for the on-open sweep instead of silently opening sample text.
      if (controller != null && controller.state.match == null) {
        unawaited(_openNovelAfterResolve(controller, resume));
        return;
      }
      _openNovelReader(controller?.state.match, resume);
      return;
    }
    _requestPlay(_resumeUnit(resume), entry, season: _anilistSeason);
  }

  /// The franchise season this AniList page shows, when its title or relations
  /// spell one. TMDB series pass the season chip's number from the episode tab
  /// instead, so this only matters for the hero Play button.
  int? get _anilistSeason {
    final AniListMedia? media = _bundle?.media;
    if (media == null || _bundle?.tmdb != null) return null;
    return anilistSeasonNumber(
      title: media.title,
      relations: _bundle?.relations ?? const <AniListRelation>[],
    );
  }

  /// Read is a reading action, so it may wait for the on-open sweep instead of
  /// silently opening the sample pages while a source match is still coming.
  Future<void> _openMangaAfterResolve(
    SourceAutoResolveController controller,
    ProgressEntry? resume,
  ) async {
    if (_sourceOpening) return;
    setState(() => _sourceOpening = true);
    _snack('Searching installed sources for this manga…');
    try {
      await controller.run();
    } finally {
      if (mounted) setState(() => _sourceOpening = false);
    }
    if (!mounted) return;
    final SourceAutoMatch? match = controller.state.match;
    if (match == null) {
      _snack(
        controller.state.candidates == 0
            ? 'No runnable manga source is installed. Opening the sample reader.'
            : 'No installed manga source matched. Opening the sample reader.',
      );
    }
    _openMangaReader(match, resume);
  }

  void _openMangaReader(SourceAutoMatch? match, ProgressEntry? resume) {
    _rememberTitle();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's34MangaReader'),
        builder: (_) => MangaReaderScreen(
          entry: entry,
          chapter: resume?.chapter ?? 1,
          initialPage: resume?.page ?? 0,
          sourceMatch: match,
        ),
      ),
    );
  }

  /// Novel counterpart of [_openMangaAfterResolve]. Waits for the sweep so a
  /// matched LNReader/Mangayomi source can supply real chapter text.
  Future<void> _openNovelAfterResolve(
    SourceAutoResolveController controller,
    ProgressEntry? resume,
  ) async {
    if (_sourceOpening) return;
    setState(() => _sourceOpening = true);
    _snack('Searching installed sources for this novel…');
    try {
      await controller.run();
    } finally {
      if (mounted) setState(() => _sourceOpening = false);
    }
    if (!mounted) return;
    final SourceAutoMatch? match = controller.state.match;
    if (match == null) {
      _snack(
        controller.state.candidates == 0
            ? 'No runnable novel source is installed. Opening the sample reader.'
            : 'No installed novel source matched. Opening the sample reader.',
      );
    }
    _openNovelReader(match, resume);
  }

  void _openNovelReader(SourceAutoMatch? match, ProgressEntry? resume) {
    _rememberTitle();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's35NovelReader'),
        builder: (_) => NovelReaderScreen(
          entry: entry,
          chapter: resume?.chapter ?? 1,
          sourceMatch: match,
        ),
      ),
    );
  }

  void _openDownload() => _downloadUnit();

  void _downloadUnit([int? unit, int? season]) {
    _rememberTitle();
    if (isReading) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChapterDownloadsScreen(entry: entry),
        ),
      );
      return;
    }
    if (_autoResolve == null) {
      _snack('Source resolution is unavailable, so downloads cannot start.');
      return;
    }
    unawaited(
      showTitleDownloadSheet(
        context,
        title: entry.title.title,
        controller: _autoResolve!,
        initialEpisode: unit,
        initialSeason: season,
        contentType: entry.contentType,
        posterUrl: entry.title.posterUrl,
        titleId: entry.title.id,
        languages: _detailAudioLanguages(
          entry.title,
          entry.contentType,
          AppSettingsScope.maybeRead(context),
        ),
      ),
    );
  }

  Future<void> _toggleNotify() async {
    final bool next = await TitleAlertStore.instance.toggle(entry.id);
    if (!mounted) return;
    setState(() => _notifyOn = next);
    _snack(
      next
          ? 'Airing alert enabled for ${entry.title.title}.'
          : 'Airing alert disabled.',
    );
  }

  Future<void> _openWeb() async {
    String? value = _bundle?.media.siteUrl?.trim();
    if (value == null || value.isEmpty) {
      value = _bundle?.tmdb?.homepage?.trim();
    }
    final Uri? uri =
        (value == null || value.isEmpty) ? null : Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      _snack('No external page is listed for this title.');
      return;
    }
    final bool opened =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) _snack('Could not open ${uri.host}.');
  }

  void _openTrailer() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrailerScreen(entry: entry),
      ),
    );
  }

  Future<void> _share() async {
    final String link = 'movexa://title/${entry.id}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    _snack('Local share link copied: $link');
  }

  void _snack(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    if (settings.profileKidsMode && entry.title.adultRated) {
      return AppPageScaffold(
        key: const ValueKey<String>('detail-kids-blocked'),
        title: entry.title.title,
        body: const AppEmptyView(
          icon: Icons.lock_outline_rounded,
          title: 'Not available in Kids Mode',
          message: 'Turn off Kids Mode in Edit profile to see this title.',
        ),
      );
    }
    if (!settings.showsAdultContent && entry.title.adultRated) {
      return AppPageScaffold(
        key: const ValueKey<String>('detail-adult-blocked'),
        title: entry.title.title,
        body: const AppEmptyView(
          icon: Icons.lock_outline_rounded,
          title: 'Not available with Adult Mode off',
          message: 'Turn on Adult Mode in Edit profile to see this title.',
        ),
      );
    }
    final bool saved = settings.isSaved(entry.id);
    final LikeService likes = widget.likeService ?? createLikeService(settings);
    final List<String> savedLabels = <String>[
      for (final LibraryStatus value in settings.statusesFor(entry.id))
        value.label,
      for (final String id in settings.customListIdsFor(entry.id))
        if (settings.customList(id) != null) settings.customList(id)!.name,
    ];

    return Scaffold(
      key: const ValueKey<String>('detail-screen'),
      backgroundColor: palette.bg,
      body: CustomScrollView(
        controller: _scroll,
        slivers: <Widget>[
          SliverAppBar(
            pinned: false,
            stretch: true,
            expandedHeight: AppSizes.detailHeroHeight,
            backgroundColor: palette.bg,
            surfaceTintColor: AppColors.transparent,
            leading: IconButton(
              key: const ValueKey<String>('app-page-back'),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('detail-share-top'),
                tooltip: 'Share',
                onPressed: _share,
                icon: const Icon(Icons.ios_share_rounded),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: TitleHeroTrailer(
                entry: entry,
                heroTag: widget.heroTag,
                heroVisible: _heroVisible,
                parallax: _heroParallax,
                onFullscreen: _openTrailer,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x4,
                AppSpacing.pageInset,
                AppSpacing.x2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _DetailTitleArt(
                    key: const ValueKey<String>('detail-title-art'),
                    mediaTitle: entry.title,
                    type: type,
                    logoUrl: _titleLogo,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Wrap(
                    spacing: AppSpacing.x2,
                    runSpacing: AppSpacing.x2,
                    children: <Widget>[
                      MetaPill(label: type.label, color: palette.accent),
                      if (entry.title.rating > 0)
                        MetaPill(
                          label: entry.title.ratingLabel,
                          icon: Icons.star_rounded,
                          color: AppColors.rating,
                        ),
                      for (final String genre in entry.title.genres)
                        MetaPill(label: genre),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  FilledButton.icon(
                    key: const ValueKey<String>('detail-primary'),
                    onPressed: (_playWhenResolved || _sourceOpening)
                        ? null
                        : _openPrimary,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      textStyle: AppText.button.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    icon: (_playWhenResolved || _sourceOpening)
                        ? const SizedBox(
                            width: AppSizes.iconMedium,
                            height: AppSizes.iconMedium,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isReading
                                ? Icons.menu_book_rounded
                                : Icons.play_arrow_rounded,
                            size: 24,
                          ),
                    label: Text(
                      (_playWhenResolved || _sourceOpening)
                          ? 'Searching…'
                          : widget.resumeProgress != null
                              ? (isReading ? 'Continue reading' : 'Resume')
                              : (isReading ? 'Read' : 'Play'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  FilledButton.icon(
                    key: const ValueKey<String>('detail-download'),
                    onPressed: _openDownload,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: palette.surface2,
                      foregroundColor: palette.textPrimary,
                      textStyle: AppText.button.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    icon: const Icon(Icons.download_rounded, size: 24),
                    label: const Text('Download'),
                  ),
                  if (widget.resumeProgress != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'Saved position: ${widget.resumeProgress!.unit} · '
                      '${(widget.resumeProgress!.percent * 100).round()}%',
                      style: AppText.caption.copyWith(color: palette.accent),
                    ),
                  ],
                  if (_autoResolve != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.x3),
                    AnimatedBuilder(
                      animation: _autoResolve!,
                      builder: (BuildContext context, Widget? child) {
                        final SourceAutoResolveState state =
                            _autoResolve!.state;
                        return SourceMatchLine(
                          kind: _resolveKind,
                          state: state,
                          pinnedSource: _pinnedSource,
                          sourceTag: _sourceTagFor(
                            _pinnedSource ?? state.match?.source,
                          ),
                          onPickSource: _pickSource,
                          onRetry: () => unawaited(_autoResolve!.run()),
                          onWrongTitle: _openWrongTitle,
                          onMenu: (SourceMenuAction action) =>
                              unawaited(_openSourceMenu(action)),
                          onCancel: _autoResolve!.cancel,
                        );
                      },
                    ),
                  ],
                  if (entry.title.synopsis.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.x3),
                    Text(
                      entry.title.synopsis,
                      maxLines: _synopsisExpanded ? null : 3,
                      overflow: _synopsisExpanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: AppText.body.copyWith(height: 1.5),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        key: const ValueKey<String>('detail-synopsis-more'),
                        borderRadius: BorderRadius.circular(AppRadius.small),
                        onTap: () => setState(
                          () => _synopsisExpanded = !_synopsisExpanded,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            _synopsisExpanded ? 'Show less' : '...more',
                            style: AppText.caption.copyWith(
                              color: palette.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x2),
                  _Actions(
                    saved: saved,
                    notifyOn: _notifyOn,
                    onList: _toggleList,
                    onNotify: _toggleNotify,
                    onShare: _share,
                    onWeb: _openWeb,
                    likeButton: _LikeButton(
                      titleId: entry.id,
                      service: likes,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: AppSizes.iconSmall,
                        color: palette.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.x2),
                      Expanded(
                        child: Text(
                          NetworkAllowlist.isAniListId(entry.id)
                              ? 'Metadata provided by AniList. Viewing and '
                                  'reading progress stays on this device.'
                              : NetworkAllowlist.isTmdbId(entry.id)
                                  ? 'Metadata provided by TMDB. Viewing '
                                      'progress stays on this device.'
                                  : 'Local metadata only. Viewing and reading '
                                      'progress stays on this device.',
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (savedLabels.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'Saved to My List · ${savedLabels.join(', ')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: palette.accent),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x4),
                  _TabBar(
                    labels: _tabs,
                    selected: _tab,
                    onSelected: (int value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  if (_bundleLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.x2),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (_bundleFailed) ...<Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.cloud_off_outlined,
                          size: AppSizes.iconSmall,
                          color: palette.textTertiary,
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        Expanded(
                          child: Text(
                            'Live metadata is unavailable. Showing the last '
                            'cached catalogue copy.',
                            style: AppText.caption.copyWith(
                              color: palette.textTertiary,
                            ),
                          ),
                        ),
                        TextButton(
                          key: const ValueKey<String>('detail-metadata-retry'),
                          onPressed: _loadBundle,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ],
                  _TabBody(
                    tab: _tab,
                    entry: entry,
                    bundle: _bundle,
                    progress: widget.resumeProgress,
                    onRelated: (CatalogueEntry related) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => TitleDetailScreen(entry: related),
                        ),
                      );
                    },
                    seasonLoader: widget.seasonLoader,
                    franchiseLoader: widget.franchiseLoader,
                    onPlayMatched: _requestPlayFromList,
                    onDownloadUnit: _downloadUnit,
                    readerMatch: _autoResolve?.state.match,
                  ),
                  const SizedBox(height: AppSpacing.x6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.saved,
    required this.notifyOn,
    required this.onList,
    required this.onNotify,
    required this.onShare,
    required this.onWeb,
    required this.likeButton,
  });

  final bool saved;
  final bool notifyOn;
  final VoidCallback onList;
  final VoidCallback onNotify;
  final VoidCallback onShare;
  final VoidCallback onWeb;
  final Widget likeButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: Center(child: likeButton)),
        Expanded(
          child: Center(
            child: _ActionButton(
              keyName: 'detail-notify',
              icon: notifyOn
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              label: notifyOn ? 'Notified' : 'Notify',
              active: notifyOn,
              onTap: onNotify,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: _ActionButton(
              keyName: 'detail-list',
              icon: saved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              label: saved ? 'Saved' : 'My List',
              active: saved,
              onTap: onList,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: _ActionButton(
              keyName: 'detail-share',
              icon: Icons.ios_share_rounded,
              label: 'Share',
              onTap: onShare,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: _ActionButton(
              keyName: 'detail-web',
              icon: Icons.public_rounded,
              label: 'Web',
              onTap: onWeb,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.keyName,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String keyName;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Tooltip(
      message: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Material(
            color: active
                ? palette.accent.withValues(alpha: 0.16)
                : palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: InkWell(
              key: ValueKey<String>(keyName),
              borderRadius: BorderRadius.circular(AppRadius.button),
              onTap: onTap,
              child: SizedBox(
                width: 52,
                height: 40,
                child: Icon(
                  icon,
                  size: 21,
                  color: active ? palette.accent : palette.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? palette.accent : palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LikeButton extends StatefulWidget {
  const _LikeButton({required this.titleId, required this.service});

  final String titleId;
  final LikeService service;

  @override
  State<_LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<_LikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppDurations.normal,
  );
  late final Animation<double> _scale = TweenSequence<double>(
    <TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 1.3)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.3, end: 0.92)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.92, end: 1)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
    ],
  ).animate(_pop);

  bool _initialized = false;
  bool _liked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _liked = widget.service.isLiked(widget.titleId);
    _initialized = true;
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _toggle() {
    final bool next = widget.service.toggle(widget.titleId);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings == null || !settings.motionDisabled) {
      _pop.forward(from: 0);
    }
    AppHaptics.light(context);
    setState(() => _liked = next);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int? count = widget.service.likeCount(widget.titleId);
    return Tooltip(
      message: _liked ? 'Liked' : 'Like',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Material(
            color: _liked
                ? palette.accent.withValues(alpha: 0.16)
                : palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: InkWell(
              key: const ValueKey<String>('detail-like'),
              borderRadius: BorderRadius.circular(AppRadius.button),
              onTap: _toggle,
              child: SizedBox(
                width: 52,
                height: 40,
                child: ScaleTransition(
                  scale: _scale,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Icon(
                        _liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 21,
                        color: _liked ? palette.accent : palette.textSecondary,
                      ),
                      if (count != null)
                        Positioned(
                          right: 5,
                          bottom: 1,
                          child: Text(
                            _compactCount(count),
                            style: AppText.caption.copyWith(
                              color: _liked
                                  ? palette.accent
                                  : palette.textTertiary,
                              fontSize: 9,
                              height: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _liked ? 'Liked' : 'Like',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _liked ? palette.accent : palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _compactCount(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}m';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return '$value';
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.x2),
        itemBuilder: (BuildContext context, int index) {
          final bool active = index == selected;
          return InkWell(
            key: ValueKey<String>('detail-tab-$index'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => onSelected(index),
            child: AnimatedContainer(
              duration: AppDurations.fast,
              curve: Curves.easeOut,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: active
                    ? palette.accent.withValues(alpha: 0.16)
                    : palette.surface2,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labels[index],
                style: AppText.tabLabel.copyWith(
                  color: active ? palette.accent : palette.textSecondary,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Opens one episode of the detail page's title. [season] disambiguates
/// provider packs that hold several seasons under one entry.
typedef DetailPlayUnit = Future<bool> Function(
  int unit,
  CatalogueEntry entry, {
  int? season,
});

class _TabBody extends StatelessWidget {
  const _TabBody({
    required this.tab,
    required this.entry,
    required this.bundle,
    required this.progress,
    required this.onRelated,
    this.seasonLoader,
    this.franchiseLoader,
    this.onPlayMatched,
    this.onDownloadUnit,
    this.readerMatch,
  });

  final int tab;
  final CatalogueEntry entry;
  final TitleMetadataBundle? bundle;
  final ProgressEntry? progress;
  final ValueChanged<CatalogueEntry> onRelated;
  final Future<TmdbSeasonDetails?> Function(String id, int seasonNumber)?
      seasonLoader;
  final Future<TitleMetadataBundle?> Function(String id)? franchiseLoader;

  /// Returns true when Auto Resolve opened the title from an installed source.
  final DetailPlayUnit? onPlayMatched;
  final void Function(int unit, int? season)? onDownloadUnit;
  final SourceAutoMatch? readerMatch;

  @override
  Widget build(BuildContext context) {
    switch (tab) {
      case 0:
        return _Episodes(
          entry: entry,
          bundle: bundle,
          progress: progress,
          onRelated: onRelated,
          seasonLoader: seasonLoader,
          franchiseLoader: franchiseLoader,
          onPlayMatched: onPlayMatched,
          onDownloadUnit: onDownloadUnit,
          readerMatch: readerMatch,
        );
      case 1:
        return CommentsSection(titleId: entry.id);
      case 2:
        return _Cast(bundle: bundle);
      case 3:
        return _Relations(
          bundle: bundle,
          onRelated: onRelated,
        );
      default:
        return _Details(entry: entry, bundle: bundle);
    }
  }
}

CatalogueEntry _entryForAniList(AniListMedia media) {
  final ContentType type = contentTypeForAniListMedia(media);
  return CatalogueEntry(
    contentType: type,
    title: mapAniListMedia(media, contentType: type),
  );
}

String _relationLabel(String value) {
  switch (value) {
    case 'PREQUEL':
      return 'Prequel';
    case 'SEQUEL':
      return 'Sequel';
    case 'PARENT':
      return 'Parent story';
    case 'SIDE_STORY':
      return 'Side story';
    case 'SPIN_OFF':
      return 'Spin-off';
    case 'ALTERNATIVE':
      return 'Alternative';
    case 'ADAPTATION':
      return 'Adaptation';
    case 'CHARACTER':
      return 'Character';
    case 'SUMMARY':
      return 'Summary';
    case 'OTHER':
      return 'Related';
    default:
      return value.replaceAll('_', ' ').toLowerCase();
  }
}

String _humanRole(String value) {
  switch (value) {
    case 'MAIN':
      return 'Main';
    case 'SUPPORTING':
      return 'Supporting';
    case 'BACKGROUND':
      return 'Background';
    default:
      return value.replaceAll('_', ' ').toLowerCase();
  }
}

/// Every audio/translation language this title is actually known to carry,
/// including its original audio and what installed sources returned for it.
/// Shared by the episode header and the TMDB season/movie pages so one
/// detector feeds every picker.
List<String> _detailAudioLanguages(
  MediaTitle title,
  ContentType type,
  AppSettingsController? settings,
) {
  final Set<String> values = <String>{
    ...title.dubLanguages,
    ...title.subtitleLanguages,
    ...title.translationLanguages,
  };
  final String original = originalAudioLanguageFor(title, type);
  if (original.isNotEmpty) values.add(original);
  if (settings != null) {
    final SourceCapabilityStore store = SourceCapabilityStore(settings);
    // Match observations recorded by metadata id and by the extension title a
    // source browse returned for the same show.
    values
      ..addAll(store.audioForTitle(title.id))
      ..addAll(store.audioForTitle(title.title))
      ..addAll(SourceLanguageIndex(settings).languagesFor(title, type));
  }
  // Metadata and source observations differ in case ("Hindi" vs "hindi");
  // keep one display spelling per language.
  final Map<String, String> unique = <String, String>{};
  for (final String value in values) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) continue;
    unique.putIfAbsent(
      trimmed.toLowerCase(),
      () => _displayLanguageName(trimmed),
    );
  }
  final List<String> list = unique.values.toList()
    ..sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
  return list;
}

/// Observations are stored lowercase; the dropdown shows `Hindi`, not `hindi`.
String _displayLanguageName(String value) {
  final String trimmed = value.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

/// The current audio pill state. [localChoice] wins while this page is open;
/// then the title's saved choice; then the content-language setting; finally
/// `Original`, which is a real choice and never falls back to a dub.
({List<String> items, String value}) _detailAudioChoice({
  required MediaTitle title,
  required ContentType type,
  required AppSettingsController? settings,
  String? localChoice,
}) {
  final List<String> languages = _detailAudioLanguages(title, type, settings);
  final List<String> items = <String>['Original', ...languages];
  final String saved =
      (settings?.getPref<String>('detail.audio.${title.id}', '') ?? '').trim();
  final String? settingsLanguage = settings?.contentLanguage;

  String? match(String? value) {
    if (value == null) return null;
    final String needle = value.trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final String item in items) {
      if (item.toLowerCase() == needle) return item;
    }
    return null;
  }

  final String value = match(localChoice) ??
      match(saved) ??
      match(settingsLanguage) ??
      'Original';
  return (items: items, value: value);
}

/// Compact dropdown used for the Audio and Seasons pickers
/// above the episode list. The label sits above a rounded surface pill so
/// both controls line up on one row.
class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T value) display;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppText.overline),
        const SizedBox(height: 4),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
          decoration: BoxDecoration(
            color: palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: palette.surface,
              style: AppText.caption.copyWith(color: palette.textPrimary),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: palette.textSecondary,
              ),
              items: <DropdownMenuItem<T>>[
                for (final T item in items)
                  DropdownMenuItem<T>(
                    value: item,
                    child: Text(
                      display(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _Episodes extends StatefulWidget {
  const _Episodes({
    required this.entry,
    required this.bundle,
    required this.progress,
    required this.onRelated,
    this.seasonLoader,
    this.franchiseLoader,
    this.onPlayMatched,
    this.onDownloadUnit,
    this.readerMatch,
  });

  final CatalogueEntry entry;
  final TitleMetadataBundle? bundle;
  final ProgressEntry? progress;
  final ValueChanged<CatalogueEntry> onRelated;
  final Future<TmdbSeasonDetails?> Function(String id, int seasonNumber)?
      seasonLoader;
  final Future<TitleMetadataBundle?> Function(String id)? franchiseLoader;
  final DetailPlayUnit? onPlayMatched;
  final void Function(int unit, int? season)? onDownloadUnit;
  final SourceAutoMatch? readerMatch;

  @override
  State<_Episodes> createState() => _EpisodesState();
}

class _EpisodesState extends State<_Episodes> {
  static const int _pageSize = 12;
  int _visible = _pageSize;
  String? _language;
  String _sessionId = 'current';
  bool _ascending = true;
  int? _expanded;

  TmdbSeasonDetails? _tmdbSeason;
  int? _tmdbSeasonNumber;
  bool _tmdbSeasonLoading = false;
  bool _tmdbSeasonFailed = false;

  int _franchiseGeneration = 0;
  int _franchiseLoads = 0;
  String _franchiseKey = '';
  final Map<int, List<AniListRelation>> _franchiseKnown =
      <int, List<AniListRelation>>{};

  @override
  void initState() {
    super.initState();
    DownloadService.instance.addListener(_onDownloadsChanged);
    unawaited(DownloadService.instance.load());
    _syncFranchiseDiscovery();
    final TmdbTitleDetails? tmdb = widget.bundle?.tmdb;
    if (tmdb == null || tmdb.isMovie || tmdb.seasons.isEmpty) return;
    final List<TmdbSeasonSummary> seasons = tmdb.seasons
        .where((TmdbSeasonSummary season) => (season.episodeCount ?? 1) > 0)
        .toList(growable: false);
    if (seasons.isEmpty) return;
    final TmdbSeasonSummary first = seasons.firstWhere(
      (TmdbSeasonSummary season) => season.seasonNumber == 1,
      orElse: () => seasons.first,
    );
    _tmdbSeasonNumber = first.seasonNumber;
    _loadTmdbSeason(first.seasonNumber);
  }

  @override
  void didUpdateWidget(_Episodes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entry.id != oldWidget.entry.id) {
      _language = null;
      _sessionId = 'current';
    }
    if (widget.entry.id != oldWidget.entry.id ||
        !identical(widget.bundle, oldWidget.bundle)) {
      _syncFranchiseDiscovery();
    }
    // CR-75: when the page was opened from a sparse list entry, the details
    // bundle arrives after this tab was built. Start the first season then,
    // without waiting for the user to reselect the tab.
    final TmdbTitleDetails? tmdb = widget.bundle?.tmdb;
    if (tmdb == null || tmdb.isMovie) return;
    if (widget.entry.id != oldWidget.entry.id) {
      _tmdbSeason = null;
      _tmdbSeasonNumber = null;
      _tmdbSeasonLoading = false;
      _tmdbSeasonFailed = false;
    }
    if (_tmdbSeasonNumber != null) return;
    final List<TmdbSeasonSummary> seasons = tmdb.seasons
        .where((TmdbSeasonSummary season) => (season.episodeCount ?? 1) > 0)
        .toList(growable: false);
    if (seasons.isEmpty) return;
    final TmdbSeasonSummary first = seasons.firstWhere(
      (TmdbSeasonSummary season) => season.seasonNumber == 1,
      orElse: () => seasons.first,
    );
    _loadTmdbSeason(first.seasonNumber);
  }

  void _onDownloadsChanged() {
    if (mounted) setState(() {});
  }

  /// Unit numbers that already have a completed download for this title.
  Set<int> get _downloadedUnits {
    final Set<int> units = <int>{};
    for (final DownloadTask task in DownloadService.instance.tasks) {
      if (task.status != DownloadStatus.completed) continue;
      if (task.titleKey != widget.entry.title.title) continue;
      final int? unit = _unitForTask(task);
      if (unit != null) units.add(unit);
    }
    return units;
  }

  /// The saved episode line of [task], e.g. `Episode 3` or `Chapter 12`.
  static int? _unitForTask(DownloadTask task) {
    final String label =
        task.episodeKey.trim().isEmpty ? task.name : task.episodeKey.trim();
    final RegExpMatch? match = RegExp(
          r'(?:Episode|Chapter|EP|E)\s*(\d+)',
          caseSensitive: false,
        ).firstMatch(label) ??
        RegExp(r'^\s*(\d+)\b').firstMatch(label) ??
        RegExp(r'(\d+)\s*$').firstMatch(label);
    return int.tryParse(match?.group(1) ?? '');
  }

  DownloadTask? _completedDownloadFor(CatalogueEntry entry, int unit) {
    for (final DownloadTask task in DownloadService.instance.tasks) {
      if (task.status != DownloadStatus.completed) continue;
      final String? path = task.filePath;
      if (path == null || path.isEmpty) continue;
      if (task.titleKey != entry.title.title) continue;
      if (_unitForTask(task) == unit) return task;
    }
    return null;
  }

  /// Season the currently listed episodes belong to. TMDB follows the season
  /// chip; AniList derives the franchise season from the title and relations.
  /// Providers pack several seasons into one source entry, so playback must
  /// carry this number to pick the matching episode instead of the first
  /// episode that happens to share the number in season 1.
  int? get _playSeason {
    final TmdbTitleDetails? tmdb = widget.bundle?.tmdb;
    if (tmdb != null) return tmdb.isMovie ? null : _tmdbSeasonNumber;
    final AniListMedia? media = widget.bundle?.media;
    if (media == null) return null;
    return anilistSeasonNumber(
      title: media.title,
      relations: widget.bundle?.relations ?? const <AniListRelation>[],
    );
  }

  @override
  void dispose() {
    _franchiseGeneration++;
    DownloadService.instance.removeListener(_onDownloadsChanged);
    super.dispose();
  }

  /// Builds the season-name pill chain for AniList titles. Direct series
  /// prequels/sequels come from the current bundle; when online, the related
  /// entries' own relations are loaded (at most four, cached by the metadata
  /// service) so a sequel's sequel such as Boruto joins Naruto and Shippuden.
  void _syncFranchiseDiscovery() {
    final AniListMedia? current = widget.bundle?.media;
    if (current == null || widget.bundle?.tmdb != null) {
      if (_franchiseKey.isNotEmpty || _franchiseKnown.isNotEmpty) {
        _franchiseGeneration++;
        _franchiseKey = '';
        _franchiseKnown.clear();
        _franchiseLoads = 0;
      }
      return;
    }
    final String key = '${widget.entry.id}|${current.id}|'
        '${widget.bundle?.relations.length ?? 0}';
    if (key == _franchiseKey) return;
    _franchiseGeneration++;
    _franchiseKey = key;
    _franchiseKnown.clear();
    _franchiseLoads = 0;
    final bool canLoad = widget.franchiseLoader != null ||
        MetadataService.instance.online;
    if (!canLoad) return;
    final int generation = _franchiseGeneration;
    unawaited(_discoverFranchise(generation));
  }

  Future<void> _discoverFranchise(int generation) async {
    final AppSettingsController? settings =
        mounted ? AppSettingsScope.maybeRead(context) : null;
    final Future<TitleMetadataBundle?> Function(String id) loader =
        widget.franchiseLoader ??
            (String id) => MetadataService.instance.details(
                  id,
                  kidsMode: settings?.profileKidsMode ?? false,
                  adultMode: settings?.showsAdultContent ?? false,
                );
    while (mounted && generation == _franchiseGeneration) {
      final AniListMedia? current = widget.bundle?.media;
      if (current == null || widget.bundle?.tmdb != null) return;
      final List<AniListMedia> chain = franchiseSeasonChain(
        current: current,
        relations: widget.bundle?.relations ?? const <AniListRelation>[],
        known: _franchiseKnown,
      );
      AniListMedia? next;
      for (final AniListMedia item in chain) {
        if (item.id == current.id) continue;
        if (_franchiseKnown.containsKey(item.id)) continue;
        next = item;
        break;
      }
      if (next == null || _franchiseLoads >= 4 || chain.length >= 8) return;
      _franchiseLoads++;
      TitleMetadataBundle? related;
      try {
        related = await loader('anilist-${next.id}');
      } on Object {
        related = null;
      }
      if (!mounted || generation != _franchiseGeneration) return;
      _franchiseKnown[next.id] =
          related?.relations ?? const <AniListRelation>[];
      setState(() {});
    }
  }

  Future<void> _loadTmdbSeason(int number) async {
    setState(() {
      _tmdbSeasonNumber = number;
      _tmdbSeason = null;
      _tmdbSeasonFailed = false;
      _tmdbSeasonLoading = true;
      _visible = _pageSize;
    });
    final Future<TmdbSeasonDetails?> Function(String, int) loader =
        widget.seasonLoader ?? MetadataService.instance.tmdbSeason;
    final TmdbSeasonDetails? season = await loader(widget.entry.id, number);
    if (!mounted || _tmdbSeasonNumber != number) return;
    setState(() {
      _tmdbSeason = season;
      _tmdbSeasonLoading = false;
      _tmdbSeasonFailed = season == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final TmdbTitleDetails? tmdb = widget.bundle?.tmdb;
    if (tmdb != null) {
      return tmdb.isMovie
          ? _buildTmdbMovie(tmdb, palette)
          : _buildTmdbSeries(tmdb, palette);
    }
    final bool reading = widget.entry.contentType.isReading;
    final String label = reading ? 'Chapter' : 'Episode';
    final List<AniListStreamingEpisode> streaming =
        widget.bundle?.streamingEpisodes ?? const <AniListStreamingEpisode>[];
    final bool derived = streaming.isEmpty;
    // A matched Mihon source knows its real chapters. Prefer them over the
    // AniList estimate so the list, names and reader all agree.
    final List<ExtensionEpisode> sourceChapters = reading
        ? (widget.readerMatch?.media?.episodes ?? const <ExtensionEpisode>[])
        : const <ExtensionEpisode>[];
    final bool fromSource = sourceChapters.isNotEmpty;
    final int count = fromSource
        ? sourceChapters.length
        : (derived ? widget.entry.title.episodes : streaming.length);
    final int? mediaDuration = widget.bundle?.media.duration ??
        (widget.entry.title.durationMinutes > 0
            ? widget.entry.title.durationMinutes
            : null);
    final int? volumes = widget.bundle?.media.volumes;
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final ({List<String> items, String value}) audio = _detailAudioChoice(
      title: widget.entry.title,
      type: widget.entry.contentType,
      settings: settings,
      localChoice: _language,
    );
    final List<String> audioOptions = audio.items;
    final String selectedAudio = audio.value;
    final String? selectedLanguage =
        selectedAudio == 'Original' ? null : selectedAudio;
    final List<AniListRelation> seasons =
        (widget.bundle?.relations ?? const <AniListRelation>[])
            .where(
              (AniListRelation relation) => const <String>{
                'SEQUEL',
                'PREQUEL',
                'SIDE_STORY',
                'ALTERNATIVE',
                'SPIN_OFF',
                'PARENT',
              }.contains(relation.relationType),
            )
            .take(4)
            .toList(growable: false);
    final AniListMedia? media = widget.bundle?.media;
    final List<AniListMedia> franchise = media == null
        ? const <AniListMedia>[]
        : franchiseSeasonChain(
            current: media,
            relations: widget.bundle?.relations ?? const <AniListRelation>[],
            known: _franchiseKnown,
          );
    String? firstUrl(Iterable<String?> values) {
      for (final String? value in values) {
        final String trimmed = value?.trim() ?? '';
        if (trimmed.isNotEmpty) return trimmed;
      }
      return null;
    }

    final String? seriesImage = firstUrl(<String?>[
      widget.bundle?.media.bannerImage,
      widget.bundle?.media.coverImage?.best,
      widget.entry.title.posterUrl,
    ]);
    final String? sourceSeriesImage = firstUrl(<String?>[
      widget.readerMatch?.media?.posterUrl,
      widget.readerMatch?.result.posterUrl,
      widget.bundle?.media.coverImage?.best,
      widget.bundle?.media.bannerImage,
      widget.entry.title.posterUrl,
    ]);

    if (count == 0) {
      return AppEmptyView(
        key: const ValueKey<String>('detail-episodes-empty'),
        icon: Icons.playlist_remove_rounded,
        title: 'No $label data yet',
        message: reading
            ? 'Install a Mihon manga extension in Sources and let Auto '
                'Resolve match this title to load its chapter list.'
            : 'The provider has not supplied a $label count for this title.',
      );
    }

    final List<int> order = <int>[
      for (int index = 0; index < count; index++) index,
    ];
    if (!_ascending) order.setAll(0, order.reversed.toList());
    final int? nextUnwatched = _nextUnwatched(order, label);
    final int shown = _visible.clamp(0, count);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (franchise.length > 1) ...<Widget>[
          SizedBox(
            height: 36,
            child: ListView.separated(
              key: const ValueKey<String>('detail-franchise-pills'),
              scrollDirection: Axis.horizontal,
              itemCount: franchise.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.x2),
              itemBuilder: (BuildContext context, int index) {
                final AniListMedia item = franchise[index];
                final bool active = media != null && item.id == media.id;
                return ChoiceChip(
                  key: ValueKey<String>('detail-franchise-pill-${item.id}'),
                  label: Text(_entryForAniList(item).title.title),
                  selected: active,
                  onSelected: (_) {
                    if (active) return;
                    widget.onRelated(_entryForAniList(item));
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: KeyedSubtree(
                key: const ValueKey<String>('detail-session'),
                child: _MenuPill<String>(
                  key: const ValueKey<String>('detail-seasons'),
                  label: 'Season',
                  value: _sessionId,
                  items: <String>[
                    'current',
                    for (final AniListRelation relation in seasons)
                      relation.media.id.toString(),
                  ],
                  display: (String value) {
                    if (value == 'current') {
                      final int? number = seasonNumberFromTitles(
                        <String?>[
                          widget.bundle?.media.title.english,
                          widget.bundle?.media.title.romaji,
                          widget.bundle?.media.title.native,
                          widget.entry.title.title,
                        ],
                      );
                      return 'Season ${number ?? 1}';
                    }
                    final int index = seasons.indexWhere(
                      (AniListRelation relation) =>
                          relation.media.id.toString() == value,
                    );
                    if (index < 0) return 'Season 2';
                    final AniListRelation relation = seasons[index];
                    final int? number = seasonNumberFromTitles(
                      <String?>[
                        relation.media.title.english,
                        relation.media.title.romaji,
                        relation.media.title.native,
                      ],
                    );
                    return 'Season ${number ?? index + 2}';
                  },
                  onChanged: (String? value) {
                    if (value == null) return;
                    setState(() => _sessionId = value);
                    if (value == 'current') return;
                    for (final AniListRelation relation in seasons) {
                      if (relation.media.id.toString() == value) {
                        widget.onRelated(_entryForAniList(relation.media));
                        return;
                      }
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: _MenuPill<String>(
                key: const ValueKey<String>('detail-language'),
                label: reading ? 'Translation' : 'Language',
                value: selectedAudio,
                items: audioOptions,
                display: (String value) => value,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() => _language = value);
                  // Remember the choice for every episode of this title.
                  // `Original` stays explicit instead of falling back to the
                  // app-wide default dub on the next play.
                  settings?.setPrefString(
                    'detail.audio.${widget.entry.title.id}',
                    value,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                fromSource
                    ? 'Chapters from '
                        '${widget.readerMatch!.source.name}. Tap a chapter to '
                        'read it from the source.'
                    : derived
                        ? 'Numbered from the known $label count (derived).'
                        : 'Official episode listings from AniList. Play opens '
                            'your installed sources.',
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('detail-episodes-sort'),
              tooltip: _ascending ? 'Newest first' : 'Oldest first',
              onPressed: () => setState(() => _ascending = !_ascending),
              icon: Icon(
                _ascending
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: AppSizes.iconSmall,
              ),
            ),
          ],
        ),
        if (nextUnwatched != null && !reading)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey<String>('detail-episodes-next'),
              onPressed: () => _openUnit(
                widget.entry,
                nextUnwatched,
                season: _playSeason,
              ),
              icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
              label: Text('Next unwatched · $label $nextUnwatched'),
            ),
          ),
        if (nextUnwatched == null && !reading && count > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x1),
            child: Text(
              'All $label${count == 1 ? '' : 's'} watched.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
        for (final int index in order.take(shown))
          _UnitCard(
            key: ValueKey<String>('detail-unit-${index + 1}'),
            index: index + 1,
            label: label,
            title: fromSource
                ? sourceChapters[index].name
                : derived
                    ? '$label ${index + 1}'
                    : (streaming[index].title ?? '$label ${index + 1}'),
            subtitle: fromSource
                ? (sourceChapters[index].description ?? '$label ${index + 1}')
                : _subtitleFor(
                    index: index,
                    label: label,
                    derived: derived,
                    reading: reading,
                    streaming: streaming,
                    mediaDuration: mediaDuration,
                    selectedLanguage: selectedLanguage,
                  ),
            imageUrl: fromSource
                ? sourceChapters[index].posterUrl
                : (derived ? seriesImage : streaming[index].thumbnail),
            fallbackImageUrl: fromSource
                ? sourceSeriesImage
                : (derived ? null : seriesImage),
            progress: _progressFor(label, index + 1),
            expanded: _expanded == index + 1,
            details: fromSource
                ? <String>[
                    sourceChapters[index].description ?? '$label ${index + 1}',
                    'Source · ${widget.readerMatch!.source.name}',
                  ]
                : _detailsFor(
                    index: index,
                    label: label,
                    derived: derived,
                    reading: reading,
                    streaming: streaming,
                    mediaDuration: mediaDuration,
                  ),
            onExpand: () => setState(
              () => _expanded = _expanded == index + 1 ? null : index + 1,
            ),
            onTap: () => _openUnit(
              widget.entry,
              index + 1,
              season: _playSeason,
            ),
            onDownload: widget.onDownloadUnit == null
                ? null
                : () => widget.onDownloadUnit!(index + 1, _playSeason),
            downloaded: _downloadedUnits.contains(index + 1),
          ),
        if (count > _visible)
          Center(
            child: TextButton.icon(
              key: const ValueKey<String>('detail-episodes-more'),
              onPressed: () => setState(() => _visible += _pageSize),
              icon: const Icon(Icons.expand_more_rounded),
              label: Text('Load more · ${count - _visible} left'),
            ),
          ),
        if (count <= _visible)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.x2),
            child: Text(
              <String>[
                '$count $label${count == 1 ? '' : 's'}',
                if (reading && volumes != null) '$volumes volumes',
                'all loaded',
              ].join(' · '),
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
      ],
    );
  }

  /// CR-75: Movies & Series get metadata only from TMDB, while Play resolves
  /// the title through the installed source list. There is no local-file entry.
  Widget _buildTmdbMovie(TmdbTitleDetails tmdb, AppPalette palette) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final ({List<String> items, String value}) audio = _detailAudioChoice(
      title: widget.entry.title,
      type: widget.entry.contentType,
      settings: settings,
      localChoice: _language,
    );
    final List<String> meta = <String>[
      if (tmdb.runtimeMinutes != null) '${tmdb.runtimeMinutes} min',
      if ((tmdb.releaseDate ?? '').isNotEmpty) 'Released ${tmdb.releaseDate}',
      if ((tmdb.certification ?? '').isNotEmpty) tmdb.certification!,
      if ((tmdb.status ?? '').isNotEmpty) tmdb.status!,
    ];
    final String? posterUrl = NetworkAllowlist.tmdbImage(
      tmdb.posterPath,
      size: 'w342',
    )?.toString();
    final String? backdropUrl = NetworkAllowlist.tmdbImage(
      tmdb.backdropPath,
      size: 'w780',
    )?.toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (posterUrl != null || backdropUrl != null) ...<Widget>[
          SizedBox(
            height: 168,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (posterUrl != null)
                  SizedBox(
                    key: const ValueKey<String>('detail-tmdb-movie-poster'),
                    width: 112,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: Artwork(
                        artIndex: widget.entry.title.artIndex,
                        seed: widget.entry.title.title,
                        imageUrl: posterUrl,
                        imageCacheWidth: 320,
                        imageCacheHeight: 480,
                        imageResizePolicy: ResizeImagePolicy.fit,
                        glyphSize: 36,
                        glyphOpacity: 0.18,
                      ),
                    ),
                  ),
                if (posterUrl != null && backdropUrl != null)
                  const SizedBox(width: AppSpacing.x2),
                if (backdropUrl != null)
                  Expanded(
                    child: SizedBox(
                      key: const ValueKey<String>('detail-tmdb-movie-backdrop'),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        child: Artwork(
                          artIndex: widget.entry.title.artIndex,
                          seed: widget.entry.title.title,
                          imageUrl: backdropUrl,
                          imageCacheWidth: 640,
                          imageCacheHeight: 360,
                          imageResizePolicy: ResizeImagePolicy.fit,
                          imageAlignment: Alignment.topCenter,
                          glyphSize: 36,
                          glyphOpacity: 0.18,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
        ],
        Row(
          children: <Widget>[
            Expanded(child: Text('Movie', style: AppText.railTitle)),
            if ((tmdb.mediaType ?? '').isNotEmpty)
              MetaPill(label: tmdb.mediaType!, color: palette.accent),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        SizedBox(
          width: 220,
          child: _MenuPill<String>(
            key: const ValueKey<String>('detail-language'),
            label: 'Language',
            value: audio.value,
            items: audio.items,
            display: (String value) => value,
            onChanged: (String? value) {
              if (value == null) return;
              setState(() => _language = value);
              settings?.setPrefString(
                'detail.audio.${widget.entry.title.id}',
                value,
              );
            },
          ),
        ),
        if ((tmdb.tagline ?? '').trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x1),
          Text(
            tmdb.tagline!,
            style: AppText.caption.copyWith(
              color: palette.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (meta.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x1,
            children: <Widget>[
              for (final String value in meta) MetaPill(label: value),
            ],
          ),
        ],
        if ((tmdb.overview ?? '').trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x3),
          Text(
            tmdb.overview!,
            style: AppText.body.copyWith(height: 1.5),
          ),
        ],
        const SizedBox(height: AppSpacing.x2),
        Text(
          'Play asks your installed sources for this movie. TMDB supplies '
          'metadata and artwork only; it never streams.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }

  Widget _buildTmdbSeries(TmdbTitleDetails tmdb, AppPalette palette) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final ({List<String> items, String value}) audio = _detailAudioChoice(
      title: widget.entry.title,
      type: widget.entry.contentType,
      settings: settings,
      localChoice: _language,
    );
    final List<TmdbSeasonSummary> seasons = tmdb.seasons
        .where((TmdbSeasonSummary season) => (season.episodeCount ?? 1) > 0)
        .toList(growable: false);
    if (seasons.isEmpty) {
      return const AppEmptyView(
        key: ValueKey<String>('detail-episodes-empty'),
        icon: Icons.playlist_remove_rounded,
        title: 'No season data yet',
        message: 'TMDB has not supplied a season list for this title.',
      );
    }
    final TmdbSeasonSummary selected = seasons.firstWhere(
      (TmdbSeasonSummary season) => season.seasonNumber == _tmdbSeasonNumber,
      orElse: () => seasons.first,
    );
    final TmdbSeasonDetails? season = _tmdbSeason;
    final List<TmdbEpisode> episodes =
        season?.episodes ?? const <TmdbEpisode>[];
    final List<int> order = <int>[
      for (int index = 0; index < episodes.length; index++) index,
    ];
    if (!_ascending) order.setAll(0, order.reversed.toList());
    final int shown = _visible.clamp(0, episodes.length);
    final String? fallbackStill = NetworkAllowlist.tmdbImage(
      tmdb.backdropPath ?? selected.posterPath ?? tmdb.posterPath,
      size: 'w342',
    )?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Seasons · ${tmdb.numberOfSeasons ?? seasons.length}',
                style: AppText.railTitle,
              ),
            ),
            if (tmdb.numberOfEpisodes != null)
              Text(
                '${tmdb.numberOfEpisodes} episodes',
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: _MenuPill<String>(
                key: const ValueKey<String>('detail-session'),
                label: 'Season',
                value: selected.seasonNumber.toString(),
                items: <String>[
                  for (final TmdbSeasonSummary season in seasons)
                    season.seasonNumber.toString(),
                ],
                display: (String value) {
                  final int? number = int.tryParse(value);
                  final TmdbSeasonSummary season = seasons.firstWhere(
                    (TmdbSeasonSummary item) => item.seasonNumber == number,
                    orElse: () => seasons.first,
                  );
                  if (number == null) return season.name;
                  return number == 0 ? season.name : 'Season $number';
                },
                onChanged: (String? value) {
                  final int? number = int.tryParse(value ?? '');
                  if (number != null && number != selected.seasonNumber) {
                    _loadTmdbSeason(number);
                  }
                },
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: _MenuPill<String>(
                key: const ValueKey<String>('detail-language'),
                label: 'Language',
                value: audio.value,
                items: audio.items,
                display: (String value) => value,
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() => _language = value);
                  settings?.setPrefString(
                    'detail.audio.${widget.entry.title.id}',
                    value,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: seasons.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.x2),
            itemBuilder: (BuildContext context, int index) {
              final TmdbSeasonSummary item = seasons[index];
              return ChoiceChip(
                key: ValueKey<String>(
                  'detail-tmdb-season-${item.seasonNumber}',
                ),
                label: Text(item.name),
                selected: item.seasonNumber == selected.seasonNumber,
                onSelected: (_) => _loadTmdbSeason(item.seasonNumber),
              );
            },
          ),
        ),
        if ((selected.overview ?? '').trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x2),
          Text(
            selected.overview!,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.x3),
        if (_tmdbSeasonLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.x2),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (_tmdbSeasonFailed) ...<Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.cloud_off_outlined,
                size: AppSizes.iconSmall,
                color: palette.textTertiary,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  'Episode listings are unavailable. Check your connection '
                  'and try again.',
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
              ),
              TextButton.icon(
                key: const ValueKey<String>('detail-tmdb-season-retry'),
                onPressed: () => _loadTmdbSeason(selected.seasonNumber),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ] else if (!_tmdbSeasonLoading && episodes.isEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x2),
            child: Text(
              'TMDB has no episode listing for ${selected.name}.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
        ] else if (episodes.isNotEmpty) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Episodes · ${episodes.length}',
                  style: AppText.railTitle,
                ),
              ),
              IconButton(
                key: const ValueKey<String>('detail-episodes-sort'),
                tooltip: _ascending ? 'Newest first' : 'Oldest first',
                onPressed: () => setState(() => _ascending = !_ascending),
                icon: Icon(
                  _ascending
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: AppSizes.iconSmall,
                ),
              ),
            ],
          ),
          Text(
            'Official episode listings from TMDB. Play asks your installed '
            'sources.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x2),
          for (final int index in order.take(shown))
            _UnitCard(
              key: ValueKey<String>(
                'detail-tmdb-episode-${episodes[index].episodeNumber}',
              ),
              index: episodes[index].episodeNumber,
              label: 'Episode',
              title: episodes[index].name,
              subtitle: _tmdbEpisodeSubtitle(episodes[index]),
              description: episodes[index].overview,
              imageUrl: NetworkAllowlist.tmdbImage(
                episodes[index].stillPath,
                size: 'w342',
              )?.toString(),
              fallbackImageUrl: fallbackStill,
              progress: _progressFor(
                'Episode',
                episodes[index].episodeNumber,
              ),
              expanded: _expanded == episodes[index].episodeNumber,
              details: <String>[
                '${selected.name} · '
                    'Episode ${episodes[index].episodeNumber}',
                if ((episodes[index].airDate ?? '').isNotEmpty)
                  'Aired ${episodes[index].airDate}',
                if (episodes[index].runtimeMinutes != null)
                  '${episodes[index].runtimeMinutes} min',
              ],
              onExpand: () => setState(
                () => _expanded = _expanded == episodes[index].episodeNumber
                    ? null
                    : episodes[index].episodeNumber,
              ),
              onTap: () => _openUnit(
                widget.entry,
                episodes[index].episodeNumber,
                season: _tmdbSeasonNumber,
              ),
              onDownload: widget.onDownloadUnit == null
                  ? null
                  : () => widget.onDownloadUnit!(
                        episodes[index].episodeNumber,
                        _tmdbSeasonNumber,
                      ),
              downloaded:
                  _downloadedUnits.contains(episodes[index].episodeNumber),
            ),
          if (episodes.length > _visible)
            Center(
              child: TextButton.icon(
                key: const ValueKey<String>('detail-episodes-more'),
                onPressed: () => setState(() => _visible += _pageSize),
                icon: const Icon(Icons.expand_more_rounded),
                label: Text('Load more · ${episodes.length - _visible} left'),
              ),
            ),
          if (episodes.length <= _visible)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.x2),
              child: Text(
                '${episodes.length} episode'
                '${episodes.length == 1 ? '' : 's'} · all loaded',
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
            ),
        ],
      ],
    );
  }

  String _tmdbEpisodeSubtitle(TmdbEpisode episode) {
    final List<String> parts = <String>[
      'Episode ${episode.episodeNumber}',
      if ((episode.airDate ?? '').isNotEmpty) episode.airDate!,
      if (episode.runtimeMinutes != null) '${episode.runtimeMinutes} min',
      if ((episode.voteCount ?? 0) > 0 && episode.voteAverage != null)
        '${episode.voteAverage!.toStringAsFixed(1)} / 10',
    ];
    return parts.join(' · ');
  }

  String _subtitleFor({
    required int index,
    required String label,
    required bool derived,
    required bool reading,
    required List<AniListStreamingEpisode> streaming,
    required int? mediaDuration,
    required String? selectedLanguage,
  }) {
    final int unit = index + 1;
    final List<String> parts = <String>[];
    if (!derived) {
      final String? site = streaming[index].site;
      if (site != null && site.isNotEmpty) parts.add(site);
      parts.add('Official listing');
    } else if (reading) {
      parts.add('local sample');
      parts.add('derived');
    } else {
      parts.add('derived');
      if (selectedLanguage != null) parts.add(selectedLanguage);
    }
    if (mediaDuration != null) parts.add('$mediaDuration min');
    final AniListNextAiring? next = widget.bundle?.media.nextAiringEpisode;
    if (next != null && next.episode == unit) {
      parts.add(_airDate(next.airingAt));
    }
    return parts.isEmpty ? '$label $unit' : parts.join(' · ');
  }

  List<String> _detailsFor({
    required int index,
    required String label,
    required bool derived,
    required bool reading,
    required List<AniListStreamingEpisode> streaming,
    required int? mediaDuration,
  }) {
    final int unit = index + 1;
    final List<String> rows = <String>[];
    if (derived) {
      rows.add('Number derived from the AniList $label count.');
      if (mediaDuration != null) rows.add('Duration · $mediaDuration min');
      rows.add(
        reading
            ? 'Opens the local sample reader for chapter $unit.'
            : 'Asks your installed sources for episode $unit.',
      );
    } else {
      final AniListStreamingEpisode episode = streaming[index];
      if (episode.site != null) rows.add('Listed on ${episode.site}');
      if (episode.title != null) rows.add(episode.title!);
      rows.add('AniList provides no per-episode synopsis for this listing.');
      rows.add('Play asks your installed sources for episode $unit.');
    }
    return rows;
  }

  String _airDate(int airingAt) {
    final DateTime date =
        DateTime.fromMillisecondsSinceEpoch(airingAt * 1000, isUtc: true);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  int? _nextUnwatched(List<int> order, String label) {
    for (final int index in order) {
      if (_progressFor(label, index + 1) == null) return index + 1;
    }
    return null;
  }

  ProgressEntry? _progressFor(String label, int index) {
    final ProgressEntry? progress = widget.progress;
    if (progress == null) return null;
    return progress.unit.startsWith('$label $index') ? progress : null;
  }

  Future<void> _openUnit(
    CatalogueEntry entry,
    int unit, {
    int? season,
  }) async {
    AppSettingsScope.maybeOf(context)?.rememberTitle(
      entry.id,
      entry.contentType,
      entry.title.toJson(),
    );
    if (entry.contentType.isReading) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(
            name: entry.contentType == ContentType.manga
                ? 's34MangaReader'
                : 's35NovelReader',
          ),
          builder: (_) => entry.contentType == ContentType.manga
              ? MangaReaderScreen(
                  entry: entry,
                  chapter: unit,
                  sourceMatch: widget.readerMatch,
                )
              : NovelReaderScreen(
                  entry: entry,
                  chapter: unit,
                  sourceMatch: widget.readerMatch,
                ),
        ),
      );
      return;
    }
    // A finished download is the fastest and most reliable copy: play it
    // locally instead of asking the source for links again.
    final DownloadTask? downloaded = _completedDownloadFor(entry, unit);
    if (downloaded != null) {
      await openDownloadedEpisode(
        context,
        downloaded,
        entry: entry,
        title: downloaded.episodeKey.isEmpty
            ? downloaded.name
            : downloaded.episodeKey,
      );
      return;
    }
    if (widget.onPlayMatched != null) {
      await widget.onPlayMatched!(unit, entry, season: season);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('No source installed for this episode.')),
      );
  }
}

/// Detail title. TMDB's logo is the colourful art that belongs
/// to the backdrop; when it is unavailable (offline, images off, no logo) the
/// title falls back to a colourful gradient of the same text.
class _DetailTitleArt extends StatelessWidget {
  const _DetailTitleArt({
    super.key,
    required this.mediaTitle,
    required this.type,
    this.logoUrl,
  });

  final MediaTitle mediaTitle;
  final ContentType type;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ImageProvider<Object>? logo = ArtworkCache.providerFor(
      logoUrl,
      width: ArtworkCache.decodeWidth(context, 320, max: 640),
    );
    if (logo != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          key: const ValueKey<String>('detail-title-logo'),
          height: 72,
          child: Image(
            image: logo,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            gaplessPlayback: true,
            errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
                _fallback(palette),
          ),
        ),
      );
    }
    return _fallback(palette);
  }

  Widget _fallback(AppPalette palette) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect bounds) => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          palette.accent,
          const Color(0xFFFFC857),
          const Color(0xFFFF5D8F),
        ],
      ).createShader(bounds),
      child: PosterTitleText(
        mediaTitle: mediaTitle,
        type: type,
        maxLines: 2,
        style: AppText.detailTitle.copyWith(color: Colors.white),
      ),
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    super.key,
    required this.index,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.progress,
    required this.expanded,
    required this.details,
    required this.onExpand,
    required this.onTap,
    this.fallbackImageUrl,
    this.onDownload,
    this.downloaded = false,
    this.description,
  });

  final int index;
  final String label;
  final String title;
  final String subtitle;
  final String? imageUrl;

  /// Series/season artwork shown when the episode has no picture of its own
  /// or its thumbnail fails to load.
  final String? fallbackImageUrl;
  final ProgressEntry? progress;
  final bool expanded;
  final List<String> details;
  final VoidCallback onExpand;
  final VoidCallback? onTap;
  final VoidCallback? onDownload;
  final bool downloaded;

  /// CR-75: an always-visible synopsis for TMDB episodes. Existing AniList
  /// cards leave it null and keep their current layout.
  final String? description;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: SizedBox(
                        width: 92,
                        height: 54,
                        child: _UnitThumb(
                          index: index,
                          seed: title,
                          imageUrl: imageUrl,
                          fallbackImageUrl: fallbackImageUrl,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.rowLabel,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.listSubtitle,
                          ),
                          if (progress != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.x1),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: progress!.percent,
                                    minHeight: 3,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.x2),
                                Text(
                                  'Resume',
                                  style: AppText.overline.copyWith(
                                    color: palette.accent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if ((description ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              description!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey<String>('detail-unit-$index-expand'),
                      tooltip: expanded ? 'Hide details' : 'Show details',
                      visualDensity: VisualDensity.compact,
                      onPressed: onExpand,
                      icon: Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: palette.textTertiary,
                      ),
                    ),
                    if (downloaded)
                      Padding(
                        padding: const EdgeInsets.only(right: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          key:
                              ValueKey<String>('detail-unit-$index-downloaded'),
                          size: AppSizes.iconSmall,
                          color: palette.success,
                        ),
                      ),
                    if (onDownload != null)
                      IconButton(
                        key: ValueKey<String>('detail-unit-$index-download'),
                        tooltip: 'Download $label $index',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDownload,
                        icon: Icon(
                          Icons.download_rounded,
                          size: AppSizes.iconSmall,
                          color: palette.textSecondary,
                        ),
                      ),
                    if (onTap != null)
                      Icon(
                        label == 'Episode'
                            ? Icons.play_circle_outline_rounded
                            : Icons.chevron_right_rounded,
                        color: palette.textTertiary,
                      ),
                  ],
                ),
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.x2,
                      left: 2,
                      right: 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Divider(color: palette.divider, height: 1),
                        const SizedBox(height: AppSpacing.x2),
                        for (final String detail in details)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              detail,
                              style: AppText.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Episode/chapter picture for the View Details list.
///
/// Tries the episode image first and falls back to the series/season artwork,
/// then to the local gradient artwork. Allowlisted metadata hosts keep the
/// user's image gate and [ArtworkCache] decode policy; episode thumbnails and
/// source posters on third-party CDNs load directly (like [SourceAvatar]) and
/// quietly fall back on any failure.
class _UnitThumb extends StatelessWidget {
  const _UnitThumb({
    required this.index,
    required this.seed,
    this.imageUrl,
    this.fallbackImageUrl,
  });

  final int index;
  final String seed;
  final String? imageUrl;
  final String? fallbackImageUrl;

  static String? _validUrl(String? value) {
    final String url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final Widget placeholder = Artwork(
      artIndex: index,
      seed: seed,
      glyphSize: 24,
      glyphOpacity: 0.2,
    );
    final Widget fallback = _image(fallbackImageUrl, placeholder);
    return _image(imageUrl, fallback);
  }

  Widget _image(String? raw, Widget fallback) {
    final String? url = _validUrl(raw);
    if (url == null) return fallback;
    final ImageProvider<Object>? provider = ArtworkCache.providerFor(
      url,
      width: 240,
    );
    if (provider != null) {
      return _layered(
        fallback,
        Image(
          image: provider,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
          frameBuilder: _frameOrNothing,
          errorBuilder: (
            BuildContext context,
            Object error,
            StackTrace? stackTrace,
          ) =>
              const SizedBox.shrink(),
        ),
      );
    }
    final Uri? uri = Uri.tryParse(url);
    // An allowlisted host is refused by the gate, not by the allowlist: keep
    // it blocked so disabling images in Settings still hides metadata artwork.
    if (uri == null ||
        uri.scheme != 'https' ||
        NetworkAllowlist.isAllowed(uri)) {
      return fallback;
    }
    return _layered(
      fallback,
      Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: 240,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        frameBuilder: _frameOrNothing,
        errorBuilder: (
          BuildContext context,
          Object error,
          StackTrace? stackTrace,
        ) =>
            const SizedBox.shrink(),
      ),
    );
  }

  /// Keeps the fallback (series art or gradient) painted underneath until the
  /// preferred image actually has a decoded frame. `loadingBuilder` reports a
  /// null progress both before the first byte arrives and after completion, so
  /// using it to pick between `child` and the fallback left a transparent frame
  /// whenever a request had not produced its first chunk yet.
  static Widget _frameOrNothing(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    return frame == null ? const SizedBox.shrink() : child;
  }

  static Widget _layered(Widget fallback, Widget image) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[fallback, image],
    );
  }
}

class _Cast extends StatefulWidget {
  const _Cast({required this.bundle});

  final TitleMetadataBundle? bundle;

  @override
  State<_Cast> createState() => _CastState();
}

class _CastState extends State<_Cast> {
  String? _language;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<AniListCharacter> cast =
        widget.bundle?.cast ?? const <AniListCharacter>[];
    if (cast.isEmpty) {
      return AppEmptyView(
        key: const ValueKey<String>('detail-cast-empty'),
        icon: Icons.people_outline_rounded,
        title: 'Cast not available',
        message: widget.bundle?.tmdb != null
            ? 'TMDB has not listed cast members for this title.'
            : 'The provider has not supplied cast data for this title.',
      );
    }
    final List<String> languages = <String>{
      for (final AniListCharacter character in cast)
        for (final AniListVoiceActor actor in character.voiceActors)
          if (actor.language != null && actor.language!.isNotEmpty)
            actor.language!,
    }.toList()
      ..sort();
    final String? selected = languages.contains(_language) ? _language : null;
    final List<AniListCharacter> visible = selected == null
        ? cast
        : cast
            .where(
              (AniListCharacter character) => character.voiceActors.any(
                (AniListVoiceActor actor) => actor.language == selected,
              ),
            )
            .toList(growable: false);
    final List<AniListStaff> staff =
        widget.bundle?.staff ?? const <AniListStaff>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Cast · ${cast.length}', style: AppText.railTitle),
            ),
            if (languages.length > 1)
              DropdownButton<String>(
                key: const ValueKey<String>('detail-cast-language'),
                value: selected,
                hint: Text(
                  'Voice · all',
                  style: AppText.caption.copyWith(color: palette.textPrimary),
                ),
                underline: const SizedBox.shrink(),
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: '',
                    child: Text('All voices'),
                  ),
                  for (final String language in languages)
                    DropdownMenuItem<String>(
                      value: language,
                      child: Text(language, style: AppText.caption),
                    ),
                ],
                onChanged: (String? value) => setState(
                  () => _language =
                      (value == null || value.isEmpty) ? null : value,
                ),
              ),
          ],
        ),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.x2),
            child: Text(
              'No $selected voice cast is listed for this title.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          )
        else
          SizedBox(
            height: 236,
            child: ListView.separated(
              key: const ValueKey<String>('detail-cast-rail'),
              scrollDirection: Axis.horizontal,
              itemCount: visible.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.x3),
              itemBuilder: (BuildContext context, int index) =>
                  _castCard(visible[index], palette, selected),
            ),
          ),
        if (staff.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x4),
          Text('Staff', style: AppText.railTitle),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final AniListStaff person in staff.take(10))
                Chip(
                  avatar: const Icon(Icons.person_outline_rounded, size: 16),
                  label: Text(
                    person.role == null
                        ? person.name
                        : '${person.name} · ${person.role}',
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _castCard(
    AniListCharacter character,
    AppPalette palette,
    String? language, {
    double width = 132,
  }) {
    final String voices = character.voiceActors
        .where(
          (AniListVoiceActor actor) =>
              language == null || actor.language == language,
        )
        .map((AniListVoiceActor actor) => actor.name)
        .where((String name) => name.isNotEmpty)
        .take(2)
        .join(', ');
    // CR-75: TMDB characters are optional. Hide the line when TMDB has none
    // instead of showing a made-up "Main" role; AniList keeps its role label.
    final String characterName = (character.characterName ?? '').trim();
    final String? characterLabel = characterName.isNotEmpty
        ? 'as $characterName'
        : character.characterName == null
            ? _humanRole(character.role)
            : null;
    return SizedBox(
      key: ValueKey<String>('detail-cast-${character.id}'),
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: SizedBox(
              width: width,
              height: 168,
              child: Artwork(
                artIndex: character.id.abs() % 12,
                seed: character.name,
                imageUrl: character.image,
                imageCacheWidth: 320,
                glyphSize: 40,
                glyphOpacity: 0.18,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            character.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.rowLabel,
          ),
          if (characterLabel != null)
            Text(
              characterLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          if (voices.isNotEmpty)
            Text(
              'VA · $voices',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.overline.copyWith(color: palette.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _Relations extends StatelessWidget {
  const _Relations({
    required this.bundle,
    required this.onRelated,
  });

  final TitleMetadataBundle? bundle;
  final ValueChanged<CatalogueEntry> onRelated;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final TmdbTitleDetails? tmdb = bundle?.tmdb;
    if (tmdb != null) return _tmdbRelations(context, palette, tmdb);
    final List<AniListRelation> relations =
        bundle?.relations ?? const <AniListRelation>[];
    final List<AniListMedia> recommendations =
        bundle?.recommendations ?? const <AniListMedia>[];
    if (relations.isNotEmpty || recommendations.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (relations.isNotEmpty) ...<Widget>[
            Text('Relations · ${relations.length}', style: AppText.railTitle),
            const SizedBox(height: AppSpacing.x2),
            SizedBox(
              height: 232,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: relations.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppSpacing.x3),
                itemBuilder: (BuildContext context, int index) {
                  final AniListRelation relation = relations[index];
                  return _RelationCard(
                    relation: relation,
                    onTap: () => onRelated(_entryForAniList(relation.media)),
                  );
                },
              ),
            ),
          ],
          if (recommendations.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.x4),
            Text('More like this', style: AppText.railTitle),
            const SizedBox(height: AppSpacing.x2),
            SizedBox(
              height: 214,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recommendations.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppSpacing.x3),
                itemBuilder: (BuildContext context, int index) {
                  final AniListMedia media = recommendations[index];
                  return SizedBox(
                    key: ValueKey<String>('detail-rec-${media.id}'),
                    width: 112,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      onTap: () => onRelated(_entryForAniList(media)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            child: SizedBox(
                              width: 112,
                              height: 156,
                              child: Artwork(
                                artIndex: media.id.abs() % 12,
                                seed: media.preferredTitle,
                                imageUrl: media.coverImage?.best,
                                imageCacheWidth: 280,
                                glyphSize: 32,
                                glyphOpacity: 0.18,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x1),
                          Text(
                            media.preferredTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      );
    }
    return const AppEmptyView(
      key: ValueKey<String>('detail-relations-empty'),
      icon: Icons.hub_outlined,
      title: 'No related titles',
      message: 'No provider metadata lists related titles for this entry.',
    );
  }

  Widget _tmdbRelations(
    BuildContext context,
    AppPalette palette,
    TmdbTitleDetails tmdb,
  ) {
    final TmdbCollection? collection = tmdb.collection;
    final List<TmdbCollectionPart> parts =
        collection?.parts ?? const <TmdbCollectionPart>[];
    final List<TmdbTitle> recommendations = tmdb.recommendations;
    final List<TmdbTitle> similar = tmdb.similar;
    if (parts.isEmpty && recommendations.isEmpty && similar.isEmpty) {
      return const AppEmptyView(
        key: ValueKey<String>('detail-relations-empty'),
        icon: Icons.hub_outlined,
        title: 'No related titles',
        message: 'TMDB has not listed a collection or related titles for this '
            'title.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (collection != null && parts.isNotEmpty) ...<Widget>[
          Text(
            'Collection · ${collection.name}',
            style: AppText.railTitle,
          ),
          const SizedBox(height: AppSpacing.x2),
          SizedBox(
            height: 232,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: parts.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.x3),
              itemBuilder: (BuildContext context, int index) {
                final CatalogueEntry item =
                    _entryForCollectionPart(parts[index]);
                return _TmdbRailCard(
                  key: ValueKey<String>('detail-collection-${parts[index].id}'),
                  entry: item,
                  label: 'Collection part',
                  onTap: () => onRelated(item),
                );
              },
            ),
          ),
        ],
        if (recommendations.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x4),
          Text(
            'Recommendations · ${recommendations.length}',
            style: AppText.railTitle,
          ),
          const SizedBox(height: AppSpacing.x2),
          _tmdbTitleRow(context, recommendations, 'detail-rec'),
        ],
        if (similar.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x4),
          Text('Similar · ${similar.length}', style: AppText.railTitle),
          const SizedBox(height: AppSpacing.x2),
          _tmdbTitleRow(context, similar, 'detail-similar'),
        ],
      ],
    );
  }

  Widget _tmdbTitleRow(
    BuildContext context,
    List<TmdbTitle> titles,
    String keyPrefix,
  ) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool kidsMode = settings?.profileKidsMode ?? false;
    final bool adultAllowed = settings?.showsAdultContent ?? false;
    final List<(String, CatalogueEntry)> items = <(String, CatalogueEntry)>[];
    for (final TmdbTitle title in titles) {
      final MediaTitle mapped = mapTmdbTitle(title, kidsMode: kidsMode);
      if (!adultAllowed && mapped.adultRated) continue;
      items.add((
        '$keyPrefix-${title.id}',
        CatalogueEntry(
          contentType: ContentType.movieTv,
          title: mapped,
        ),
      ));
    }
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.x3),
        itemBuilder: (BuildContext context, int index) {
          final (String key, CatalogueEntry item) = items[index];
          return _TmdbRailCard(
            key: ValueKey<String>(key),
            entry: item,
            label: 'More like this',
            compact: true,
            onTap: () => onRelated(item),
          );
        },
      ),
    );
  }
}

class _TmdbRailCard extends StatelessWidget {
  const _TmdbRailCard({
    super.key,
    required this.entry,
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  final CatalogueEntry entry;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final double width = compact ? 112 : 132;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: SizedBox(
                width: width,
                height: compact ? 156 : 168,
                child: Artwork(
                  artIndex: entry.title.artIndex,
                  seed: entry.title.title,
                  imageUrl: entry.title.posterUrl,
                  imageCacheWidth: 320,
                  glyphSize: compact ? 32 : 36,
                  glyphOpacity: 0.18,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.overline.copyWith(color: palette.accent),
            ),
            Text(
              entry.title.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: palette.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

CatalogueEntry _entryForCollectionPart(TmdbCollectionPart part) {
  return CatalogueEntry(
    contentType: ContentType.movieTv,
    title: mapTmdbTitle(
      TmdbTitle(
        mediaType: part.mediaType,
        id: part.id,
        title: part.title,
        posterPath: part.posterPath,
        releaseDate: part.releaseDate,
        voteAverage: part.voteAverage,
      ),
    ),
  );
}

class _RelationCard extends StatelessWidget {
  const _RelationCard({required this.relation, required this.onTap});

  final AniListRelation relation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AniListMedia media = relation.media;
    return SizedBox(
      key: ValueKey<String>('detail-relation-${media.id}'),
      width: 132,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: SizedBox(
                width: 132,
                height: 168,
                child: Artwork(
                  artIndex: media.id.abs() % 12,
                  seed: media.preferredTitle,
                  imageUrl: media.coverImage?.best,
                  imageCacheWidth: 320,
                  glyphSize: 36,
                  glyphOpacity: 0.18,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              _relationLabel(relation.relationType),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.overline.copyWith(color: palette.accent),
            ),
            Text(
              media.preferredTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: palette.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatefulWidget {
  const _Details({required this.entry, required this.bundle});

  final CatalogueEntry entry;
  final TitleMetadataBundle? bundle;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _showSpoilers = false;

  Future<void> _openLink(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return;
    final bool opened =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The official link could not open.')),
      );
    }
  }

  /// CR-75: every row is real TMDB data. Missing fields are omitted so the
  /// screen never invents a runtime, rating or language.
  List<List<String>> _tmdbRows(TmdbTitleDetails tmdb) {
    final int votes = tmdb.voteCount ?? 0;
    final String language = tmdbLanguageName(tmdb.originalLanguage);
    final List<String> spoken = <String>[
      for (final TmdbSpokenLanguage item in tmdb.spokenLanguages)
        (item.englishName ?? item.name).trim(),
    ]..removeWhere((String value) => value.isEmpty);
    return <List<String>>[
      <String>['Canonical ID', widget.entry.id],
      <String>['Type', widget.entry.contentType.label],
      <String>['Format', tmdb.isMovie ? 'Movie' : 'TV Series'],
      if (tmdb.date.isNotEmpty)
        <String>[tmdb.isMovie ? 'Release date' : 'First air date', tmdb.date],
      if (tmdb.isMovie && tmdb.runtimeMinutes != null)
        <String>['Runtime', '${tmdb.runtimeMinutes} min'],
      if (!tmdb.isMovie && tmdb.episodeRuntimeMinutes != null)
        <String>['Episode runtime', '${tmdb.episodeRuntimeMinutes} min'],
      if (!tmdb.isMovie && tmdb.numberOfSeasons != null)
        <String>['Seasons', '${tmdb.numberOfSeasons}'],
      if (!tmdb.isMovie && tmdb.numberOfEpisodes != null)
        <String>['Episodes', '${tmdb.numberOfEpisodes}'],
      if ((tmdb.status ?? '').trim().isNotEmpty)
        <String>['Status', tmdb.status!],
      if (tmdb.genres.isNotEmpty)
        <String>[
          'Genres',
          tmdb.genres.map((TmdbGenre genre) => genre.name).join(' · '),
        ],
      if (tmdb.networks.isNotEmpty)
        <String>[
          'Networks',
          tmdb.networks.map((TmdbNetwork network) => network.name).join(', '),
        ],
      if (tmdb.companies.isNotEmpty)
        <String>[
          'Production',
          tmdb.companies
              .map((TmdbProductionCompany company) => company.name)
              .join(', '),
        ],
      if (tmdb.originCountries.isNotEmpty)
        <String>[
          'Origin',
          tmdb.originCountries
              .map(tmdbCountryName)
              .where((String value) => value.isNotEmpty)
              .join(' · '),
        ],
      if (language.isNotEmpty) <String>['Original language', language],
      if (spoken.isNotEmpty) <String>['Languages', spoken.join(' · ')],
      if ((tmdb.certification ?? '').trim().isNotEmpty)
        <String>['Certification', tmdb.certification!],
      if (votes > 0 && tmdb.voteAverage != null)
        <String>[
          'Score',
          '${tmdb.voteAverage!.toStringAsFixed(1)} / 10 · $votes votes',
        ],
      if (tmdb.popularity != null) <String>['Popularity', '${tmdb.popularity}'],
      <String>['Metadata', 'TMDB · cached on this device'],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final TitleMetadataBundle? bundle = widget.bundle;
    final AniListMedia? media = bundle?.media;
    final TmdbTitleDetails? tmdb = bundle?.tmdb;
    final List<List<String>> rows = tmdb != null
        ? _tmdbRows(tmdb)
        : <List<String>>[
            <String>['Canonical ID', widget.entry.id],
            <String>['Type', widget.entry.contentType.label],
            <String>['Format', media?.format ?? widget.entry.title.type],
            <String>[
              'Year',
              '${media?.seasonYear ?? media?.startDate?.year ?? widget.entry.title.year}'
            ],
            <String>[
              'Status',
              media?.status?.replaceAll('_', ' ').toLowerCase() ??
                  widget.entry.title.status,
            ],
            if (media?.episodes != null)
              <String>['Episodes', '${media!.episodes}'],
            if (media?.chapters != null)
              <String>['Chapters', '${media!.chapters}'],
            if (media?.volumes != null)
              <String>['Volumes', '${media!.volumes}'],
            if (media?.duration != null)
              <String>['Duration', '${media!.duration} min'],
            if (media?.startDate?.label.isNotEmpty ?? false)
              <String>[
                'Aired',
                <String>[
                  media!.startDate!.label,
                  if (media.endDate?.label.isNotEmpty ?? false)
                    media.endDate!.label,
                ].join(' – '),
              ],
            if (media?.season != null)
              <String>[
                'Season',
                '${media!.season!.toLowerCase()} ${media.seasonYear ?? ''}'
                    .trim(),
              ],
            if (media?.studios.isNotEmpty ?? false)
              <String>[
                'Studio',
                media!.studios.map((AniListStudio s) => s.name).join(', '),
              ],
            if ((media?.source ?? widget.entry.title.source).isNotEmpty)
              <String>[
                'Source',
                (media?.source ?? widget.entry.title.source)
                    .replaceAll('_', ' ')
                    .toLowerCase(),
              ],
            if (media?.countryOfOrigin != null)
              <String>['Country', media!.countryOfOrigin!],
            if ((media?.genres.isNotEmpty ?? false) ||
                widget.entry.title.genres.isNotEmpty)
              <String>[
                'Genres',
                (media?.genres.isNotEmpty ?? false
                        ? media!.genres
                        : widget.entry.title.genres)
                    .join(' · '),
              ],
            if (widget.entry.title.audio.isNotEmpty)
              <String>['Audio', widget.entry.title.audio],
            if (widget.entry.title.subtitles.isNotEmpty)
              <String>['Subtitles', widget.entry.title.subtitles],
            if (media?.rank != null) <String>['Rank', '#${media!.rank}'],
            if (media?.averageScore != null)
              <String>[
                'Score',
                '${(media!.averageScore! / 10).toStringAsFixed(1)} / 10',
              ],
            if (media?.popularity != null)
              <String>['Popularity', '${media!.popularity}'],
            if (media?.favourites != null)
              <String>['Favourites', '${media!.favourites}'],
            if (media?.synonyms.isNotEmpty ?? false)
              <String>['Synonyms', media!.synonyms.join(' · ')],
            <String>[
              'Metadata',
              NetworkAllowlist.isAniListId(widget.entry.id)
                  ? 'AniList · cached on this device'
                  : 'Local fixture · updated this session',
            ],
          ];
    final List<AniListTag> tags = media?.tags ?? const <AniListTag>[];
    final List<AniListTag> generalTags = tags
        .where((AniListTag tag) => !tag.isMediaSpoiler && !tag.isGeneralSpoiler)
        .toList(growable: false);
    final List<AniListTag> spoilerTags = tags
        .where((AniListTag tag) => tag.isMediaSpoiler || tag.isGeneralSpoiler)
        .toList(growable: false);
    final List<AniListExternalLink> links =
        bundle?.externalLinks ?? const <AniListExternalLink>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x2,
          ),
          child: Column(
            children: <Widget>[
              for (int index = 0; index < rows.length; index++) ...<Widget>[
                if (index > 0) Divider(color: palette.divider, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.x3,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(
                        width: 104,
                        child: Text(
                          rows[index][0],
                          style: AppText.listSubtitle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          rows[index][1],
                          style: AppText.rowSubtitle.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (generalTags.isNotEmpty || spoilerTags.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x4),
          Text('Tags', style: AppText.railTitle),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final AniListTag tag in generalTags)
                Chip(label: Text(tag.name)),
              if (_showSpoilers)
                for (final AniListTag tag in spoilerTags)
                  Chip(
                    label: Text(tag.name),
                    avatar: const Icon(Icons.visibility_off_outlined, size: 14),
                  ),
            ],
          ),
          if (spoilerTags.isNotEmpty)
            TextButton(
              key: const ValueKey<String>('detail-spoiler-tags'),
              onPressed: () => setState(() => _showSpoilers = !_showSpoilers),
              child: Text(
                _showSpoilers
                    ? 'Hide spoiler tags'
                    : 'Show ${spoilerTags.length} spoiler tag${spoilerTags.length == 1 ? '' : 's'}',
              ),
            ),
        ],
        if (links.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.x4),
          Text('Official links', style: AppText.railTitle),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final AniListExternalLink link in links.take(8))
                ActionChip(
                  key: ValueKey<String>('detail-link-${link.site ?? link.url}'),
                  avatar: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: Text(link.site ?? 'Official site'),
                  onPressed: () => _openLink(link.url),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            'Official links open in your browser. MOVEXA does not stream or '
            'download from them.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpacing.x4),
        Text(
          tmdb != null || NetworkAllowlist.isTmdbId(widget.entry.id)
              ? 'Metadata provided by TMDB'
              : bundle == null || !NetworkAllowlist.isAniListId(widget.entry.id)
                  ? 'Metadata provided by the MOVEXA local catalogue.'
                  : 'Metadata provided by AniList.',
          key: const ValueKey<String>('detail-metadata-footer'),
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
