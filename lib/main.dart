import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/diagnostics/device_profile.dart';
import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/settings/app_settings.dart';
import 'core/ui/fullscreen_landscape.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  double refreshRate = 60;
  if (kProfileMode) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    refreshRate = views.isEmpty ? 60 : views.first.display.refreshRate;
    if (!refreshRate.isFinite || refreshRate <= 0) refreshRate = 60;
    FrameTimingRecorder.instance.start(refreshRate: refreshRate);
  }
  await SystemChrome.setPreferredOrientations(
    FullscreenLandscape.portraitOrientations,
  );
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final AppSettingsController settings = AppSettingsController(prefs);
  // Batch A4 follow-up (5 December 2026): live AniList is switched off at the
  // owner's request. `MetadataService` stays unconfigured, so Home, Search,
  // Genres and details use the local placeholder catalogue and the exact
  // CR-57/CR-58 rail order. Restore live metadata by re-adding the AniList
  // provider wiring that was removed here; no other layer changed.
  if (kProfileMode) {
    FrameTimingRecorder.instance.onSample = (FrameTimingSummary summary) {
      settings.noteFrameSummary(
        jankyPercent: summary.jankyPercent,
        totalP90Ms: summary.totalP90,
        budgetMs: 1000 / refreshRate,
      );
      debugPrint(
        'MOVEXA_PERF scenario="${FrameTimingRecorder.instance.scenario}" '
        'janky=${summary.jankyPercent.toStringAsFixed(1)} '
        'p90=${summary.totalP90.toStringAsFixed(2)} '
        'autoActive=${settings.autoPerformanceActive}',
      );
    };
    final bool lowRam = await DeviceProfile.isLowRamDevice();
    settings.applyLowRamDevice(lowRam);
  }
  runApp(MovexaApp(settings: settings));
}
