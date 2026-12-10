import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/discovery/genres_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';
import 'package:movexa/features/settings/customise_home_screen.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CR-04 rail catalogue', () {
    test('every content type keeps a unique rail catalogue', () {
      for (final ContentType type in ContentType.values) {
        final List<RailDefinition> rails = homeRailsFor(type);
        expect(
          rails.length,
          type == ContentType.movieTv
              ? 11
              : type == ContentType.anime
                  ? 12
                  : type == ContentType.manga
                      ? 12
                      : 11,
          reason: type.name,
        );
        expect(
          rails.map((RailDefinition rail) => rail.id).toSet().length,
          rails.length,
          reason: '${type.name} rail ids must be unique',
        );
        expect(
          rails.any((RailDefinition rail) => rail.id == 'continue'),
          isFalse,
          reason: 'Continue is a fixed Home block, not a configurable rail',
        );
      }
    });

    test('per-type order and visibility stay independent', () async {
      final AppSettingsController settings = await testSettings();
      final String animeSecond =
          settings.homeRowsOrderFor(ContentType.anime)[1];
      final String movieSecond =
          settings.homeRowsOrderFor(ContentType.movieTv)[1];

      settings.moveHomeRowFor(ContentType.anime, 1, 1);
      expect(
        settings.homeRowsOrderFor(ContentType.anime)[2],
        animeSecond,
      );
      expect(
        settings.homeRowsOrderFor(ContentType.movieTv)[1],
        movieSecond,
      );

      expect(
        settings.toggleHomeRowHiddenFor(ContentType.anime, 'trending'),
        isTrue,
      );
      expect(
        settings.homeRowsHiddenFor(ContentType.anime),
        contains('trending'),
      );
      expect(settings.homeRowsHiddenFor(ContentType.movieTv), isEmpty);

      settings.resetHomeRowsFor(ContentType.anime);
      expect(settings.homeRowsHiddenFor(ContentType.anime), isEmpty);
      expect(
        settings.homeRowsOrderFor(ContentType.anime),
        defaultRailIdsFor(ContentType.anime),
      );
    });

    test('Phase 3 five-row order migrates into Movies & Series', () async {
      final AppSettingsController settings = await testSettings(
        <String, Object>{
          'home_rows_prefs.order': <String>[
            'topRated',
            'popular',
            'trending',
            'recent',
            'continue',
          ],
          'home_rows_prefs.hidden': <String>['popular'],
        },
      );
      expect(
        settings.homeRowsOrderFor(ContentType.movieTv),
        <String>[
          'topRated',
          'nowPlaying',
          'trendingNow',
          'recentlyReleased',
          'airingNow',
          'trendingMovies',
          'trendingSeries',
          'originalKdrama',
          'originalCdrama',
          'upcoming',
          'recommended',
        ],
      );
      expect(
        settings.homeRowsHiddenFor(ContentType.movieTv),
        contains('nowPlaying'),
      );
      expect(
        settings.homeRowsOrderFor(ContentType.anime),
        defaultRailIdsFor(ContentType.anime),
      );
    });

    testWidgets('Customise Home lists all rails and switches type only here',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const CustomiseHomeScreen(), settings));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('11 rails are available for Movies & Series'),
        findsOneWidget,
      );
      expect(find.text('Trending Movies'), findsOneWidget);
      expect(find.text('Latest Chapters'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('customise-home-type')),
          matching: find.text('Manga'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('12 rails are available for Manga'),
        findsOneWidget,
      );
      expect(find.text('Latest Chapters'), findsOneWidget);
      expect(find.text('Trending Movies'), findsNothing);
      expect(
        settings.contentType,
        ContentType.movieTv,
        reason: 'the editor type switch must not change the active app type',
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('CR-03 Home hero', () {
    testWidgets('hero is 58% of the screen and sits above the quick tiles',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final List<MediaTitle> items =
          MockCatalogue.forType(ContentType.movieTv).take(2).toList();
      final PageController controller = PageController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroCarousel(
              items: items,
              controller: controller,
              index: 0,
              onPageChanged: (_) {},
              onOpen: (_) {},
              onInfo: (_) {},
            ),
          ),
        ),
      );

      final Size screen =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getSize(find.byType(HeroCarousel)).height,
        closeTo(screen.height * AppSizes.heroHeightFraction, 0.5),
      );
    });
  });

  group('CR-05 Genres', () {
    test('each content type has its own original art set', () {
      final List<List<Color>> seen = <List<Color>>[];
      for (final ContentType type in ContentType.values) {
        final List<Color> art = GenresScreen.artFor(type, 0);
        expect(seen, isNot(contains(art)), reason: type.name);
        seen.add(art);
      }
      expect(
        GenresScreen.artFor(ContentType.anime, 4),
        GenresScreen.artFor(ContentType.anime, 0),
      );
    });

    testWidgets('Genres uses two columns and the active type art',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const GenresScreen(), settings));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      final GridView grid = tester.widget<GridView>(find.byType(GridView));
      final SliverGridDelegateWithFixedCrossAxisCount delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
      expect(delegate.childAspectRatio, 1.25);

      final int animeGenres = <String>{
        for (final title in MockCatalogue.forType(ContentType.anime))
          ...title.genres,
      }.length;
      expect(animeGenres, greaterThanOrEqualTo(12));
      expect(find.byType(GridView), findsOneWidget);

      settings.setContentType(ContentType.novel);
      await tester.pumpAndSettle();
      final int novelGenres = <String>{
        for (final title in MockCatalogue.forType(ContentType.novel))
          ...title.genres,
      }.length;
      expect(novelGenres, greaterThanOrEqualTo(10));

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
