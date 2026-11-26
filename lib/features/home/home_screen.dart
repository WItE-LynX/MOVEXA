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
import 'widgets/hero_carousel.dart';
import 'widgets/home_sheets.dart';
import 'widgets/quick_actions.dart';
import 'widgets/streaming_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository = const MockHomeRepository(),
  });

  final MockHomeRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _heroController = PageController();
  final ScrollController _homeScrollController = ScrollController();
  final Map<String, String> _listStatuses = <String, String>{};

  ContentMode _mode = ContentMode.anime;
  HomeFeed? _feed;
  Object? _error;
  bool _loading = true;
  bool _reduceMotion = false;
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
        curve: Curves.easeOut,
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
    });
    _load();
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
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'MOVEXA',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.barTitle.copyWith(letterSpacing: 2.2),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Sources',
            onPressed: () =>
                AppNavigator.push(context, AppRoute.s17BuiltInSources),
            icon: Icon(
              Icons.layers_outlined,
              color: palette.textPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Search',
            onPressed: () => AppNavigator.push(context, AppRoute.s05Search),
            icon: Image.asset(
              'assets/icons/search.png',
              width: 22,
              height: 22,
              color: palette.textPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Downloads',
            onPressed: () => AppNavigator.push(context, AppRoute.s07Downloads),
            icon: Image.asset(
              'assets/icons/download.png',
              width: 22,
              height: 22,
              color: palette.textPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Subscriptions',
            onPressed: () =>
                AppNavigator.push(context, AppRoute.s14Subscriptions),
            icon: Icon(
              Icons.notifications_none_rounded,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          _ModeChips(mode: _mode, onChanged: _onModeChanged),
          Expanded(child: _buildContent(context, settings)),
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
          padding: const EdgeInsets.only(bottom: 120),
          children: <Widget>[
            SizedBox(
              height: 420,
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
          padding: const EdgeInsets.only(bottom: 120),
          children: <Widget>[
            SizedBox(
              height: 420,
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
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: const ValueKey<String>('home-scroll'),
        controller: _homeScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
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
            onList: _editList,
            savedIds: _listStatuses.keys.toSet(),
          ),
          const SizedBox(height: AppSpacing.x4),
          QuickActions(
            items: <QuickActionItem>[
              QuickActionItem(
                label: 'Genres',
                subtitle: 'Browse by mood',
                icon: Icons.grid_view_rounded,
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s10Genres),
              ),
              QuickActionItem(
                label: 'Schedule & lists',
                subtitle: 'Airing calendar',
                asset: 'assets/icons/calendar-days.png',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s13ListsHub),
              ),
              QuickActionItem(
                label: 'Downloads',
                subtitle: 'Offline library',
                asset: 'assets/icons/download.png',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s07Downloads),
              ),
              QuickActionItem(
                label: 'Streaming',
                subtitle: 'Provider catalogues',
                icon: Icons.live_tv_outlined,
                onTap: () => AppNavigator.push(
                  context,
                  AppRoute.s52StreamingServices,
                ),
              ),
            ],
          ),
          StreamingBanner(
            onTap: () =>
                AppNavigator.push(context, AppRoute.s52StreamingServices),
          ),
          for (final HomeRow row in rows)
            ContentRow(
              row: row,
              style: settings.posterStyle,
              showTitle: settings.showPosterTitle,
              showRating: settings.showPosterRating,
              savedIds: _listStatuses.keys.toSet(),
              onOpen: _openDetail,
              onBookmark: _editList,
              onSeeAll: () =>
                  AppNavigator.push(context, AppRoute.s11SeeAll),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
            ),
            child: Text(
              'All titles and artwork in this build are fictional. The Home '
              'feed is local mock data; no network request is made.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: AppPalette.of(context).textTertiary,
              ),
            ),
          ),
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

class _ModeChips extends StatelessWidget {
  const _ModeChips({required this.mode, required this.onChanged});

  final ContentMode mode;
  final ValueChanged<ContentMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x1,
          AppSpacing.pageInset,
          AppSpacing.x2,
        ),
        itemCount: ContentMode.values.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.x2),
        itemBuilder: (BuildContext context, int index) {
          final ContentMode item = ContentMode.values[index];
          return ChoiceChip(
            key: ValueKey<String>('mode-${item.name}'),
            label: Text(item.label),
            selected: item == mode,
            showCheckmark: false,
            onSelected: (_) => onChanged(item),
          );
        },
      ),
    );
  }
}

class _HomeLoading extends StatelessWidget {
  const _HomeLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x2,
        AppSpacing.pageInset,
        120,
      ),
      children: <Widget>[
        const SkeletonBox(height: 440, radius: AppRadius.dialog),
        const SizedBox(height: AppSpacing.x5),
        Row(
          children: const <Widget>[
            Expanded(child: SkeletonBox(height: 76, radius: AppRadius.card)),
            SizedBox(width: AppSpacing.x3),
            Expanded(child: SkeletonBox(height: 76, radius: AppRadius.card)),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: const <Widget>[
            Expanded(child: SkeletonBox(height: 76, radius: AppRadius.card)),
            SizedBox(width: AppSpacing.x3),
            Expanded(child: SkeletonBox(height: 76, radius: AppRadius.card)),
          ],
        ),
        const SizedBox(height: AppSpacing.x5),
        const SkeletonBox(height: 24, width: 160),
        const SizedBox(height: AppSpacing.x3),
        SizedBox(
          height: 188,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.x3),
            itemBuilder: (BuildContext context, int index) =>
                const SkeletonBox(width: 112, height: 168),
          ),
        ),
        const SizedBox(height: AppSpacing.x5),
        const SkeletonBox(height: 24, width: 190),
        const SizedBox(height: AppSpacing.x3),
        SizedBox(
          height: 188,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.x3),
            itemBuilder: (BuildContext context, int index) =>
                const SkeletonBox(width: 112, height: 168),
          ),
        ),
      ],
    );
  }
}
