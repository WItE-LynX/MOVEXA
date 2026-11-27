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
import 'widgets/home_drawer.dart';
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

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final PageController _heroController = PageController();
  final ScrollController _homeScrollController = ScrollController();
  final Map<String, String> _listStatuses = <String, String>{};

  late final AnimationController _drawerController;
  late final Animation<Offset> _drawerAnimation;

  ContentMode _mode = ContentMode.anime;
  HomeFeed? _feed;
  Object? _error;
  bool _loading = true;
  bool _reduceMotion = false;
  bool _topBarVisible = true;
  bool _edgeDragging = false;
  int _heroIndex = 0;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();
    _drawerController = AnimationController(
      vsync: this,
      duration: AppDurations.drawer,
      reverseDuration: AppDurations.drawer,
    );
    _drawerAnimation = Tween<Offset>(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _drawerController, curve: AppCurves.drawer),
    );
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
    _drawerController.dispose();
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
    });
    _load();
  }

  void _openDrawer() {
    _drawerController.forward();
  }

  void _closeDrawer() {
    _drawerController.reverse();
  }

  void _selectMode(ContentMode mode) {
    _closeDrawer();
    _onModeChanged(mode);
  }

  void _showLaterPhase(String section) {
    _closeDrawer();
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
          Column(
            children: <Widget>[
              _HomeTopBar(
                visible: _topBarVisible,
                reduceMotion: _reduceMotion,
                onOpenDrawer: _openDrawer,
                onSearch: () =>
                    AppNavigator.push(context, AppRoute.s05Search),
                onNotifications: () =>
                    AppNavigator.push(context, AppRoute.s14Subscriptions),
                onChat: () => AppNavigator.push(context, AppRoute.s72ChatList),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification notification) {
                    _onScroll(notification);
                    return false;
                  },
                  child: _buildContent(context, settings),
                ),
              ),
            ],
          ),
          _buildDrawer(context),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: AppSizes.edgeSwipeWidth,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (DragStartDetails details) {
                _edgeDragging = _drawerController.value == 0;
              },
              onHorizontalDragUpdate: (DragUpdateDetails details) {
                if (!_edgeDragging || _drawerController.isAnimating) return;
                _drawerController.value = (_drawerController.value +
                        details.delta.dx / AppSizes.drawerWidth)
                    .clamp(0.0, 1.0);
              },
              onHorizontalDragEnd: (DragEndDetails details) {
                if (!_edgeDragging) return;
                _edgeDragging = false;
                if (_drawerController.value >= 0.5) {
                  _drawerController.forward();
                } else {
                  _drawerController.reverse();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return AnimatedBuilder(
      animation: _drawerController,
      builder: (BuildContext context, Widget? child) {
        final bool closed = _drawerController.value == 0;
        if (closed) return const SizedBox.shrink();
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: FadeTransition(
                opacity: _drawerController,
                child: GestureDetector(
                  onTap: _closeDrawer,
                  child: const ColoredBox(color: AppColors.scrim),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: SlideTransition(
                position: _drawerAnimation,
                child: HomeDrawer(
                  selectedMode: _mode,
                  onSelectMode: _selectMode,
                  onUnavailable: _showLaterPhase,
                  onClose: _closeDrawer,
                ),
              ),
            ),
          ],
        );
      },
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
          padding: const EdgeInsets.only(bottom: 120),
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
          if (feed.watchList.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            ContentRow(
              key: const ValueKey<String>('home-watch-list'),
              row: HomeRow(
                id: 'watchList',
                title: 'Watch List',
                items: feed.watchList,
              ),
              style: PosterStyle.wide,
              showTitle: settings.showPosterTitle,
              showRating: settings.showPosterRating,
              savedIds: _listStatuses.keys.toSet(),
              onOpen: _openDetail,
              onBookmark: _editList,
              onSeeAll: () =>
                  AppNavigator.push(context, AppRoute.s08History),
            ),
          ],
          const SizedBox(height: AppSpacing.x2),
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

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.visible,
    required this.reduceMotion,
    required this.onOpenDrawer,
    required this.onSearch,
    required this.onNotifications,
    required this.onChat,
  });

  final bool visible;
  final bool reduceMotion;
  final VoidCallback onOpenDrawer;
  final VoidCallback onSearch;
  final VoidCallback onNotifications;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SafeArea(
      bottom: false,
      child: ClipRect(
        child: AnimatedSize(
          duration: reduceMotion ? Duration.zero : AppDurations.fast,
          curve: AppCurves.standard,
          alignment: Alignment.topCenter,
          child: visible
              ? Container(
                  key: const ValueKey<String>('home-top-bar'),
                  height: AppSizes.appBarHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    border: Border(
                      bottom: BorderSide(color: palette.divider),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Tooltip(
                        message: 'Open sections',
                        child: InkWell(
                          key: const ValueKey<String>('home-logo'),
                          borderRadius: BorderRadius.circular(AppRadius.small),
                          onTap: onOpenDrawer,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.x2),
                            child: Container(
                              width: AppSizes.topBarMark,
                              height: AppSizes.topBarMark,
                              decoration: BoxDecoration(
                                color: palette.accent,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.optical,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'M',
                                style: AppText.caption.copyWith(
                                  color: palette.onAccent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      _TopBarAction(
                        tooltip: 'Search',
                        onTap: onSearch,
                        icon: Image.asset(
                          'assets/icons/search.png',
                          width: AppSizes.dockIcon,
                          height: AppSizes.dockIcon,
                          color: palette.textPrimary,
                        ),
                      ),
                      _TopBarAction(
                        tooltip: 'Notifications',
                        onTap: onNotifications,
                        icon: Icon(
                          Icons.notifications_none_rounded,
                          color: palette.textPrimary,
                        ),
                      ),
                      _TopBarAction(
                        tooltip: 'Chat',
                        onTap: onChat,
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: palette.textPrimary,
                            ),
                            Positioned(
                              right: -1,
                              top: -1,
                              child: Container(
                                width: AppSizes.unreadDot,
                                height: AppSizes.unreadDot,
                                decoration: BoxDecoration(
                                  color: palette.danger,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
      ),
    );
  }
}

class _TopBarAction extends StatelessWidget {
  const _TopBarAction({
    required this.tooltip,
    required this.onTap,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      constraints: const BoxConstraints(
        minWidth: AppSizes.topBarAction,
        minHeight: AppSizes.topBarAction,
      ),
      icon: icon,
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
        const SkeletonBox(
          height: AppSizes.homeHeroHeight,
          radius: AppRadius.dialog,
        ),
        const SizedBox(height: AppSpacing.x5),
        Row(
          children: const <Widget>[
            Expanded(
              child: SkeletonBox(
                height: AppSizes.homeSkeletonTileHeight,
                radius: AppRadius.card,
              ),
            ),
            SizedBox(width: AppSpacing.x3),
            Expanded(
              child: SkeletonBox(
                height: AppSizes.homeSkeletonTileHeight,
                radius: AppRadius.card,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: const <Widget>[
            Expanded(
              child: SkeletonBox(
                height: AppSizes.homeSkeletonTileHeight,
                radius: AppRadius.card,
              ),
            ),
            SizedBox(width: AppSpacing.x3),
            Expanded(
              child: SkeletonBox(
                height: AppSizes.homeSkeletonTileHeight,
                radius: AppRadius.card,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x5),
        const SkeletonBox(
          height: AppSizes.homeSkeletonLabelHeight,
          width: AppSizes.homeSkeletonLabelWidth,
        ),
        const SizedBox(height: AppSpacing.x3),
        SizedBox(
          height: AppSizes.homeSkeletonRowHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.x3),
            itemBuilder: (BuildContext context, int index) => const SkeletonBox(
              width: AppSizes.homeSkeletonPosterWidth,
              height: AppSizes.homeSkeletonPosterHeight,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x5),
        const SkeletonBox(
          height: AppSizes.homeSkeletonLabelHeight,
          width: AppSizes.homeSkeletonLabelWideWidth,
        ),
        const SizedBox(height: AppSpacing.x3),
        SizedBox(
          height: AppSizes.homeSkeletonRowHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.x3),
            itemBuilder: (BuildContext context, int index) => const SkeletonBox(
              width: AppSizes.homeSkeletonPosterWidth,
              height: AppSizes.homeSkeletonPosterHeight,
            ),
          ),
        ),
      ],
    );
  }
}
