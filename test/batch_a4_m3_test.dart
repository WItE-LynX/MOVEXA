import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/discovery/see_all_screen.dart';
import 'package:movexa/features/home/data/now_playing_repository.dart';
import 'package:movexa/features/home/models/home_models.dart';

import 'test_harness.dart';

const Map<ContentType, List<String>> _expectedTitles =
    <ContentType, List<String>>{
  ContentType.movieTv: <String>[
    'Now Playing',
    'Recently Released',
    'Airing Now',
    'Trending Now',
    'Trending Movies',
    'Trending TV Series',
    'Original KDrama',
    'Original CDrama',
    'Top Rated',
    'Upcoming',
    'Recommended For You',
  ],
  ContentType.anime: <String>[
    'Trending Now',
    'Fresh Releases',
    'Airing Now',
    'Classic Anime',
    'Welcome to Another World',
    'In Progress',
    'Top Rated',
    'Coming Soon',
    'Recommended For You',
    'Anime Movies',
    'Romance Anime',
    'Sports Anime',
  ],
  ContentType.manga: <String>[
    'Latest Chapters',
    'Trending Now',
    'Popular This Week',
    'Top Rated',
    'New Releases',
    'Full-Colour Picks',
    'Completed Series',
    'Coming Soon',
    'Recommended For You',
    'Action Manga',
    'Romance Manga',
    'Fantasy Manga',
  ],
  ContentType.novel: <String>[
    'Latest Chapters',
    'Trending Now',
    'Popular This Week',
    'Top Rated',
    'New Releases',
    'Reincarnation and Other Worlds',
    'Completed Novels',
    'Coming Soon',
    'Recommended For You',
    'Romance Novels',
    'Fantasy Novels',
  ],
};

void main() {
  test('CR-57/58 rail catalogue titles and chip labels', () {
    for (final ContentType type in ContentType.values) {
      final List<RailDefinition> rails = homeRailsFor(type);
      expect(
        rails.map((RailDefinition rail) => rail.title).toList(),
        _expectedTitles[type],
        reason: type.name,
      );
      expect(
        rails.map((RailDefinition rail) => rail.id).toSet().length,
        rails.length,
      );
    }
    expect(
      homeRailsFor(ContentType.movieTv)
          .firstWhere((RailDefinition rail) => rail.id == 'trendingMovies')
          .chips
          .map((RailChip chip) => chip.label)
          .toList(),
      <String>[
        'All',
        'Cinemas',
        'Top Movies',
        'Popular Movies',
        'Bollywood',
        'South Indian',
        'Hollywood',
        'New Bengali',
        'New Punjabi',
        'New Release',
      ],
    );
    expect(
      homeRailsFor(ContentType.movieTv)
          .firstWhere((RailDefinition rail) => rail.id == 'recommended')
          .chips
          .map((RailChip chip) => chip.label)
          .toList(),
      <String>['All', 'Movies', 'TV Series', 'Dramas'],
    );
    expect(
      homeRailsFor(ContentType.anime)
          .firstWhere((RailDefinition rail) => rail.id == 'isekai')
          .chips
          .map((RailChip chip) => chip.label)
          .toList(),
      <String>[
        'All',
        'Reborn Adventure',
        'Trapped in a Game',
        'Summoned Hero',
        'Overpowered Hero',
        'Royal and Nobility',
        'One More Chance',
      ],
    );
  });

  test('CR-57/58 every visible chip has at least eight real results', () {
    final List<String> failures = <String>[];
    for (final ContentType type in ContentType.values) {
      final List<MediaTitle> titles = MockCatalogue.forType(type);
      final DateTime now = DateTime.now();
      for (final RailDefinition rail in homeRailsFor(type)) {
        final List<MediaTitle> base = railTitlesFor(
          type,
          rail.id,
          titles,
          now: now,
        );
        if (base.isEmpty) {
          failures.add('${type.name}/${rail.id}: empty rail');
          continue;
        }
        final List<RailChip> chips = availableRailChipsFor(
          type,
          rail.id,
          base,
          now: now,
        );
        for (final RailChip chip in chips) {
          final int count = base
              .where((MediaTitle title) => chip.matches(title, now: now))
              .length;
          if (count < 8) {
            failures.add('${type.name}/${rail.id}/${chip.label}: $count');
          }
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('Now Playing is deterministic and clearly a sample order', () {
    final List<MediaTitle> titles = MockCatalogue.forType(ContentType.movieTv);
    final List<MediaTitle> first = NowPlayingRepository.instance.order(titles);
    final List<MediaTitle> second =
        NowPlayingRepository.instance.order(titles.reversed);
    expect(
      first.map((MediaTitle title) => title.id).toList(),
      second.map((MediaTitle title) => title.id).toList(),
    );
  });

  testWidgets('CR-59 two-pane See All has no overflow at target widths',
      (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppSettingsController settings = await testSettings();
    final List<CatalogueEntry> entries = <CatalogueEntry>[
      for (final MediaTitle title in MockCatalogue.forType(ContentType.movieTv))
        CatalogueEntry(contentType: ContentType.movieTv, title: title),
    ];
    const List<Size> sizes = <Size>[
      Size(360, 800),
      Size(411, 891),
      Size(1080, 2256),
    ];
    for (final Size size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = size.width == 1080 ? 2.75 : 1.0;
      await tester.pumpWidget(
        testApp(
          SeeAllScreen(
            key: ValueKey<String>('see-all-${size.width.toInt()}'),
            title: 'Trending Movies',
            entries: entries,
            type: ContentType.movieTv,
            railId: 'trendingMovies',
            filterKey: 'test:width:${size.width}',
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('see-all-option-all')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull, reason: '$size');
      final Size pane = tester.getSize(
        find.byKey(const ValueKey<String>('see-all-option-all')),
      );
      expect(pane.width, lessThanOrEqualTo(AppSizes.seeAllOptionPaneWidth));
    }
  });

  testWidgets('CR-59 two-pane See All works at 360 dp',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppSettingsController settings = await testSettings();
    final List<CatalogueEntry> entries = <CatalogueEntry>[
      for (final MediaTitle title in MockCatalogue.forType(ContentType.movieTv))
        CatalogueEntry(contentType: ContentType.movieTv, title: title),
    ];
    await tester.pumpWidget(
      testApp(
        SeeAllScreen(
          title: 'Trending Movies',
          entries: entries,
          type: ContentType.movieTv,
          railId: 'trendingMovies',
          filterKey: 'test:trendingMovies',
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('see-all-option-all')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('see-all-option-bollywood')),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byKey(const ValueKey<String>('see-all-option-bollywood')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
