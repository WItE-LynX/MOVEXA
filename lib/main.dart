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
import 'features/metadata/data/anilist_client.dart';
import 'features/metadata/data/anilist_provider.dart';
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
  // TMDB is wired only when the compile-time read token is present. AniList
  // needs no token and is always wired for anime, manga and novels. The two
  // providers are kept separate so TMDB results never leak into the other
  // sections and AniList never answers a Movies & Series request.
  final TmdbConfig tmdbConfig = TmdbConfig.fromEnvironment(
    contentLanguage: settings.metadataLanguage,
    region: settings.metadataRegion,
  );
  final FileMetadataCache cache = FileMetadataCache();
  final IoMetadataTransport transport = IoMetadataTransport();
  final AniListProvider aniListProvider = AniListProvider(
    AniListClient(transport: transport, cache: cache),
  );
  final TmdbProvider? tmdbProvider = tmdbConfig.isConfigured
      ? TmdbProvider(
          TmdbClient(
            config: tmdbConfig,
            transport: transport,
            cache: cache,
          ),
        )
      : null;
  MetadataService.instance.configure(
    provider: tmdbProvider,
    animeProvider: aniListProvider,
    cache: cache,
    settings: settings,
  );
  if (kDebugMode) {
    debugPrint(
      'MOVEXA_METADATA providers=${tmdbProvider != null ? 'tmdb,' : ''}anilist '
      'language=${tmdbConfig.language} region=${tmdbConfig.region}',
    );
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
