import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/navigation/app_page_transitions.dart';
import 'core/services/app_cache.dart';

import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/services/launcher_icon.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'features/companions/companion_overlay.dart';
import 'features/startup/splash_screen.dart';

class MovexaApp extends StatefulWidget {
  const MovexaApp({
    super.key,
    required this.settings,
    this.home,
    this.companionMotion = true,
  });

  final AppSettingsController settings;
  final Widget? home;

  /// Tests hold the companion on one frame so `pumpAndSettle` cannot chase a
  /// perpetual ticker. Production keeps the default.
  final bool companionMotion;

  @override
  State<MovexaApp> createState() => _MovexaAppState();
}

class _MovexaAppState extends State<MovexaApp> with WidgetsBindingObserver {
  late final CompanionRouteTracker _companionTracker = CompanionRouteTracker();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Switch the launcher alias only after the user has left MOVEXA. Disabling
    // the alias that launched the current task while it is still foreground
    // would finish the task, so the preview must be allowed to play first.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(LauncherIcon.apply(widget.settings.appFace));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = widget.settings;
    return AnimatedBuilder(
      animation: settings,
      builder: (BuildContext context, Widget? child) {
        AppCache.applyImageLimit(
          settings.getPref<String>('app.cacheSize', '512 MB'),
        );
        final Brightness platform =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final bool light = settings.themeMode == AppThemeMode.light ||
            (settings.themeMode == AppThemeMode.system &&
                platform == Brightness.light);
        final List<NavigatorObserver> observers = <NavigatorObserver>[
          if (kProfileMode) FrameTimingNavigatorObserver(),
          _companionTracker,
        ];
        return AppSettingsScope(
          settings: settings,
          child: MaterialApp(
            title: 'MOVEXA',
            debugShowCheckedModeBanner: false,
            navigatorKey: _navigatorKey,
            navigatorObservers: observers,
            theme: AppTheme.build(
              light: light,
              dim: settings.dim,
              amoled: settings.amoled,
              accent: settings.accent,
              accentSecond: settings.accentSecond,
              gradientAccent: settings.gradientAccent,
              surfaceStyle: settings.surfaceStyle,
              cardStyle: settings.cardStyle,
              corners: settings.cornerStyle,
              posterCorner: settings.posterCorner,
              density: settings.textDensity,
              textScale: settings.textScale,
              glassIntensity: settings.glassIntensity,
              glassTint: settings.glassTintColor,
              fontFamily:
                  settings.fontFamily == 'System' ? null : settings.fontFamily,
              highContrast: settings.getPref<bool>('app.highContrast', false),
              boldText: settings.getPref<bool>('app.boldText', false),
              largeTapTargets:
                  settings.getPref<bool>('app.largeTapTargets', false),
            ).copyWith(
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: <TargetPlatform, PageTransitionsBuilder>{
                  TargetPlatform.android: AppPageTransitionsBuilder(),
                  TargetPlatform.iOS: AppPageTransitionsBuilder(),
                  TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
                  TargetPlatform.linux: AppPageTransitionsBuilder(),
                  TargetPlatform.macOS: AppPageTransitionsBuilder(),
                  TargetPlatform.windows: AppPageTransitionsBuilder(),
                },
              ),
            ),
            builder: (BuildContext context, Widget? child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(settings.textScale),
                ),
                child: CompanionOverlay(
                  tracker: _companionTracker,
                  motionEnabled: widget.companionMotion,
                  navigatorKey: _navigatorKey,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: widget.home ?? const SplashScreen(),
          ),
        );
      },
    );
  }
}
