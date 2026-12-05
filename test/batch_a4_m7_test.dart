import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/navigation/app_page_transitions.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/network_artwork.dart';
import 'package:movexa/core/ui/poster_card.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_queries.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/core/content/rail_catalogue.dart';

import 'test_harness.dart';

void main() {
  group('CR-63(a) shared page transition', () {
    testWidgets('fades and slides routed pages when motion is allowed',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      late BuildContext context;
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (BuildContext value) {
              context = value;
              return const SizedBox();
            },
          ),
          settings,
        ),
      );

      final AnimationController controller = AnimationController(
        vsync: const TestVSync(),
        duration: AppDurations.normal,
      );
      addTearDown(controller.dispose);
      final Widget transition =
          const AppPageTransitionsBuilder().buildTransitions<void>(
        MaterialPageRoute<void>(builder: (_) => const SizedBox()),
        context,
        controller,
        const AlwaysStoppedAnimation<double>(0),
        const Text('page'),
      );
      expect(transition, isA<FadeTransition>());
    });

    testWidgets('returns the page directly with reduced motion',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      settings.setReduceMotion(true);
      late BuildContext context;
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (BuildContext value) {
              context = value;
              return const SizedBox();
            },
          ),
          settings,
        ),
      );

      final AnimationController controller = AnimationController(
        vsync: const TestVSync(),
        duration: AppDurations.normal,
      );
      addTearDown(controller.dispose);
      final Widget transition =
          const AppPageTransitionsBuilder().buildTransitions<void>(
        MaterialPageRoute<void>(builder: (_) => const SizedBox()),
        context,
        controller,
        const AlwaysStoppedAnimation<double>(0),
        const Text('page'),
      );
      expect(transition, isA<Text>());
    });
  });

  testWidgets('CR-63(c) the hero clock pauses while the hero is off screen',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const HomeScreen(), settings));
    await tester.pumpAndSettle();

    final HomeScreenState state =
        tester.state<HomeScreenState>(find.byType(HomeScreen));
    expect(state.heroTimerActive, isTrue);

    final Finder scroll = find.byKey(const ValueKey<String>('home-scroll'));
    await tester.drag(scroll, const Offset(0, -900));
    await tester.pump();
    expect(state.heroTimerActive, isFalse);

    await tester.drag(scroll, const Offset(0, 900));
    await tester.pump();
    expect(state.heroTimerActive, isTrue);
  });

  testWidgets('CR-63(c) Home and See All build ahead of the viewport',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const HomeScreen(), settings));
    await tester.pumpAndSettle();

    final CustomScrollView home = tester.widget<CustomScrollView>(
      find.byKey(const ValueKey<String>('home-scroll')),
    );
    expect(home.scrollCacheExtent?.value, 700);
  });

  testWidgets('CR-63(c) poster cards decode at display size',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    NetworkImageGate.isAllowed = () => true;
    addTearDown(() => NetworkImageGate.isAllowed = () => true);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        PosterCard(
          title: 'Test',
          artIndex: 0,
          mediaTitle: const MediaTitle(
            id: 'test',
            title: 'Test',
            tagline: 'Test',
            synopsis: 'Test',
            type: 'TV',
            year: 2026,
            rating: 8,
            genres: <String>['Drama'],
            artIndex: 0,
            posterUrl: 'https://s4.anilist.co/file/anilistcdn/test.jpg',
          ),
          contentType: ContentType.anime,
        ),
        settings,
      ),
    );

    final NetworkArtwork artwork = tester.widget<NetworkArtwork>(
      find.byType(NetworkArtwork),
    );
    final double ratio = tester.view.devicePixelRatio;
    expect(artwork.cacheWidth, (106.7 * ratio).round());
    expect(artwork.cacheHeight, (163.8 * ratio).round());
  });

  test('CR-57/58 Home uses the local placeholder feed while metadata is off',
      () async {
    // A4 follow-up: live AniList is disconnected; the product Home must render
    // the exact ordered rail catalogue from local placeholder titles.
    expect(MetadataService.instance.isConfigured, isFalse);
    for (final ContentType type in ContentType.values) {
      final HomeFeed feed = await const MockHomeRepository(
        delay: Duration.zero,
      ).load(type);
      expect(
        feed.rows.map((HomeRow row) => row.id).toList(),
        homeRailsFor(type).map((RailDefinition rail) => rail.id).toList(),
        reason: '$type rails',
      );
      expect(
        feed.rows.map((HomeRow row) => row.title).toList(),
        homeRailsFor(type).map((RailDefinition rail) => rail.title).toList(),
        reason: '$type labels',
      );
      expect(feed.heroes, isNotEmpty);
      for (final HomeRow row in feed.rows) {
        expect(row.items, isNotEmpty, reason: '${type.name}/${row.id}');
      }
    }
  });

  test('CR-57/58 the Home query stays inside the AniList complexity budget',
      () {
    for (final ContentType type in <ContentType>[
      ContentType.anime,
      ContentType.manga,
      ContentType.novel,
    ]) {
      final String query = AniListQueries.home(type);
      expect(
        RegExp(r'Page\(page: 1, perPage: 24\)').allMatches(query).length,
        9,
      );
      // Detail-only fields pushed the live document to 702 complexity points,
      // so AniList rejected every Home request with HTTP 400.
      for (final String heavy in <String>[
        'rankings {',
        'studios(',
        'externalLinks {',
        'streamingEpisodes {',
        'synonyms',
      ]) {
        expect(query.contains(heavy), isFalse, reason: '$type: $heavy');
      }
      expect(query.contains('coverImage {'), isTrue);
      expect(query.contains('tags {'), isTrue);
    }
  });
}
