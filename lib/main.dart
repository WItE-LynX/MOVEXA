import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/diagnostics/device_profile.dart';
import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/settings/app_settings.dart';
import 'core/ui/fullscreen_landscape.dart';
import 'features/metadata/data/anilist_client.dart';
import 'features/metadata/data/anilist_provider.dart';
import 'features/metadata/data/metadata_cache.dart';
import 'features/metadata/data/metadata_service.dart';
import 'features/metadata/data/metadata_transport.dart';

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
  // CR-48: the only network path in the app. Metadata only; playback stays a
  // user-picked local file and Movies & Series stay on the local catalogue.
  final FileMetadataCache metadataCache = FileMetadataCache();
  MetadataService.instance.configure(
    provider: AniListProvider(
      AniListClient(transport: IoMetadataTransport(), cache: metadataCache),
    ),
    cache: metadataCache,
    settings: settings,
  );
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
