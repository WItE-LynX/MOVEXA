import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/home/home_screen.dart';
import '../../features/library/my_list_screen.dart';
import '../../features/profiles/profile_home_screen.dart';
import '../../features/sources/sources_screen.dart';
import '../diagnostics/frame_timing_recorder.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import '../ui/guest_login_gate.dart';
import '../ui/press_scale.dart';
import '../ui/shell_dock.dart';
import 'app_route.dart';
import 'dock_visibility.dart';

/// Fixed four-tab shell with the reference glass dock and a separate round
/// section-switcher button.
class RootShell extends StatefulWidget {
  const RootShell({super.key, this.initialTab = AppRoute.s04Home});

  static final GlobalKey<RootShellState> rootShellKey =
      GlobalKey<RootShellState>();

  final AppRoute initialTab;

  @override
  State<RootShell> createState() => RootShellState();
}

class RootShellState extends State<RootShell> {
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();

  late AppRoute _selected;
  final DockVisibilityController _dockVisibility = DockVisibilityController();
  bool _startupApplied = false;
  Timer? _exitTimer;
  OverlayEntry? _exitOverlay;
  bool _exitArmed = false;

  @override
  void initState() {
    super.initState();
    _selected = dockTabByRoute(widget.initialTab)?.route ?? AppRoute.s04Home;
    if (kProfileMode) {
      FrameTimingRecorder.instance.setScenario(
        'tab-${dockTabByRoute(_selected)?.id ?? 'home'}',
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dockVisibility.enabled = AppSettingsScope.of(context).collapseDockOnScroll;
    _dockVisibility.collapseAfter =
        MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction;
    if (_startupApplied) return;
    _startupApplied = true;
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings == null || widget.initialTab != AppRoute.s04Home) return;
    final String choice =
        settings.getPref<String>('app.startTab', 'Remember last');
    final String label = choice == 'Remember last'
        ? settings.getPref<String>('app.startTab.last', 'Home')
        : choice;
    final AppRoute? route = switch (label) {
      'Home' => AppRoute.s04Home,
      'My List' => AppRoute.s06MyList,
      'Sources' => AppRoute.s16Sources,
      'Profile' => AppRoute.s38ProfileHome,
      _ => null,
    };
    final AppRoute? dockRoute =
        route == null ? null : dockTabByRoute(route)?.route;
    if (dockRoute != null && dockRoute != _selected) {
      _selected = dockRoute;
    }
  }

  bool isTabVisible(AppRoute route) => dockTabByRoute(route) != null;

  /// F1: keeps the selected tab and Home's chrome in sync. IndexedStack keeps
  /// Home alive, so selecting its tab must explicitly restore the top bar.
  void _onTabSelected(AppRoute route) {
    _dockVisibility.expand();
    // A tab change is a deliberate "stay in the app" action. Clear an armed
    // exit so a later back press always starts a fresh popup instead of
    // exiting on what the viewer thinks is the first press.
    _exitTimer?.cancel();
    if (_exitArmed) {
      _dismissExitPopup();
      setState(() => _exitArmed = false);
    }
    if (_selected != route) {
      setState(() => _selected = route);
    }
    final String? label = dockTabByRoute(route)?.label;
    if (label != null) {
      // Remember-last is only read on the next launch; writing it must not
      // notify the whole settings tree and rebuild the shell on every tab tap.
      AppSettingsScope.maybeRead(context)
          ?.setPrefStringQuiet('app.startTab.last', label);
    }
    if (kProfileMode) {
      FrameTimingRecorder.instance.setScenario(
        'tab-${dockTabByRoute(route)?.id ?? 'home'}',
      );
    }
    if (route == AppRoute.s04Home) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _homeKey.currentState?.onTabShown();
      });
    }
  }

  /// Selects a dock tab. Returns false when the route is not a dock tab, so
  /// callers can push it as a normal route instead.
  bool select(AppRoute route) {
    final DockTabInfo? tab = dockTabByRoute(route);
    if (tab == null) return false;
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((Route<dynamic> route) => route.isFirst);
    }
    _onTabSelected(route);
    return true;
  }

  void _selectTab(DockTabInfo tab) {
    AppHaptics.selection(context);
    _dockVisibility.expand();
    if (_selected == tab.route) {
      if (tab.route == AppRoute.s04Home) {
        _homeKey.currentState?.scrollToTop();
      }
      return;
    }
    _onTabSelected(tab.route);
  }

  void _openSections() {
    AppHaptics.selection(context);
    _dockVisibility.expand();
    if (_selected != AppRoute.s04Home) {
      _onTabSelected(AppRoute.s04Home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _homeKey.currentState?.openSwitcher();
      });
      return;
    }
    _homeKey.currentState?.openSwitcher();
  }

  void _setDockCollapsed(bool value) {
    _dockVisibility.setCollapsed(value);
  }

  /// Android back: leave pushed routes normally, return to Home from another
  /// dock tab, then require a second press before the shell exits.
  void _onBack() {
    if (_selected != AppRoute.s04Home) {
      _onTabSelected(AppRoute.s04Home);
      return;
    }
    if (_exitArmed) {
      _exitTimer?.cancel();
      _dismissExitPopup();
      SystemNavigator.pop();
      return;
    }
    setState(() => _exitArmed = true);
    _exitTimer?.cancel();
    _exitTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _exitArmed = false);
      _dismissExitPopup();
    });
    _showExitPopup();
  }

  /// Floating "Press back again to exit" popup. A SnackBar works like a toast
  /// but sits inside the Scaffold, so it could be hidden behind the glass dock
  /// and it stole the second back press on some OEM skins. An OverlayEntry is
  /// purely visual and never intercepts input.
  void _showExitPopup() {
    _dismissExitPopup();
    final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext context) {
        return Positioned(
          left: 0,
          right: 0,
          bottom: 96,
          child: IgnorePointer(
            child: SafeArea(
              child: Center(
                child: TweenAnimationBuilder<double>(
                  duration: AppDurations.fast,
                  curve: Curves.easeOut,
                  tween: Tween<double>(begin: 0, end: 1),
                  builder: (
                    BuildContext context,
                    double value,
                    Widget? child,
                  ) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 8),
                        child: child,
                      ),
                    );
                  },
                  child: Material(
                    key: const ValueKey<String>('exit-confirm-popup'),
                    color: AppColors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x4,
                        vertical: AppSpacing.x2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.glassStrong,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.dockGlassBorder),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(
                            color: AppColors.dockGlassShadow,
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.exit_to_app_rounded,
                            size: AppSizes.iconSmall,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Text(
                            'Press back again to exit',
                            style: AppText.rowLabel.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    _exitOverlay = entry;
    overlay.insert(entry);
  }

  void _dismissExitPopup() {
    _exitOverlay?.remove();
    _exitOverlay = null;
  }

  @override
  void dispose() {
    _exitTimer?.cancel();
    _dismissExitPopup();
    _dockVisibility.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final DockTabInfo selectedTab =
        dockTabByRoute(_selected) ?? dockTabInfos.first;
    final int selectedIndex = dockTabInfos.indexWhere(
      (DockTabInfo tab) => tab.id == selectedTab.id,
    );
    final int effectiveIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        _onBack();
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _dockVisibility.onScroll,
          child: DockVisibilityScope(
            controller: _dockVisibility,
            child: IndexedStack(
              index: effectiveIndex,
              children: <Widget>[
                for (int index = 0; index < dockTabInfos.length; index++)
                  TickerMode(
                    enabled: index == effectiveIndex,
                    child: KeyedSubtree(
                      key: ValueKey<String>(dockTabInfos[index].id),
                      child: _screenForTab(dockTabInfos[index]),
                    ),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: AppSizes.dockBottomMargin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.dockSideInset,
            ),
            child: ListenableBuilder(
              listenable: _dockVisibility,
              builder: (BuildContext context, Widget? child) {
                return ShellDock(
                  selectedId: dockTabInfos[effectiveIndex].id,
                  onSelect: _selectTab,
                  onMenu: _openSections,
                  showLabels: false,
                  collapsed: _dockVisibility.collapsed,
                  reduceMotion: settings.motionDisabled,
                  glassIntensity: settings.glassIntensity,
                  performanceMode: settings.performanceModeOn,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _screenForTab(DockTabInfo tab) {
    switch (tab.id) {
      case 'home':
        return HomeScreen(
          key: _homeKey,
          onDockCollapsedChanged:
              AppSettingsScope.of(context).collapseDockOnScroll
                  ? _setDockCollapsed
                  : null,
        );
      case 'myList':
        return const GuestAccountGate(
          gateKey: ValueKey<String>('guest-login-gate-myList'),
          buttonKey: ValueKey<String>('guest-login-button-myList'),
          title: 'Log in to view My List',
          message: 'Guest mode keeps one local profile on this device. Log in '
              'to open your saved titles, history and custom lists.',
          icon: Icons.bookmark_border_rounded,
          child: MyListScreen(isTab: true),
        );
      case 'sources':
        return const SourcesScreen(isTab: true);
      case 'profile':
        return const GuestAccountGate(
          gateKey: ValueKey<String>('guest-login-gate-profile'),
          buttonKey: ValueKey<String>('guest-login-button-profile'),
          title: 'Log in to view your profile',
          message: 'Guest mode keeps one local profile on this device. Log in '
              'to open your profile dashboard, stats and account details.',
          icon: Icons.person_outline_rounded,
          child: ProfileHomeScreen(),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
