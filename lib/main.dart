import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/auth/auth_service.dart';
import 'core/diagnostics/device_profile.dart';
import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/diagnostics/release_frame_health.dart';
import 'core/notifications/push_service.dart';
import 'core/settings/app_settings.dart';
import 'core/ui/fullscreen_landscape.dart';
import 'features/companions/data/companion_catalogue.dart';
import 'features/catalogue/data/mock_library.dart';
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
  MediaKit.ensureInitialized();
  final views = WidgetsBinding.instance.platformDispatcher.views;
  double refreshRate = views.isEmpty ? 60 : views.first.display.refreshRate;
  if (!refreshRate.isFinite || refreshRate <= 0) refreshRate = 60;
  if (kProfileMode) {
    FrameTimingRecorder.instance.start(refreshRate: refreshRate);
  }
  // Independent platform reads start together and never queue behind each
  // other before the first Flutter frame.
  final Future<void> orientation = SystemChrome.setPreferredOrientations(
    FullscreenLandscape.portraitOrientations,
  );
  final Future<SharedPreferences> prefsFuture =
      SharedPreferences.getInstance();
  final Future<bool> lowRamFuture = DeviceProfile.isLowRamDevice();
  final SharedPreferences prefs = await prefsFuture;
  final AppSettingsController settings = AppSettingsController(
    prefs,
    deviceRegion: TmdbConfig.regionFromLocale(Platform.localeName),
  );
  MockLibrary.purgeLegacyDemoSeed(settings);
  // Firebase is optional: a missing or stale google-services.json leaves the
  // local guest profile and every offline feature working. Auth restores the
  // account through its ValueNotifier after the first frame, and FCM waits
  // for that init so both never race Firebase.initializeApp.
  unawaited(
    MovexaAuth.instance.initialize().then((_) {
      unawaited(MovexaPush.instance.initialize(settings: settings));
    }),
  );
  // Low-RAM detection only flips Auto performance mode; apply it whenever the
  // platform answers instead of holding the launch UI for it.
  unawaited(lowRamFuture.then(settings.applyLowRamDevice));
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
  } else if (kReleaseMode) {
    // Release Auto uses the lightweight monitor instead of the profile-only
    // recorder, so no MOVEXA_FRAMES diagnostics enter release builds.
    ReleaseFrameHealthMonitor(settings: settings).start(
      refreshRate: refreshRate,
    );
  }
  try {
    await CompanionCatalogue.instance.initialize();
  } catch (error) {
    debugPrint('MOVEXA skipped imported companion scan: $error');
  }
  await orientation;
  runApp(MovexaApp(settings: settings));
}
