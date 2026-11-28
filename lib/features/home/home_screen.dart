import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/state_views.dart';
import 'data/mock_home_repository.dart';
import 'models/home_models.dart';
import 'widgets/content_row.dart';
import 'widgets/continue_row.dart';
import 'widgets/hero_carousel.dart';
import 'widgets/home_sheets.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/quick_actions.dart';
import 'widgets/section_switcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository = const MockHomeRepository(),
  });

  final MockHomeRepository repository;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final PageController _heroController = PageController();
  final ScrollController _homeScrollController = ScrollController();
  final Map<String, String> _listStatuses = <String, String>{};

  ContentMode _mode = ContentMode.anime;
  HomeFeed? _feed;
  Object? _error;
  bool _loading = true;
  bool _reduceMotion = false;
  bool _topBarVisible = true;
  int _heroIndex = 0;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppSettingsScope.of(context).reduceMotion;
    _syncTimer();
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();
    _homeScrollController.dispose();
    super.dispose();
  }

  /// Opens the six-section glass switcher. Called by the shell hamburger.
  Future<void> openSwitcher() async {
    if (!mounted) return;
    await showSectionSwitcher(
      context,
      selectedMode: _mode,
      onSelectMode: _onModeChanged,
      onUnavailable: _showLaterPhase,
    );
  }

  /// Returns Home to the top and restores the top bar.
  void scrollToTop() {
    if (!_topBarVisible) {
      setState(() => _topBarVisible = true);
    }
    if (_homeScrollController.hasClients &&
        _homeScrollController.offset > 0) {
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
    try {
      final HomeFeed feed = await widget.repository.load(_mode);
      if (!mounted) return;
      setState(() {
        _feed = feed;
        _error = null;
        _loading = false;
        _heroIndex = 0;
        _topBarVisible = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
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
    _heroTimer?.cancel();
    _heroTimer = null;
    final HomeFeed? feed = _feed;
    if (_reduceMotion || feed == null || feed.heroes.length < 2) return;
    _heroTimer = Timer.periodic(AppDurations.heroRotation, (Timer timer) {
      if (!mounted || !_heroController.hasClients) return;
      final HomeFeed? current = _feed;
      if (current == null || current.heroes.isEmpty) return;
      final int next = (_heroIndex + 1) % current.heroes.length;
      _heroController.animateToPage(
        next,
        duration: AppDurations.slow,
        curve: AppCurves.standard,
      );
    });
  }

  void _onModeChanged(ContentMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _feed = null;
      _error = null;
      _loading = true;
      _heroIndex = 0;
      _topBarVisible = true;
    });
    _load();
  }

  void _showLaterPhase(String section) {
    if (!mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$section arrive in a later phase.'),
      ),
    );
  }

  void _onScroll(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification) return;
    final double delta = notification.scrollDelta ?? 0;
    if (delta.abs() < 2) return;
    final bool shouldShow = delta < 0 || notification.metrics.pixels <= 0;
    if (shouldShow == _topBarVisible) return;
    setState(() => _topBarVisible = shouldShow);
  }

  Future<void> _editList(MediaTitle media) async {
    final String? result = await showListStatusSheet(
      context,
      media,
      currentStatus: _listStatuses[media.id],
    );
    if (!mounted || result == null) return;
    setState(() {
      if (result.isEmpty) {
        _listStatuses.remove(media.id);
      } else {
        _listStatuses[media.id] = result;
      }
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.isEmpty
              ? 'Removed from My List'
              : 'My List · ${media.title} · $result',
        ),
      ),
    );
  }

  Future<void> _openInfo(MediaTitle media) async {
    final bool wantsStatus = await showMediaInfoSheet(
      context,
      media,
      status: _listStatuses[media.id],
    );
    if (!mounted || !wantsStatus) return;
    await _editList(media);
  }

  void _openDetail(MediaTitle media) {
    AppNavigator.push(context, AppRoute.s29Detail);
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
            child: HomeTopBar(
              visible: _topBarVisible,
              reduceMotion: _reduceMotion,
              onLogo: scrollToTop,
              onDownload: () =>
                  AppNavigator.push(context, AppRoute.s07Downloads),
              onNotifications: () =>
                  AppNavigator.push(context, AppRoute.s14Subscriptions),
              onSearch: () => AppNavigator.push(context, AppRoute.s05Search),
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
      return RefreshIndicator(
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
                title: 'Home didn’t load',
                message: 'The local demo feed could not be read. Nothing was '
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
      return RefreshIndicator(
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

    final List<HomeRow> rows = _orderedRows(feed, settings);
    HomeRow? continueRow;
    final List<HomeRow> posterRows = <HomeRow>[];
    for (final HomeRow row in rows) {
      if (row.id == 'continue') {
        continueRow = row;
      } else {
        posterRows.add(row);
      }
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: const ValueKey<String>('home-scroll'),
        controller: _homeScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSizes.shellBottomInset),
        children: <Widget>[
          HeroCarousel(
            items: feed.heroes,
            controller: _heroController,
            index: _heroIndex,
            onPageChanged: (int page) {
              setState(() => _heroIndex = page);
            },
            onOpen: _openDetail,
            onInfo: _openInfo,
          ),
          QuickActions(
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
          if (continueRow != null)
            ContinueRow(
              row: continueRow,
              onOpen: _openDetail,
              onSeeAll: () =>
                  AppNavigator.push(context, AppRoute.s08History),
            ),
          for (final HomeRow row in posterRows)
            ContentRow(
              row: row,
              showTitle: settings.showPosterTitle,
              showRating: settings.showPosterRating,
              onOpen: _openDetail,
              onSeeAll: () =>
                  AppNavigator.push(context, AppRoute.s11SeeAll),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  List<HomeRow> _orderedRows(
    HomeFeed feed,
    AppSettingsController settings,
  ) {
    final Map<String, HomeRow> byId = <String, HomeRow>{
      for (final HomeRow row in feed.rows) row.id: row,
    };
    final List<HomeRow> rows = <HomeRow>[];
    for (final String id in settings.homeRowsOrder) {
      if (settings.homeRowsHidden.contains(id)) continue;
      final HomeRow? row = byId[id];
      if (row != null) rows.add(row);
    }
    return rows;
  }
}

class _HomeLoading extends StatelessWidget {
  const _HomeLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSizes.shellBottomInset),
      children: <Widget>[
        const SkeletonBox(
          height: AppSizes.heroHeight,
          radius: 0,
        ),
        const SizedBox(
          height: AppSizes.heroDotsHeight,
          child: Center(
            child: SkeletonBox(width: 84, height: 4, radius: 2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            12,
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
