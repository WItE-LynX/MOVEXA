import 'package:flutter/material.dart';

import '../../features/home/home_screen.dart';
import '../../features/profiles/profile_picker_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../theme/app_theme.dart';
import 'app_route.dart';
import 'route_stub_screen.dart';

/// Fixed five-tab shell. P2-D09 removes tab hiding and reordering.
class RootShell extends StatefulWidget {
  const RootShell({super.key, this.initialTab = AppRoute.s04Home});

  static final GlobalKey<RootShellState> rootShellKey =
      GlobalKey<RootShellState>();

  final AppRoute initialTab;

  @override
  State<RootShell> createState() => RootShellState();
}

class RootShellState extends State<RootShell> {
  late AppRoute _selected;

  @override
  void initState() {
    super.initState();
    _selected = dockTabByRoute(widget.initialTab)?.route ?? AppRoute.s04Home;
  }

  bool isTabVisible(AppRoute route) => dockTabByRoute(route) != null;

  /// Selects a dock tab. Returns false when the route is not a dock tab, so
  /// callers can push it as a normal route instead.
  bool select(AppRoute route) {
    final DockTabInfo? tab = dockTabByRoute(route);
    if (tab == null) return false;
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((Route<dynamic> route) => route.isFirst);
    }
    if (_selected != route) {
      setState(() => _selected = route);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final DockTabInfo selectedTab =
        dockTabByRoute(_selected) ?? dockTabInfos.first;
    final int selectedIndex = dockTabInfos.indexWhere(
      (DockTabInfo tab) => tab.id == selectedTab.id,
    );
    final int effectiveIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return Scaffold(
      backgroundColor: palette.bg,
      extendBody: true,
      body: IndexedStack(
        index: effectiveIndex,
        children: <Widget>[
          for (final DockTabInfo tab in dockTabInfos)
            KeyedSubtree(
              key: ValueKey<String>(tab.id),
              child: _screenForTab(tab),
            ),
        ],
      ),
      bottomNavigationBar: _Dock(
        tabs: dockTabInfos,
        selectedId: dockTabInfos[effectiveIndex].id,
        onSelect: (DockTabInfo tab) {
          setState(() => _selected = tab.route);
        },
      ),
    );
  }

  Widget _screenForTab(DockTabInfo tab) {
    switch (tab.id) {
      case 'home':
        return const HomeScreen();
      case 'search':
        return const RouteStubScreen(
          route: AppRoute.s05Search,
          isTab: true,
        );
      case 'myList':
        return const RouteStubScreen(
          route: AppRoute.s06MyList,
          isTab: true,
        );
      case 'profile':
        return const ProfilePickerScreen(isTab: true);
      case 'settings':
        return const SettingsScreen();
      default:
        return const SizedBox.shrink();
    }
  }
}

class _Dock extends StatelessWidget {
  const _Dock({
    required this.tabs,
    required this.selectedId,
    required this.onSelect,
  });

  final List<DockTabInfo> tabs;
  final String selectedId;
  final ValueChanged<DockTabInfo> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSizes.dockBottomMargin),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
        child: SizedBox(
          height: AppSizes.dockHeight,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.dockWidth),
              child: Container(
                height: AppSizes.dockHeight,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: palette.divider),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    children: <Widget>[
                      for (final DockTabInfo tab in tabs)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: tab.id == selectedId,
                            label: tab.label,
                            child: Tooltip(
                              message: tab.label,
                              child: InkWell(
                                key: ValueKey<String>('dock-${tab.id}'),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                onTap: () => onSelect(tab),
                                child: SizedBox(
                                  height: AppSizes.dockHeight,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: AppDurations.fast,
                                      curve: AppCurves.standard,
                                      width: AppSizes.dockItemWidth,
                                      height: AppSizes.dockActiveHeight,
                                      decoration: BoxDecoration(
                                        color: tab.id == selectedId
                                            ? palette.accent
                                            : AppColors.transparent,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                      ),
                                      child: Center(
                                        child: _DockIcon(
                                          tab: tab,
                                          color: tab.id == selectedId
                                              ? palette.onAccent
                                              : palette.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
  }
}

class _DockIcon extends StatelessWidget {
  const _DockIcon({required this.tab, required this.color});

  final DockTabInfo tab;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final IconData? icon = tab.icon;
    if (icon != null) {
      return Icon(icon, size: AppSizes.dockIcon, color: color);
    }
    return Image.asset(
      tab.asset!,
      width: AppSizes.dockIcon,
      height: AppSizes.dockIcon,
      color: color,
    );
  }
}
