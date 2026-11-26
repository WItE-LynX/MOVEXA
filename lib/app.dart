import 'package:flutter/material.dart';

import 'core/navigation/root_shell.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';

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
            theme: AppTheme.dark(
              accent: settings.accent,
              amoled: settings.amoled,
              fontFamily: settings.fontFamily == 'System'
                  ? null
                  : settings.fontFamily,
            ),
            home: home ?? RootShell(key: RootShell.rootShellKey),
          ),
        );
      },
    );
  }
}
