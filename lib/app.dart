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
        return AppSettingsScope(
          settings: settings,
          child: MaterialApp(
            title: 'MOVEXA',
            debugShowCheckedModeBanner: false,
            navigatorObservers: kProfileMode
                ? <NavigatorObserver>[FrameTimingNavigatorObserver()]
                : const <NavigatorObserver>[],
            theme: AppTheme.dark(
              accent: settings.accent,
              amoled: settings.amoled,
              fontFamily:
                  settings.fontFamily == 'System' ? null : settings.fontFamily,
            ),
            home: home ?? const SplashScreen(),
          ),
        );
      },
    );
  }
}
