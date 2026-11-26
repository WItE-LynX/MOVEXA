import 'package:flutter/material.dart';

import '../../features/home/home_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'app_route.dart';
import 'root_shell.dart';
import 'route_stub_screen.dart';

/// Single navigation entry point for Phase 1.
///
/// Root tabs are selected in the shell when visible; every other route is a
/// MaterialPageRoute, matching the handoff’s “no named routes” rule.
class AppNavigator {
  AppNavigator._();

  static void push(BuildContext context, AppRoute route) {
    if (route.isRootTab) {
      final RootShellState? shell = RootShell.rootShellKey.currentState;
      if (shell != null && shell.select(route)) {
        return;
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screenFor(route)),
    );
  }

  static Widget screenFor(AppRoute route) {
    switch (route) {
      case AppRoute.s04Home:
        return const HomeScreen();
      case AppRoute.s40Settings:
        return const SettingsScreen();
      default:
        return RouteStubScreen(route: route);
    }
  }
}
