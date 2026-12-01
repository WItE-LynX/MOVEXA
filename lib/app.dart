import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'features/startup/splash_screen.dart';

class MovexaApp extends StatelessWidget {
  const MovexaApp({
    super.key,
    required this.settings,
    this.home,
  });

  final AppSettingsController settings;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (BuildContext context, Widget? child) {
        final Brightness platform =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final bool light = settings.themeMode == AppThemeMode.light ||
            (settings.themeMode == AppThemeMode.system &&
                platform == Brightness.light);
        return AppSettingsScope(
          settings: settings,
          child: MaterialApp(
            title: 'MOVEXA',
            debugShowCheckedModeBanner: false,
            navigatorObservers: kProfileMode
                ? <NavigatorObserver>[FrameTimingNavigatorObserver()]
                : const <NavigatorObserver>[],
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
            ),
            builder: (BuildContext context, Widget? child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(settings.textScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: home ?? const SplashScreen(),
          ),
        );
      },
    );
  }
}
