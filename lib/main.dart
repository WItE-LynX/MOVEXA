import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/settings/app_settings.dart';
import 'core/ui/fullscreen_landscape.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kProfileMode) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final double refreshRate =
        views.isEmpty ? 60 : views.first.display.refreshRate;
    FrameTimingRecorder.instance.start(refreshRate: refreshRate);
  }
  await SystemChrome.setPreferredOrientations(
    FullscreenLandscape.portraitOrientations,
  );
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  runApp(MovexaApp(settings: AppSettingsController(prefs)));
}
