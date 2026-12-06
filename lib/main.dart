import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/diagnostics/device_profile.dart';
import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/settings/app_settings.dart';
import 'core/ui/fullscreen_landscape.dart';
import 'features/metadata/data/metadata_cache.dart';
import 'features/metadata/data/metadata_service.dart';
import 'features/metadata/data/metadata_transport.dart';
import 'features/metadata/data/tmdb_client.dart';
import 'features/metadata/data/tmdb_config.dart';
import 'features/metadata/data/tmdb_provider.dart';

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
  final AppSettingsController settings = AppSettingsController(
    prefs,
    deviceRegion: TmdbConfig.regionFromLocale(Platform.localeName),
  );
  // Batch A6 CR-74: TMDB is wired only when the compile-time read token is
  // present. The token is never read from a file at runtime, never logged and
  // never placed in a URL. Without it MetadataService stays unconfigured and
  // every surface keeps the existing SAMPLE catalogue exactly as before.
  final TmdbConfig tmdbConfig = TmdbConfig.fromEnvironment(
    contentLanguage: settings.metadataLanguage,
    region: settings.metadataRegion,
  );
  if (tmdbConfig.isConfigured) {
    final FileMetadataCache cache = FileMetadataCache();
    MetadataService.instance.configure(
      provider: TmdbProvider(
        TmdbClient(
          config: tmdbConfig,
          transport: IoMetadataTransport(),
          cache: cache,
        ),
      ),
      cache: cache,
      settings: settings,
    );
    if (kDebugMode) {
      debugPrint(
        'MOVEXA_METADATA provider=tmdb language=${tmdbConfig.language} '
        'region=${tmdbConfig.region} token=${tmdbConfig.redactedToken}',
      );
    }
  } else if (kDebugMode) {
    debugPrint('MOVEXA_METADATA provider=sample (no TMDB_READ_TOKEN)');
  }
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
