import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/hero_trailer_policy.dart';
import 'package:movexa/features/detail/title_hero_trailer.dart';
import 'package:movexa/features/detail/trailer_embed.dart';
import 'package:movexa/features/home/models/home_models.dart';

import 'test_harness.dart';

CatalogueEntry _trailerEntry({String? trailerId = 'dQw4w9WgXcQ'}) {
  return CatalogueEntry(
    contentType: ContentType.anime,
    title: MediaTitle(
      id: 'trailer-fixture',
      title: 'Trailer fixture',
      tagline: 'A tagline',
      synopsis: 'A synopsis',
      type: 'TV',
      year: 2026,
      rating: 8.7,
      genres: const <String>['Action'],
      artIndex: 0,
      trailerId: trailerId,
    ),
  );
}

void main() {
  setUp(HeroTrailerSession.reset);

  group('trailer embed commands', () {
    test('muting sends mute and unmuting while playing resumes playback', () {
      expect(
        trailerEmbedCommands(
          mutedChanged: true,
          muted: true,
          pausedChanged: false,
          paused: false,
        ),
        <String>['mute'],
      );
      // Unmuting alone can leave the YouTube embed paused on Android.
      expect(
        trailerEmbedCommands(
          mutedChanged: true,
          muted: false,
          pausedChanged: false,
          paused: false,
        ),
        <String>['unMute', 'playVideo'],
      );
    });

    test('pausing, resuming and paused unmutes stay precise', () {
      expect(
        trailerEmbedCommands(
          mutedChanged: false,
          muted: true,
          pausedChanged: true,
          paused: true,
        ),
        <String>['pauseVideo'],
      );
      expect(
        trailerEmbedCommands(
          mutedChanged: false,
          muted: true,
          pausedChanged: true,
          paused: false,
        ),
        <String>['playVideo'],
      );
      expect(
        trailerEmbedCommands(
          mutedChanged: true,
          muted: false,
          pausedChanged: true,
          paused: true,
        ),
        <String>['unMute', 'pauseVideo'],
      );
      // Unmuting a paused trailer must not start it.
      expect(
        trailerEmbedCommands(
          mutedChanged: true,
          muted: false,
          pausedChanged: false,
          paused: true,
        ),
        <String>['unMute'],
      );
    });

    test('no state change sends nothing', () {
      expect(
        trailerEmbedCommands(
          mutedChanged: false,
          muted: false,
          pausedChanged: false,
          paused: false,
        ),
        isEmpty,
      );
    });
  });

  group('hero trailer sound button', () {
    testWidgets('toggling sound keeps the embed playing and mounted',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      bool? muted;
      bool? paused;
      VoidCallback? ready;
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: TitleHeroTrailer(
                entry: _trailerEntry(),
                onFullscreen: () {},
                modeOverride: HeroTrailerMode.autoplay,
                embedBuilder: (
                  String videoId,
                  bool embedMuted,
                  bool embedPaused,
                  VoidCallback onReady,
                ) {
                  muted = embedMuted;
                  paused = embedPaused;
                  ready = onReady;
                  return const ColoredBox(
                    key: ValueKey<String>('fake-embed'),
                    color: Colors.black,
                  );
                },
              ),
            ),
          ),
          settings,
        ),
      );

      await tester.pump(const Duration(seconds: 3));
      final Finder embed = find.byKey(const ValueKey<String>('fake-embed'));
      expect(embed, findsOneWidget);
      expect(muted, isTrue);
      expect(paused, isFalse);

      ready!();
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('hero-trailer-error')),
          findsNothing);

      // First tap unmutes. The trailer must stay mounted and keep playing.
      await tester.tap(
        find.byKey(const ValueKey<String>('hero-trailer-audio')),
      );
      await tester.pump();
      expect(HeroTrailerSession.audioEnabled, isTrue);
      expect(muted, isFalse);
      expect(paused, isFalse);
      expect(embed, findsOneWidget);

      // The sound button only toggles audio, never pauses or restarts.
      await tester.pump(const Duration(milliseconds: 120));
      expect(embed, findsOneWidget);

      // Second tap mutes again while still playing.
      await tester.tap(
        find.byKey(const ValueKey<String>('hero-trailer-audio')),
      );
      await tester.pump();
      expect(HeroTrailerSession.audioEnabled, isFalse);
      expect(muted, isTrue);
      expect(paused, isFalse);
      expect(embed, findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('hiding the hero pauses and marks the embed paused',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      bool? lastPaused;
      Widget build({required bool visible}) {
        return testApp(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: TitleHeroTrailer(
                entry: _trailerEntry(),
                onFullscreen: () {},
                heroVisible: visible,
                modeOverride: HeroTrailerMode.autoplay,
                embedBuilder: (
                  String videoId,
                  bool embedMuted,
                  bool embedPaused,
                  VoidCallback onReady,
                ) {
                  lastPaused = embedPaused;
                  return const ColoredBox(
                    key: ValueKey<String>('fake-embed'),
                    color: Colors.black,
                  );
                },
              ),
            ),
          ),
          settings,
        );
      }

      await tester.pumpWidget(build(visible: true));
      await tester.pump(const Duration(seconds: 3));
      expect(lastPaused, isFalse);
      await tester.pumpWidget(build(visible: false));
      await tester.pump();
      expect(lastPaused, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
