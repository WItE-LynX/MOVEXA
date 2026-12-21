import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/content/rail_catalogue.dart';
import '../../core/diagnostics/tmdb_diagnostics.dart';
import '../../core/library/library_models.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/network/artwork_cache.dart';
import '../../core/network/hero_artwork.dart';
import '../../core/progress/progress_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_providers.dart';
import '../catalogue/data/title_resolver.dart';
import '../detail/title_detail_screen.dart';
import '../library/save_to_list_sheet.dart';
import '../metadata/data/metadata_service.dart';
import '../metadata/data/tmdb_queries.dart';
import '../sources/source_host.dart';
import '../sources/source_language_harvester.dart';
import '../discovery/see_all_screen.dart';
import '../senpai/senpai_screen.dart';
import '../settings/content_language_sheet.dart';
import '../settings/streaming_provider_screen.dart';
import 'data/mock_home_repository.dart';
import 'models/home_models.dart';
import 'widgets/content_row.dart';
import 'widgets/continue_row.dart';
import 'widgets/hero_carousel.dart';
import 'widgets/home_sheets.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/quick_actions.dart';
import 'widgets/section_switcher.dart';
import 'widgets/streaming_row.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository = const MockHomeRepository(),
    this.onDockCollapsedChanged,
    this.clock,
  });

  final MockHomeRepository repository;

  /// Optional clock injection for tests that verify the periodic Home row
  /// rotation across days.
  final DateTime Function()? clock;

  /// CR-07: the shell collapses the glass pill once the Home feed scrolls
  /// past the hero. The shell owns the animation; Home only reports the state.
  final ValueChanged<bool>? onDockCollapsedChanged;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final PageController _heroController = PageController();
  final ScrollController _homeScrollController = ScrollController();

  ContentType _activeType = ContentType.movieTv;
  HomeFeed? _feed;
  Object? _error;
  bool _loading = true;
  bool _initialized = false;
  bool _reduceMotion = false;
  bool _kidsMode = false;
  bool _adultMode = false;
  final ValueNotifier<bool> _topBarVisible = ValueNotifier<bool>(true);
  bool _dockCollapsed = false;
  bool _languageSheetShown = false;
  bool _heroInView = true;
  int _heroIndex = 0;
  Timer? _heroTimer;

  /// CR-74: TMDB chip results, keyed `railId:chipId`. Kept only while Home is
  /// alive; the underlying HTTP layer owns the 12-hour list cache.
  final Map<String, List<HomeRowItem>> _remoteChipItems =
      <String, List<HomeRowItem>>{};
  final Set<String> _remoteChipLoading = <String>{};
  final Map<String, String> _remoteChipErrors = <String, String>{};

  bool get _remoteMovieTv =>
      _activeType == ContentType.movieTv &&
      MetadataService.instance.moviesOnline;

  /// Test hook: the carousel clock stops while the hero is off screen.
  @visibleForTesting
  bool get heroTimerActive => _heroTimer != null;

  @override
  void initState() {
    super.initState();
    RailFilterStore.revision.addListener(_onRailFilterChanged);
  }

  void _onRailFilterChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController settings = AppSettingsScope.of(context);
    _reduceMotion = settings.motionDisabled || settings.performanceModeOn;
    final bool kidsMode = settings.profileKidsMode;
    final bool adultMode = settings.showsAdultContent;
    if (!_initialized) {
      _initialized = true;
      _activeType = settings.contentType;
      _kidsMode = kidsMode;
      _adultMode = adultMode;
      _load();
    } else if (_activeType != settings.contentType ||
        _kidsMode != kidsMode ||
        _adultMode != adultMode) {
      _activeType = settings.contentType;
      _kidsMode = kidsMode;
      _adultMode = adultMode;
      _load();
    }
    _syncTimer();
    _maybeShowLanguageSheet(settings);
  }

  void _maybeShowLanguageSheet(AppSettingsController settings) {
    if (_languageSheetShown || !settings.contentLanguagePromptPending) return;
    _languageSheetShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showContentLanguageSheet(context, firstLaunch: true).then((_) {
        // Swiping the sheet away is treated as Skip so it never nags again.
        if (!mounted || !settings.contentLanguagePromptPending) return;
        settings.skipContentLanguage();
      });
    });
  }

  @override
  void dispose() {
    RailFilterStore.revision.removeListener(_onRailFilterChanged);
    _heroTimer?.cancel();
    _topBarVisible.dispose();
    _heroController.dispose();
    _homeScrollController.dispose();
    super.dispose();
  }

  /// Opens the four-section glass switcher. Called by the shell hamburger.
  Future<void> openSwitcher() async {
    if (!mounted) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    await showSectionSwitcher(
      context,
      selectedMode: _activeType,
      onSelectMode: settings.setContentType,
      onOpenSenpai: () => AppNavigator.pushScreen(
        context,
        const SenpaiScreen(),
      ),
    );
  }

  /// F1: called by the shell whenever Home becomes the visible tab. The Home
  /// tab is kept alive in an IndexedStack, so a bar hidden before the tab
  /// switch would otherwise stay hidden at offset 0.
  void onTabShown() {
    if (!mounted) return;
    if (!_topBarVisible.value) {
      _topBarVisible.value = true;
    }
    if (_dockCollapsed) {
      _dockCollapsed = false;
      widget.onDockCollapsedChanged?.call(false);
    }
    // Returning to Home must restart the hero clock even if the tab was
    // scrolled down when it was left. Without this a paused timer stayed off.
    if (_homeScrollController.hasClients) {
      final double heroLimit =
          MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction;
      _heroInView = _homeScrollController.offset < heroLimit;
    }
    _syncTimer();
  }

  /// Returns Home to the top and restores the top bar and dock.
  void scrollToTop() {
    if (!_topBarVisible.value) {
      _topBarVisible.value = true;
    }
    if (_dockCollapsed) {
      _dockCollapsed = false;
      widget.onDockCollapsedChanged?.call(false);
    }
    if (_homeScrollController.hasClients && _homeScrollController.offset > 0) {
      _homeScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    if (showLoading) _remoteChipItems.clear();
    _remoteChipLoading.clear();
    _remoteChipErrors.clear();
    final bool live = MetadataService.instance.canServe(_activeType);
    try {
      HomeFeed? networkFeed = await MetadataService.instance.home(
        _activeType,
        kidsMode: _kidsMode,
        adultMode: _adultMode,
      );
      if (!mounted) return;
      if (networkFeed == null && live) {
        // The token is configured and Online metadata is on, so an empty
        // result is a failure, not a reason to pretend the user is offline.
        // Keep an existing feed (cached data stays visible) and show the
        // retry state only when there is nothing to fall back to.
        TmdbDiagnostics.rail(
          railId: 'home',
          chipId: 'all',
          state: 'error',
          reason: 'live-feed-unavailable',
        );
        setState(() {
          _loading = false;
          if (_feed == null) _error = const _LiveMetadataError();
        });
        _syncTimer();
        return;
      }
      final bool sampleFallback = !live;
      if (sampleFallback) {
        TmdbDiagnostics.rail(
          railId: 'home',
          chipId: 'all',
          state: 'fallback-to-SAMPLE',
          reason: _activeType == ContentType.movieTv
              ? 'token-missing-or-offline'
              : 'type-not-live',
        );
      }
      final HomeFeed feed = networkFeed ??
          await widget.repository.load(
            _activeType,
            kidsMode: _kidsMode,
            adultMode: _adultMode,
          );
      if (!mounted) return;
      _topBarVisible.value = true;
      setState(() {
        _feed = feed;
        _error = null;
        _loading = false;
        _heroIndex = 0;
        _heroInView = true;
        _dockCollapsed = false;
      });
      // Hand the visible catalogue to the background language harvester. It
      // sweeps titles while the viewer browses, so a later language choice
      // has real source evidence to show instead of waiting for a scan.
      if (SourceHost.supported && !feed.mode.isReading) {
        final AppSettingsController settings = AppSettingsScope.of(context);
        SourceLanguageHarvester.forSettings(settings).offerCatalogue(
          feed.mode,
          <MediaTitle>[
            ...feed.heroes,
            for (final HomeRow row in feed.rows)
              for (final HomeRowItem item in row.items) item.title,
          ],
        );
      }
      widget.onDockCollapsedChanged?.call(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Warm only the next hero. The current page is already loading its own
        // art, and downloading three `original` backdrops at once starved the
        // visible rail posters on a slow connection.
        ArtworkCache.precacheAll(
          context,
          feed.heroes.skip(1).take(1).map(
                (MediaTitle title) => HeroArtwork.resolved(
                  banner: title.bannerUrl,
                  poster: title.posterUrl,
                ),
              ),
          width: HeroArtwork.decodeWidth(context),
          height: HeroArtwork.decodeHeight(
            context,
            MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction,
          ),
          policy: ResizeImagePolicy.fit,
        );
        // The upcoming rail used to be prefetched eagerly from here. That queued
        // twenty off-screen w500 posters ahead of the visible Now Playing row,
        // which is why posters looked late on the A21s. Its own PrefetchingList
        // now starts the warm-up as soon as the rail scrolls into view.
        if (_heroController.hasClients) {
          _heroController.jumpToPage(0);
        }
        if (showLoading && _homeScrollController.hasClients) {
          _homeScrollController.jumpTo(0);
        }
      });
      _syncTimer();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
      _syncTimer();
    }
  }

  Future<void> _refresh() => _load(showLoading: false);

  void _syncTimer() {
    final HomeFeed? feed = _feed;
    final bool shouldRun =
        _heroInView && feed != null && feed.heroes.length > 1;
    if (kDebugMode || kProfileMode) {
      debugPrint(
        'MOVEXA_HERO sync run=$shouldRun view=$_heroInView '
        'reduce=$_reduceMotion heroes=${feed?.heroes.length ?? 0} '
        'active=${_heroTimer?.isActive ?? false}',
      );
    }
    if (!shouldRun) {
      _heroTimer?.cancel();
      _heroTimer = null;
      return;
    }
    // didChangeDependencies fires for theme, insets and settings changes. Do
    // not restart an already-running clock, otherwise a frequent notifier can
    // keep pushing the next tick past five seconds forever.
    if (_heroTimer?.isActive ?? false) return;
    _heroTimer = Timer.periodic(AppDurations.heroRotation, (Timer timer) {
      _advanceHero();
    });
  }

  /// Rotates the hero once. Reduce motion / performance mode only changes the
  /// transition (jump instead of slide); it must never stop the titles from
  /// changing, which is what the old `_reduceMotion` guard did.
  void _advanceHero() {
    if (!mounted) return;
    final HomeFeed? current = _feed;
    if (current == null || current.heroes.length < 2) return;
    if (!_heroController.hasClients) {
      if (kDebugMode || kProfileMode) {
        debugPrint('MOVEXA_HERO skip reason=no-clients');
      }
      return;
    }
    if (!_heroController.position.hasContentDimensions) {
      if (kDebugMode || kProfileMode) {
        debugPrint('MOVEXA_HERO skip reason=no-dimensions');
      }
      return;
    }
    final int page = _heroController.page?.round() ?? _heroIndex;
    final int next = (page + 1) % current.heroes.length;
    // Advance the cursor now; onPageChanged still corrects it after a manual
    // swipe. Without this an interrupted animation would retry the same page
    // on every tick.
    _heroIndex = next;
    if (kDebugMode || kProfileMode) {
      debugPrint(
        'MOVEXA_HERO tick page=$page next=$next '
        'animate=${!_reduceMotion}',
      );
    }
    if (_reduceMotion) {
      _heroController.jumpToPage(next);
      return;
    }
    unawaited(
      _heroController
          .animateToPage(
            next,
            duration: AppDurations.slow,
            curve: AppCurves.standard,
          )
          .then((_) {
        if (kDebugMode || kProfileMode) {
          debugPrint('MOVEXA_HERO moved page=$next');
        }
      }).catchError((Object error) {
        // A swipe or rebuild can cancel the animation; the next tick retries.
        if (kDebugMode || kProfileMode) {
          debugPrint('MOVEXA_HERO cancelled page=$next error=$error');
        }
      }),
    );
  }

  void _onScroll(ScrollNotification notification) {
    // The hero is a horizontal PageView inside Home. Its scroll notifications
    // bubble here; treating their page offset as vertical scroll collapsed the
    // dock after an auto-rotation. Only the outer vertical feed drives chrome.
    if (notification.metrics.axis != Axis.vertical) return;
    // F1: offset 0 always means the bar is visible, even when the final
    // notification is a scroll-end rather than a scroll-update.
    if (notification.metrics.pixels <= 0 && !_topBarVisible.value) {
      _topBarVisible.value = true;
    }
    if (notification is! ScrollUpdateNotification) return;
    final double delta = notification.scrollDelta ?? 0;
    if (delta.abs() < 2) return;
    final bool shouldShow = delta < 0 || notification.metrics.pixels <= 0;
    if (shouldShow != _topBarVisible.value) {
      _topBarVisible.value = shouldShow;
    }

    // CR-07: collapse only after the hero has left the screen; any upward
    // scroll (or returning to the top) brings the pill back.
    final double heroLimit =
        MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction;
    // CR-63(c): the hero used to rotate forever, even while the user was
    // reading rails far below it, which caused periodic raster spikes. The
    // clock pauses once the hero leaves the viewport and restarts on return.
    final bool heroInView = notification.metrics.pixels < heroLimit;
    if (heroInView != _heroInView) {
      _heroInView = heroInView;
      _syncTimer();
    }
    bool collapsed = _dockCollapsed;
    if (notification.metrics.pixels <= 0) {
      collapsed = false;
    } else if (delta > 0 && notification.metrics.pixels > heroLimit) {
      collapsed = true;
    } else if (delta < 0) {
      collapsed = false;
    }
    if (collapsed != _dockCollapsed) {
      _dockCollapsed = collapsed;
      widget.onDockCollapsedChanged?.call(collapsed);
    }
  }

  Future<void> _editList(MediaTitle media) async {
    final CatalogueEntry entry = MockCatalogue.entryFor(media.id) ??
        CatalogueEntry(contentType: _activeType, title: media);
    final bool changed = await showSaveToListSheet(context, entry);
    if (!mounted || !changed) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('My List updated · ${media.title}')),
    );
  }

  Future<void> _openInfo(MediaTitle media) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool wantsStatus = await showMediaInfoSheet(
      context,
      media,
      status: settings.statusFor(media.id)?.label,
    );
    if (!mounted || !wantsStatus) return;
    await _editList(media);
  }

  void _openDetail(MediaTitle media, {String? heroTag}) {
    // Live AniList titles are not in the local sample catalogue; build a
    // synthetic entry from the mapped title so Home/hero rails open S29 like
    // Search does instead of the route placeholder.
    final CatalogueEntry entry = MockCatalogue.entryFor(media.id) ??
        CatalogueEntry(contentType: _activeType, title: media);
    final AppSettingsController settings = AppSettingsScope.of(context);
    AppNavigator.pushScreen(
      context,
      TitleDetailScreen(
        entry: entry,
        heroTag: heroTag,
        resumeProgress: settings.progressForTitle(entry.id),
      ),
    );
  }

  HomeRow? _continueRow(AppSettingsController settings) {
    final List<HomeRowItem> items = <HomeRowItem>[];
    for (final ProgressEntry progress
        in settings.continueProgressFor(_activeType)) {
      final CatalogueEntry? entry = resolveCatalogueEntry(
        settings,
        progress.titleId,
        contentType: progress.contentType,
      );
      if (entry == null || entry.contentType != _activeType) continue;
      if (!_adultMode && entry.title.adultRated) continue;
      items.add(
        HomeRowItem(
          entry.title,
          progress: progress.percent,
          subtitle: '${progress.unit} · '
              '${(progress.percent * 100).round()}%',
        ),
      );
      if (items.length == 10) break;
    }
    if (items.isEmpty) return null;
    return HomeRow(
      id: 'continue',
      title: _activeType.continueLabel,
      items: items,
    );
  }

  Future<void> _removeFromContinue(HomeRowItem item) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Remove from ${_activeType.continueLabel}?'),
          content: Text(
            '${item.title.title} stays in your library. Only the saved '
            'position is removed.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey<String>('continue-remove-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return;
    settings.removeProgress(item.title.id);
  }

  void _openSeeAll(HomeRow row) {
    final bool live = MetadataService.instance.canServe(_activeType);
    final bool remote = _remoteMovieTv;
    final String? chipId =
        live ? RailFilterStore.selectedIdFor(_activeType, row.id) : null;
    final List<HomeRowItem> shownItems =
        live && chipId != null && chipId != 'all'
            ? _remoteChipItems['${row.id}:$chipId'] ?? row.items
            : row.items;
    // Recommended For You is a personalised subset, so its See All must show
    // that subset rather than the whole catalogue for the rail's base filter.
    final bool local = !remote &&
        row.id != 'recommended' &&
        row.items.isNotEmpty &&
        row.items.every(
          (HomeRowItem item) => MockCatalogue.entryFor(item.title.id) != null,
        );
    final List<CatalogueEntry> entries;
    if (local) {
      entries = <CatalogueEntry>[
        for (final MediaTitle title in railTitlesFor(
          _activeType,
          row.id,
          MockCatalogue.forType(
            _activeType,
            kidsMode: _kidsMode,
            adultMode: _adultMode,
          ),
        ))
          CatalogueEntry(contentType: _activeType, title: title),
      ];
    } else {
      entries = <CatalogueEntry>[
        for (final HomeRowItem item in shownItems)
          CatalogueEntry(contentType: _activeType, title: item.title),
      ];
    }
    AppNavigator.pushScreen(
      context,
      SeeAllScreen(
        title: row.title,
        entries: entries,
        type: _activeType,
        railId: row.id,
        filterKey: 's11:${_activeType.name}:${row.id}',
        remote: remote,
        tmdbChipId: chipId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      body: Stack(
        children: <Widget>[
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              _onScroll(notification);
              return false;
            },
            child: _buildContent(context, settings),
          ),
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _topBarVisible,
              builder: (BuildContext context, bool visible, Widget? child) {
                return HomeTopBar(
                  visible: visible,
                  reduceMotion: _reduceMotion,
                  onLogo: scrollToTop,
                  onDownload: () =>
                      AppNavigator.push(context, AppRoute.s07Downloads),
                  onNotifications: () =>
                      AppNavigator.push(context, AppRoute.s14Subscriptions),
                  onSearch: () =>
                      AppNavigator.push(context, AppRoute.s05Search),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppSettingsController settings,
  ) {
    if (_loading) {
      return const _HomeLoading();
    }
    if (_error != null) {
      final bool live = MetadataService.instance.canServe(_activeType);
      return AppRefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 96,
            bottom: AppSizes.shellBottomInset,
          ),
          children: <Widget>[
            SizedBox(
              height: AppSizes.homeStateHeight,
              child: AppErrorView(
                title: live ? 'Live catalogue didn’t load' : 'Home didn’t load',
                message: live
                    ? 'The metadata service could not be reached. Your saved '
                        'data is untouched; check the connection and retry.'
                    : 'The local demo feed could not be read. Nothing was '
                        'sent over the network.',
                onRetry: _load,
              ),
            ),
          ],
        ),
      );
    }

    final HomeFeed? feed = _feed;
    if (feed == null || feed.isEmpty) {
      return AppRefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 96,
            bottom: AppSizes.shellBottomInset,
          ),
          children: <Widget>[
            SizedBox(
              height: AppSizes.homeStateHeight,
              child: AppEmptyView(
                icon: Icons.explore_off_outlined,
                title: 'Nothing to watch yet',
                message: 'Your Home feed is empty. Refresh to load the local '
                    'demo catalogue again.',
                actionLabel: 'Refresh',
                onAction: _load,
              ),
            ),
          ],
        ),
      );
    }

    final List<HomeRow> posterRows = _orderedRows(feed, settings);
    final HomeRow? continueRow = _continueRow(settings);

    return AppRefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        key: const ValueKey<String>('home-scroll'),
        controller: _homeScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        // Build the next rail slightly before it enters the viewport so its
        // first four images can decode while the rail is still off screen.
        scrollCacheExtent: ScrollCacheExtent.pixels(700),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Stack(
              children: <Widget>[
                HeroCarousel(
                  items: feed.heroes,
                  controller: _heroController,
                  index: _heroIndex,
                  reduceMotion: _reduceMotion,
                  // Auto Performance mode may lower the transition cost, but
                  // the owner's slow poster drift should still run. Only an
                  // explicit Reduce motion / Animation off choice freezes it.
                  artworkMotion: !settings.motionDisabled,
                  bottomInset: AppSizes.heroQuickActionsBand,
                  onPageChanged: (int page) {
                    // The dots listen to the controller; rebuilding nine rails
                    // on a page change was a measurable build spike.
                    _heroIndex = page;
                  },
                  onOpen: (MediaTitle title) => _openDetail(
                    title,
                    heroTag: _reduceMotion ? null : 'home-hero-${title.id}',
                  ),
                  onInfo: _openInfo,
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: QuickActions(
                    bottomPadding: 12,
                    items: <QuickActionItem>[
                      QuickActionItem(
                        id: 'schedule',
                        label: 'Schedule & lists',
                        icon: Icons.calendar_month_rounded,
                        onTap: () =>
                            AppNavigator.push(context, AppRoute.s13ListsHub),
                      ),
                      QuickActionItem(
                        id: 'genres',
                        label: 'Genres',
                        icon: Icons.sell_outlined,
                        artIndex: 0,
                        onTap: () =>
                            AppNavigator.push(context, AppRoute.s10Genres),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (kDebugMode && !MetadataService.instance.canServe(_activeType))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  0,
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                ),
                child: Row(
                  children: <Widget>[
                    MetaPill(
                      label: 'SAMPLE catalogue',
                      icon: Icons.science_outlined,
                      color: AppPalette.of(context).textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          if (_activeType == ContentType.movieTv)
            SliverToBoxAdapter(
              child: StreamingRow(
                providers: kFeaturedStreamingProviders,
                onOpen: (StreamingProvider provider) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(name: 's91'),
                      builder: (_) =>
                          StreamingProviderScreen(provider: provider),
                    ),
                  );
                },
                onSeeAll: () =>
                    AppNavigator.push(context, AppRoute.s52StreamingServices),
              ),
            ),
          if (continueRow != null)
            SliverToBoxAdapter(
              child: ContinueRow(
                row: continueRow,
                type: _activeType,
                onOpen: _openDetail,
                onSeeAll: () => AppNavigator.push(context, AppRoute.s08History),
                onRemove: _removeFromContinue,
              ),
            ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) =>
                  _railRow(posterRows[index], settings),
              childCount: posterRows.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 4)),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSizes.shellBottomInset),
          ),
        ],
      ),
    );
  }

  Widget _railRow(HomeRow row, AppSettingsController settings) {
    final DateTime now = widget.clock?.call() ?? DateTime.now();
    final List<MediaTitle> railTitles = <MediaTitle>[
      for (final HomeRowItem item in row.items) item.title,
    ];
    final bool remote = MetadataService.instance.canServe(_activeType);
    final bool tmdb = _activeType == ContentType.movieTv;
    final List<RailSegment> segments;
    if (remote && tmdb) {
      segments = <RailSegment>[
        for (final TmdbChipSpec spec in tmdbChipsFor(row.id))
          RailSegment(id: spec.id, label: spec.label),
      ];
    } else if (remote) {
      // AniList rails keep the full CR-57/58 chip set. A chip is a live
      // provider query, so it stays visible even when the rail's first page
      // has no local match for it.
      segments = <RailSegment>[
        for (final RailChip chip
            in railById(_activeType, row.id)?.chips ?? const <RailChip>[])
          RailSegment.fromChip(chip),
      ];
    } else {
      segments = railSegmentsForRail(
        _activeType,
        row.id,
        railTitles,
        now: now,
      );
    }
    RailSegment selected = const RailSegment(id: 'all', label: 'All');
    if (segments.isNotEmpty) {
      final String? stored = RailFilterStore.selectedIdFor(_activeType, row.id);
      selected = segments.firstWhere(
        (RailSegment segment) => segment.id == stored,
        orElse: () => segments.first,
      );
    }
    List<HomeRowItem> items;
    String chipKey = '${row.id}:${selected.id}';
    ContentFilters chipFilters = const ContentFilters();
    if (remote) {
      if (selected.isMix) {
        // CR-74: Recommended For You uses the genres of the local library
        // when they are known, and falls back to the live trending rail.
        final List<String> localGenres = row.id == 'recommended'
            ? _localLibraryGenres(settings)
            : const <String>[];
        if (localGenres.isNotEmpty) {
          chipKey = 'recommended:library';
          chipFilters = ContentFilters(genres: localGenres.toSet());
          final List<HomeRowItem>? cached = _remoteChipItems[chipKey];
          if (cached != null) {
            items = cached;
          } else {
            _scheduleRemoteChip(
              row.id,
              'all',
              filters: chipFilters,
              cacheKey: chipKey,
            );
            items = const <HomeRowItem>[];
          }
        } else {
          items = row.items;
        }
      } else {
        final List<HomeRowItem>? cached = _remoteChipItems[chipKey];
        if (cached != null) {
          items = cached;
        } else {
          // Never show the unfiltered rail under a different chip: request
          // the real query and keep the row empty until it arrives.
          _scheduleRemoteChip(row.id, selected.id);
          items = const <HomeRowItem>[];
        }
      }
    } else {
      items = selected.isMix
          ? row.items
          : row.items
              .where(
                (HomeRowItem item) => selected.matches(item.title),
              )
              .toList(growable: false);
    }
    // Every row and every chip rotates its visible window every few days.
    // The pool is already limited to the rail/chip's own predicate, so a
    // Classic row only cycles classics and a Trending chip stays trending.
    final RailDefinition? rotationRail = railById(_activeType, row.id);
    final List<MediaTitle> rotatedTitles = rotateHomeRailTitles(
      <MediaTitle>[for (final HomeRowItem item in items) item.title],
      seed: '${remote ? 'live' : 'local'}:${_activeType.name}:${row.id}:'
          '${selected.id}:${chipKey.endsWith(':library') ? 'library' : 'rail'}',
      sort: rotationRail?.sort ?? RailSort.featured,
      now: now,
    );
    items = <HomeRowItem>[
      for (final MediaTitle title in rotatedTitles) HomeRowItem(title),
    ];
    final String? chipError = remote ? _remoteChipErrors[chipKey] : null;
    final String? rowError =
        remote && selected.id == 'all' && row.status == HomeRowStatus.error
            ? row.error
            : null;
    final bool loading =
        remote && items.isEmpty && _remoteChipLoading.contains(chipKey);
    return ContentRow(
      row: HomeRow(id: row.id, title: row.title, items: items),
      type: _activeType,
      showTitle: settings.showPosterTitle,
      showRating: settings.showPosterRating,
      segments: segments,
      segment: selected,
      loading: loading,
      error: chipError ?? rowError,
      applySegmentFilter: !remote,
      centered: railById(_activeType, row.id)?.centered ?? false,
      onRetry: () {
        if (!remote) {
          _load();
          return;
        }
        if (chipError != null) {
          _retryRemoteChip(
            row.id,
            selected.isMix ? 'all' : selected.id,
            filters: chipFilters,
            cacheKey: chipKey,
          );
        } else {
          _load(showLoading: false);
        }
      },
      onSegmentChanged: (RailSegment segment) {
        RailFilterStore.select(_activeType, row.id, segment.id);
        if (remote && !segment.isMix) {
          _scheduleRemoteChip(row.id, segment.id);
        }
      },
      onOpen: _openDetail,
      onSeeAll: () => _openSeeAll(row),
    );
  }

  void _retryRemoteChip(
    String railId,
    String chipId, {
    ContentFilters filters = const ContentFilters(),
    String? cacheKey,
  }) {
    final String key = cacheKey ?? '$railId:$chipId';
    _remoteChipErrors.remove(key);
    if (mounted) setState(() {});
    _scheduleRemoteChip(
      railId,
      chipId,
      filters: filters,
      cacheKey: cacheKey,
      force: true,
    );
  }

  void _scheduleRemoteChip(
    String railId,
    String chipId, {
    ContentFilters filters = const ContentFilters(),
    String? cacheKey,
    bool force = false,
  }) {
    final String key = cacheKey ?? '$railId:$chipId';
    if (_remoteChipItems.containsKey(key)) return;
    if (!force && _remoteChipErrors.containsKey(key)) return;
    if (!_remoteChipLoading.add(key)) return;
    if (force) _remoteChipErrors.remove(key);
    TmdbDiagnostics.rail(
      railId: railId,
      chipId: chipId,
      state: 'loading',
    );
    MetadataService.instance
        .railResult(
      railId,
      chipId: chipId,
      type: _activeType,
      kidsMode: _kidsMode,
      adultMode: _adultMode,
      filters: filters,
    )
        .then((({List<MediaTitle> items, bool ok}) result) {
      if (!mounted) return;
      if (!result.ok) {
        TmdbDiagnostics.rail(
          railId: railId,
          chipId: chipId,
          state: 'error',
          reason: 'request-failed',
        );
        setState(() {
          _remoteChipLoading.remove(key);
          _remoteChipErrors[key] = 'request-failed';
        });
        return;
      }
      TmdbDiagnostics.rail(
        railId: railId,
        chipId: chipId,
        state: result.items.isEmpty ? 'empty' : 'ok',
        itemCount: result.items.length,
        reason: result.items.isEmpty ? 'no-visible-results' : null,
      );
      setState(() {
        _remoteChipLoading.remove(key);
        _remoteChipErrors.remove(key);
        _remoteChipItems[key] = <HomeRowItem>[
          for (final MediaTitle title in result.items) HomeRowItem(title),
        ];
      });
    }).catchError((Object error) {
      if (!mounted) return;
      TmdbDiagnostics.rail(
        railId: railId,
        chipId: chipId,
        state: 'error',
        reason: error.runtimeType.toString(),
      );
      setState(() {
        _remoteChipLoading.remove(key);
        _remoteChipErrors[key] = error.runtimeType.toString();
      });
    });
  }

  /// CR-74: the most common TMDB-recognised genres across saved Movies &
  /// Series. Unknown local genres are ignored rather than sent to TMDB.
  List<String> _localLibraryGenres(AppSettingsController settings) {
    return rankTmdbLibraryGenres(<List<String>>[
      for (final LibraryEntry entry in settings.libraryEntries)
        if (entry.contentType == ContentType.movieTv)
          resolveCatalogueEntry(
            settings,
            entry.titleId,
            contentType: entry.contentType,
          )?.title.genres ??
              const <String>[],
    ]);
  }

  List<HomeRow> _orderedRows(
    HomeFeed feed,
    AppSettingsController settings,
  ) {
    final Map<String, HomeRow> byId = <String, HomeRow>{
      for (final HomeRow row in feed.rows) row.id: row,
    };
    final Map<String, MediaTitle> poolById = <String, MediaTitle>{
      for (final HomeRow row in feed.rows)
        for (final HomeRowItem item in row.items) item.title.id: item.title,
    };
    final List<HomeRow> rows = <HomeRow>[];
    for (final String id in settings.homeRowsOrderFor(_activeType)) {
      if (settings.homeRowsHiddenFor(_activeType).contains(id)) continue;
      final HomeRow? row = byId[id];
      if (row == null) continue;
      if (id == 'recommended') {
        rows.add(
          _recommendedRow(
            row,
            settings,
            poolById.values.toList(growable: false),
          ),
        );
      } else {
        rows.add(row);
      }
    }
    return rows;
  }

  /// CR-58: Recommended For You uses the genres and kinds in the local
  /// library. With no library yet it falls back to the Trending row.
  HomeRow _recommendedRow(
    HomeRow fallback,
    AppSettingsController settings,
    List<MediaTitle> pool,
  ) {
    final Set<String> genres = <String>{};
    final Set<String> kinds = <String>{};
    final Map<String, MediaTitle> byId = <String, MediaTitle>{
      for (final MediaTitle title in pool) title.id: title,
    };
    for (final LibraryEntry entry in settings.libraryEntries) {
      if (entry.contentType != _activeType) continue;
      final MediaTitle? match = byId[entry.titleId];
      if (match == null) continue;
      genres.addAll(match.genres);
      if (match.kind.isNotEmpty) kinds.add(match.kind);
    }
    if (genres.isEmpty && kinds.isEmpty) {
      return fallback;
    }
    final List<MediaTitle> scored = pool
        .where(
          (MediaTitle title) =>
              title.genres.any(genres.contains) ||
              (title.kind.isNotEmpty && kinds.contains(title.kind)),
        )
        .toList(growable: false)
      ..sort((MediaTitle a, MediaTitle b) {
        int score(MediaTitle title) {
          int value = title.genres.where(genres.contains).length * 2;
          if (kinds.contains(title.kind)) value += 2;
          return value;
        }

        final int byScore = score(b).compareTo(score(a));
        if (byScore != 0) return byScore;
        return b.rating.compareTo(a.rating);
      });
    if (scored.isEmpty) return fallback;
    return HomeRow(
      id: fallback.id,
      title: fallback.title,
      items: <HomeRowItem>[
        for (final MediaTitle title in scored) HomeRowItem(title),
      ],
    );
  }
}

class _LiveMetadataError {
  const _LiveMetadataError();
}

class _HomeLoading extends StatelessWidget {
  const _HomeLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSizes.shellBottomInset),
      children: <Widget>[
        SkeletonBox(
          height:
              MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction,
          radius: 0,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            28,
          ),
          child: Row(
            children: const <Widget>[
              Expanded(
                child: SkeletonBox(
                  height: AppSizes.quickTileHeight,
                  radius: AppSizes.quickTileRadius,
                ),
              ),
              SizedBox(width: AppSizes.quickTileGap),
              Expanded(
                child: SkeletonBox(
                  height: AppSizes.quickTileHeight,
                  radius: AppSizes.quickTileRadius,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
          child: Row(
            children: const <Widget>[
              SkeletonBox(width: 170, height: 24),
              Spacer(),
              SkeletonBox(width: 56, height: 16),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: AppSizes.continueCardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
            ),
            itemCount: 3,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSizes.continueCardGap),
            itemBuilder: (BuildContext context, int index) => const SkeletonBox(
              width: AppSizes.continueCardWidth,
              height: AppSizes.continueCardHeight,
              radius: AppSizes.continueCardRadius,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
          child: Row(
            children: const <Widget>[
              SkeletonBox(width: 190, height: 24),
              Spacer(),
              SkeletonBox(width: 56, height: 16),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: AppSizes.posterHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
            ),
            itemCount: 4,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSizes.posterGap),
            itemBuilder: (BuildContext context, int index) => const SkeletonBox(
              width: AppSizes.posterWidth,
              height: AppSizes.posterHeight,
              radius: AppSizes.posterRadius,
            ),
          ),
        ),
      ],
    );
  }
}
