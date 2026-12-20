import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/hero_trailer_policy.dart';
import 'package:movexa/features/detail/title_hero_trailer.dart';
import 'package:movexa/features/detail/trailer_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';

import 'test_harness.dart';

CatalogueEntry trailerEntry({
  String? trailerId = 'dQw4w9WgXcQ',
  String id = 'anilist-21',
  bool adult = false,
}) {
  return CatalogueEntry(
    contentType: ContentType.anime,
    title: MediaTitle(
      id: id,
      title: 'Trailer fixture',
      tagline: 'A tagline',
      synopsis: 'A synopsis',
      type: 'TV',
      year: 2026,
      rating: 8.7,
      genres: const <String>['Action'],
      artIndex: 0,
      trailerId: trailerId,
      adultRated: adult,
      providerAdult: adult,
    ),
  );
}

void main() {
  setUp(HeroTrailerSession.reset);

  group('CR-50 policy', () {
    HeroTrailerMode mode({
      String? id = 'dQw4w9WgXcQ',
      bool configured = true,
      bool reduceMotion = false,
      bool kidsBlocked = false,
      TrailerAutoplayPolicy policy = TrailerAutoplayPolicy.always,
      bool online = true,
      bool onWifi = true,
    }) {
      return resolveHeroTrailerMode(
        trailerId: id,
        configured: configured,
        reduceMotion: reduceMotion,
        kidsBlocked: kidsBlocked,
        policy: policy,
        online: online,
        onWifi: onWifi,
      );
    }

    test('autoplays only when every gate is open', () {
      expect(mode(), HeroTrailerMode.autoplay);
      expect(mode(online: false), HeroTrailerMode.posterWithPlay);
      expect(mode(configured: false), HeroTrailerMode.posterWithPlay);
      expect(
        mode(policy: TrailerAutoplayPolicy.wifiOnly, onWifi: false),
        HeroTrailerMode.posterWithPlay,
      );
      expect(
        mode(policy: TrailerAutoplayPolicy.wifiOnly, onWifi: true),
        HeroTrailerMode.autoplay,
      );
      expect(
        mode(policy: TrailerAutoplayPolicy.off),
        HeroTrailerMode.posterWithPlay,
      );
      expect(mode(reduceMotion: true), HeroTrailerMode.posterWithPlay);
      expect(mode(kidsBlocked: true), HeroTrailerMode.posterWithPlay);
    });

    test('missing or malformed trailer ids never build an embed', () {
      expect(mode(id: null), HeroTrailerMode.none);
      expect(mode(id: ''), HeroTrailerMode.none);
      expect(mode(id: 'short'), HeroTrailerMode.none);
      expect(mode(id: 'dQw4w9WgXcQ<script>'), HeroTrailerMode.none);
      expect(isValidTrailerId('dQw4w9WgXcQ'), isTrue);
    });

    test('embed URL stays on youtube-nocookie over https', () {
      final Uri uri = NetworkAllowlist.youtubeEmbed(
        'dQw4w9WgXcQ',
        controls: false,
        muted: true,
        enableJsApi: true,
      );
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.youtube-nocookie.com');
      expect(uri.path, '/embed/dQw4w9WgXcQ');
      expect(uri.queryParameters['mute'], '1');
      expect(uri.queryParameters['controls'], '0');
      expect(uri.queryParameters['enablejsapi'], '1');
      expect(NetworkAllowlist.isYoutubeEmbedHost(uri.host), isTrue);
      expect(NetworkAllowlist.isYoutubeEmbedHost('evil.example'), isFalse);
      expect(NetworkAllowlist.isYoutubeEmbedHost('youtube.com.evil.test'),
          isFalse);
    });
  });

  group('CR-50 settings', () {
    test('Autoplay trailers defaults to Always and persists', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.autoplayTrailers, TrailerAutoplayPolicy.always);
      settings.autoplayTrailers = TrailerAutoplayPolicy.off;
      expect(settings.autoplayTrailers, TrailerAutoplayPolicy.off);
      settings.autoplayTrailers = TrailerAutoplayPolicy.wifiOnly;
      expect(settings.autoplayTrailers, TrailerAutoplayPolicy.wifiOnly);
    });
  });

  group('CR-50 hero widget', () {
    testWidgets('held poster starts the trailer after three seconds',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      final CatalogueEntry entry = trailerEntry();
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: TitleHeroTrailer(
                entry: entry,
                onFullscreen: () {},
                modeOverride: HeroTrailerMode.autoplay,
                embedBuilder: (
                  String videoId,
                  bool muted,
                  bool paused,
                  VoidCallback onReady,
                ) {
                  return GestureDetector(
                    key: const ValueKey<String>('fake-embed'),
                    onTap: onReady,
                    child: const Text('fake embed'),
                  );
                },
              ),
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('fake-embed')), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey<String>('fake-embed')), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey<String>('fake-embed')), findsOneWidget);
      expect(find.text('Official trailer · muted'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no trailer id keeps the polished poster without controls',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: TitleHeroTrailer(
                entry: trailerEntry(trailerId: null, id: 'local-1'),
                onFullscreen: () {},
              ),
            ),
          ),
          settings,
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-poster')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-audio')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-fullscreen')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-play')),
        findsNothing,
      );
      expect(find.text('Metadata provided by AniList'), findsNothing);
    });

    testWidgets('policy-off poster still offers a manual play button',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: TitleHeroTrailer(
                entry: trailerEntry(),
                onFullscreen: () {},
                modeOverride: HeroTrailerMode.posterWithPlay,
              ),
            ),
          ),
          settings,
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-play')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-audio')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-fullscreen')),
        findsOneWidget,
      );
      expect(find.text('Metadata provided by AniList'), findsNothing);
      expect(HeroTrailerSession.audioEnabled, isFalse);
      await tester.tap(
        find.byKey(const ValueKey<String>('hero-trailer-audio')),
      );
      await tester.pump();
      expect(HeroTrailerSession.audioEnabled, isTrue);
      await tester.tap(
        find.byKey(const ValueKey<String>('hero-trailer-fullscreen')),
      );
      await tester.pump();
    });
  });

  group('CR-50 full-screen', () {
    testWidgets('a title without a trailer keeps the designed state',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          TrailerScreen(entry: trailerEntry(trailerId: null, id: 'local-1')),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey<String>('trailer-screen')), findsOneWidget);
      expect(find.text('No official trailer for this title'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('trailer-audio')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
