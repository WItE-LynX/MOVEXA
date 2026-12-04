import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/content_widgets.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/discovery/see_all_screen.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/content_row.dart';

import 'test_harness.dart';

List<CatalogueEntry> _entries(ContentType type) {
  return <CatalogueEntry>[
    for (final MediaTitle title in MockCatalogue.forType(type))
      CatalogueEntry(contentType: type, title: title),
  ];
}

List<CatalogueEntry> _entriesOfSeveralTypes(Set<ContentType> types) {
  return <CatalogueEntry>[
    for (final ContentType type in types) ..._entries(type),
  ];
}

Map<FilterFacetId, FilterFacet> _facetsById(
  ContentType type,
  List<CatalogueEntry> entries,
) {
  return <FilterFacetId, FilterFacet>{
    for (final FilterFacet facet in buildFilterFacets(type, entries))
      facet.id: facet,
  };
}

MediaTitle _title({
  required String id,
  required String title,
  required ContentType type,
  String format = 'Movie',
  String kind = '',
}) {
  return MediaTitle(
    id: id,
    title: title,
    tagline: 'tagline',
    synopsis: 'synopsis',
    type: format,
    year: 2025,
    rating: 8,
    genres: const <String>['Drama'],
    artIndex: 0,
    kind: kind,
    origin: type == ContentType.movieTv ? 'United States' : 'Japan',
    adultRated: false,
  );
}

void main() {
  setUp(ContentFilterSession.reset);
  setUp(RailFilterStore.reset);

  group('CR-39 type-aware facets', () {
    test('Movies & Series generate every ordered facet with real counts', () {
      final List<CatalogueEntry> movies = _entries(ContentType.movieTv);
      final Map<FilterFacetId, FilterFacet> facets = _facetsById(
        ContentType.movieTv,
        movies,
      );
      expect(
        facets.keys,
        containsAll(<FilterFacetId>[
          FilterFacetId.format,
          FilterFacetId.origin,
          FilterFacetId.audio,
          FilterFacetId.genre,
        ]),
      );
      expect(
        facets[FilterFacetId.format]!
            .options
            .map((FilterFacetOption option) => option.value),
        <String>['Movie', 'Series', 'Reality'],
      );
      expect(
        facets[FilterFacetId.origin]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>[
          'Hollywood and US',
          'UK',
          'India',
          'India · Hindi',
          'India · South Indian',
          'India · Other Indian',
          'Korean',
          'Japanese',
          'Chinese',
          'Thai',
          'Spanish',
          'French',
          'German',
          'Turkish',
          'Other',
        ]),
      );
      expect(
        facets[FilterFacetId.audio]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['English', 'Hindi', 'Spanish', 'French']),
      );
      for (final FilterFacet facet in facets.values) {
        expect(facet.options, isNotEmpty, reason: facet.id.name);
        for (final FilterFacetOption option in facet.options) {
          expect(option.count, greaterThan(0), reason: option.value);
          expect(option.count, lessThanOrEqualTo(movies.length));
        }
      }
    });

    test('counts equal the titles each option really matches', () {
      for (final ContentType type in ContentType.values) {
        final List<CatalogueEntry> entries = _entries(type);
        final List<FilterFacet> facets = buildFilterFacets(type, entries);
        for (final FilterFacet facet in facets) {
          for (final FilterFacetOption option in facet.options) {
            final int matched = applyContentFilters(
              entries,
              const ContentFilters().withValues(
                facet.id,
                <String>{option.value},
              ),
            ).length;
            expect(
              matched,
              option.count,
              reason: '${type.name}/${facet.id.name}/${option.value}',
            );
          }
        }
      }
    });

    test('Anime has Kind, grouped Format, Status, Country and Season', () {
      final Map<FilterFacetId, FilterFacet> facets = _facetsById(
        ContentType.anime,
        _entries(ContentType.anime),
      );
      expect(facets.keys, contains(FilterFacetId.origin));
      expect(facets.keys, isNot(contains(FilterFacetId.colour)));
      expect(
        facets[FilterFacetId.origin]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Japanese', 'Chinese', 'Korean']),
      );
      expect(
        facets[FilterFacetId.kind]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>[
          'Anime (Japan)',
          'Donghua (China)',
          'Korean animation',
          'Western animation',
        ]),
      );
      expect(
        facets[FilterFacetId.format]!
            .options
            .map((FilterFacetOption option) => option.value),
        <String>['TV', 'Movie', 'OVA or ONA', 'Special'],
      );
      expect(
        facets[FilterFacetId.status]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Airing', 'Finished', 'Upcoming']),
      );
      expect(
        facets[FilterFacetId.season]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Winter', 'Spring', 'Summer', 'Fall']),
      );
      expect(facets[FilterFacetId.audio], isNotNull);
    });

    test('Manga and Novels never expose audio but do expose Country', () {
      final Map<FilterFacetId, FilterFacet> manga = _facetsById(
        ContentType.manga,
        _entries(ContentType.manga),
      );
      expect(manga.keys, isNot(contains(FilterFacetId.audio)));
      expect(manga.keys, contains(FilterFacetId.origin));
      expect(
        manga[FilterFacetId.kind]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>[
          'Manga',
          'Manhwa',
          'Manhua',
          'Comics',
          'Webcomic',
          'Webtoon vertical',
        ]),
      );
      expect(
        manga[FilterFacetId.colour]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Black and white', 'Full colour']),
      );
      expect(
        manga[FilterFacetId.status]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Ongoing', 'Completed', 'Hiatus']),
      );
      expect(
        manga[FilterFacetId.demographic]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>['Shonen', 'Shojo', 'Seinen', 'Josei', 'All ages']),
      );

      final Map<FilterFacetId, FilterFacet> novels = _facetsById(
        ContentType.novel,
        _entries(ContentType.novel),
      );
      expect(novels.keys, isNot(contains(FilterFacetId.audio)));
      expect(novels.keys, contains(FilterFacetId.origin));
      expect(novels.keys, isNot(contains(FilterFacetId.colour)));
      expect(
        novels[FilterFacetId.kind]!
            .options
            .map((FilterFacetOption option) => option.value),
        containsAll(<String>[
          'Light novel',
          'Web novel',
          'Chinese web novel',
          'Korean novel',
          'Western fiction',
        ]),
      );
    });

    test('empty options are hidden, not shown with a zero count', () {
      final List<CatalogueEntry> japanese = _entries(ContentType.movieTv)
          .where(
            (CatalogueEntry entry) => entry.title.origin == 'Japan',
          )
          .toList(growable: false);
      final Map<FilterFacetId, FilterFacet> facets = _facetsById(
        ContentType.movieTv,
        japanese,
      );
      expect(
        facets[FilterFacetId.origin]!
            .options
            .map((FilterFacetOption option) => option.value),
        <String>['Japanese'],
      );
      for (final FilterFacet facet in facets.values) {
        expect(
          facet.options.every((FilterFacetOption option) => option.count > 0),
          isTrue,
        );
      }
    });

    test('mixed types only offer common facets; year and rating stay typed',
        () {
      final List<CatalogueEntry> mixed = _entriesOfSeveralTypes(
        <ContentType>{ContentType.anime, ContentType.movieTv},
      );
      final List<FilterFacet> facets = buildFilterFacets(null, mixed);
      expect(
        facets.map((FilterFacet facet) => facet.id),
        <FilterFacetId>[FilterFacetId.genre, FilterFacetId.origin],
      );
      expect(
        buildYearFacet(
          mixed,
          now: DateTime(2026, 12, 1),
        ).map((YearFacetOption option) => option.preset),
        contains(ReleasePreset.thisYear),
      );
      expect(buildRatingFacet(mixed), isNotEmpty);
    });
  });

  group('CR-39 filtering, validity and contradictions', () {
    test('the Asian shortcut is exactly the five Asian origin rows', () {
      final List<CatalogueEntry> movies = _entries(ContentType.movieTv);
      final List<CatalogueEntry> asian = applyContentFilters(
        movies,
        const ContentFilters(origins: <String>{
          'Korean',
          'Japanese',
          'Chinese',
          'Thai',
          'India',
        }),
      );
      expect(asian, isNotEmpty);
      expect(
        asian.map((CatalogueEntry entry) => entry.title.origin).toSet(),
        <String>{'South Korea', 'Japan', 'China', 'Thailand', 'India'},
      );
      expect(
        asian.any(
          (CatalogueEntry entry) =>
              entry.title.origin == 'United States' ||
              entry.title.origin == 'United Kingdom',
        ),
        isFalse,
      );
    });

    test('India parent and region rows stay nested and non-contradictory', () {
      final List<CatalogueEntry> movies = _entries(ContentType.movieTv);
      final Set<String> indiaRegions = <String>{
        for (final CatalogueEntry entry in movies)
          if (entry.title.origin == 'India') entry.title.region,
      };
      expect(
        indiaRegions,
        containsAll(<String>['Hindi', 'South Indian', 'Other Indian']),
      );

      final List<CatalogueEntry> india = applyContentFilters(
        movies,
        const ContentFilters(origins: <String>{'India'}),
      );
      final List<CatalogueEntry> hindi = applyContentFilters(
        movies,
        const ContentFilters(origins: <String>{'India · Hindi'}),
      );
      expect(india, isNotEmpty);
      expect(hindi, isNotEmpty);
      expect(
        india.every((CatalogueEntry entry) => entry.title.origin == 'India'),
        isTrue,
      );
      expect(
        hindi.every(
          (CatalogueEntry entry) =>
              entry.title.origin == 'India' && entry.title.region == 'Hindi',
        ),
        isTrue,
      );
      expect(hindi.length, lessThan(india.length));
    });

    test('choosing an Anime Kind implies its Origin with no free list', () {
      final List<CatalogueEntry> donghua = applyContentFilters(
        _entries(ContentType.anime),
        const ContentFilters(kinds: <String>{'Donghua (China)'}),
      );
      expect(donghua, isNotEmpty);
      expect(
        donghua.every(
          (CatalogueEntry entry) => entry.title.origin == 'China',
        ),
        isTrue,
      );
      final Map<FilterFacetId, FilterFacet> facets = _facetsById(
        ContentType.anime,
        _entries(ContentType.anime),
      );
      expect(
        facets[FilterFacetId.origin]!
            .options
            .map((FilterFacetOption option) => option.value),
        contains('Chinese'),
      );
    });

    test('multi-select is OR inside a facet and AND across facets', () {
      final List<CatalogueEntry> movies = _entries(ContentType.movieTv);
      final List<CatalogueEntry> either = applyContentFilters(
        movies,
        const ContentFilters(genres: <String>{'Action', 'Comedy'}),
      );
      final Set<String> eitherIds =
          either.map((CatalogueEntry entry) => entry.id).toSet();
      final Set<String> expected = movies
          .where(
            (CatalogueEntry entry) =>
                entry.title.genres.contains('Action') ||
                entry.title.genres.contains('Comedy'),
          )
          .map((CatalogueEntry entry) => entry.id)
          .toSet();
      expect(eitherIds, expected);

      final List<CatalogueEntry> combined = applyContentFilters(
        movies,
        const ContentFilters(
          genres: <String>{'Action', 'Comedy'},
          formats: <String>{'Movie'},
        ),
      );
      expect(combined, isNotEmpty);
      expect(
        combined.every(
          (CatalogueEntry entry) =>
              entry.title.format == 'Movie' &&
              (entry.title.genres.contains('Action') ||
                  entry.title.genres.contains('Comedy')),
        ),
        isTrue,
      );
    });

    test('year presets, custom range and rating thresholds are real', () {
      final List<CatalogueEntry> movies = _entries(ContentType.movieTv);
      final DateTime now = DateTime(2026, 12, 1);
      final List<CatalogueEntry> thisYear = applyContentFilters(
        movies,
        const ContentFilters(release: ReleasePreset.thisYear),
        now: now,
      );
      expect(thisYear, isNotEmpty);
      expect(
        thisYear.every(
          (CatalogueEntry entry) => entry.title.releaseYear == 2026,
        ),
        isTrue,
      );

      final List<CatalogueEntry> custom = applyContentFilters(
        movies,
        const ContentFilters(
          release: ReleasePreset.custom,
          fromYear: 2024,
          toYear: 2025,
        ),
        now: now,
      );
      expect(custom, isNotEmpty);
      expect(
        custom.every(
          (CatalogueEntry entry) =>
              entry.title.releaseYear >= 2024 &&
              entry.title.releaseYear <= 2025,
        ),
        isTrue,
      );

      final List<CatalogueEntry> rated = applyContentFilters(
        movies,
        const ContentFilters(rating: RatingPreset.eight),
      );
      expect(rated, isNotEmpty);
      expect(
        rated.every((CatalogueEntry entry) => entry.title.rating >= 8),
        isTrue,
      );

      for (final YearFacetOption option in buildYearFacet(movies, now: now)) {
        expect(
          applyContentFilters(
            movies,
            ContentFilters(release: option.preset),
            now: now,
          ).length,
          option.count,
          reason: option.preset.name,
        );
      }
      for (final RatingFacetOption option in buildRatingFacet(movies)) {
        expect(
          applyContentFilters(
            movies,
            ContentFilters(rating: option.rating),
          ).length,
          option.count,
          reason: option.rating.name,
        );
      }
    });

    test('active count counts every removable value and Reset clears it', () {
      ContentFilters filters = const ContentFilters(
        kinds: <String>{'Anime (Japan)', 'Donghua (China)'},
        formats: <String>{'TV'},
        genres: <String>{'Action'},
        release: ReleasePreset.lastFive,
        rating: RatingPreset.eight,
        sort: ContentSort.newest,
      );
      expect(filters.activeCount, 7);
      filters = filters
          .withoutValue(FilterFacetId.kind, 'Donghua (China)')
          .copyWith(sort: ContentSort.relevance);
      expect(filters.activeCount, 5);
      expect(filters.cleared().isActive, isFalse);
      expect(filters.cleared().activeCount, 0);
    });

    test('See All session memory is per page and resets predictably', () {
      const ContentFilters filters = ContentFilters(
        genres: <String>{'Action'},
      );
      ContentFilterSession.write('page-a', filters);
      expect(ContentFilterSession.read('page-a')!.genres, <String>{'Action'});
      expect(ContentFilterSession.read('page-b'), isNull);
      ContentFilterSession.reset('page-a');
      expect(ContentFilterSession.read('page-a'), isNull);
    });
  });

  group('CR-40 rail segments', () {
    test('exact chip sets per type and Mix selects everything', () {
      expect(
        railSegmentsFor(ContentType.movieTv)
            .map((RailSegment segment) => segment.label),
        <String>['Mix', 'Movies', 'Series'],
      );
      expect(
        railSegmentsFor(ContentType.anime)
            .map((RailSegment segment) => segment.label),
        <String>['Mix', 'Series', 'Movies'],
      );
      expect(
        railSegmentsFor(ContentType.manga)
            .map((RailSegment segment) => segment.label),
        <String>['Mix', 'Manga', 'Manhwa', 'Manhua'],
      );
      expect(
        railSegmentsFor(ContentType.novel)
            .map((RailSegment segment) => segment.label),
        <String>['Mix', 'Light novels', 'Web novels'],
      );
      for (final ContentType type in ContentType.values) {
        final RailSegment mix = railSegmentsFor(type).first;
        expect(mix.isMix, isTrue);
        expect(
          MockCatalogue.forType(type).every(mix.matches),
          isTrue,
          reason: type.name,
        );
        for (final RailSegment segment in railSegmentsFor(type).skip(1)) {
          expect(
            MockCatalogue.forType(type).where(segment.matches).length,
            greaterThanOrEqualTo(5),
            reason: '${type.name}/${segment.id}',
          );
        }
      }
      expect(
        railSegmentById(ContentType.novel, 'web-novels').matches(
          MockCatalogue.forType(ContentType.novel).firstWhere(
            (MediaTitle title) => title.kind == 'Chinese web novel',
          ),
        ),
        isTrue,
      );
    });

    test('session memory is per type and rail', () {
      RailFilterStore.select(ContentType.movieTv, 'trending', 'movies');
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'trending'),
        'movies',
      );
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'popular'),
        'mix',
      );
      expect(
        RailFilterStore.segmentIdFor(ContentType.anime, 'trending'),
        'mix',
      );
      expect(RailFilterStore.revision.value, greaterThan(0));
      RailFilterStore.reset();
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'trending'),
        'mix',
      );
    });

    testWidgets('rail chips filter one row, animate and stay on one line',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<MediaTitle> titles = <MediaTitle>[
        _title(
          id: 'm1',
          title: 'Movie One',
          type: ContentType.movieTv,
          format: 'Movie',
        ),
        _title(
          id: 's1',
          title: 'Series One',
          type: ContentType.movieTv,
          format: 'Series',
        ),
        _title(
          id: 'm2',
          title: 'Movie Two',
          type: ContentType.movieTv,
          format: 'Movie',
        ),
        _title(
          id: 's2',
          title: 'Series Two',
          type: ContentType.movieTv,
          format: 'Series',
        ),
      ];
      final HomeRow row = HomeRow(
        id: 'testRail',
        title: 'Test Rail',
        items: <HomeRowItem>[
          for (final MediaTitle title in titles) HomeRowItem(title),
        ],
      );
      String selected = 'mix';

      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return ContentRow(
                  row: row,
                  type: ContentType.movieTv,
                  showTitle: true,
                  showRating: false,
                  segments: railSegmentsFor(ContentType.movieTv),
                  segment: railSegmentById(ContentType.movieTv, selected),
                  onSegmentChanged: (RailSegment segment) =>
                      setState(() => selected = segment.id),
                  onOpen: (_) {},
                  onSeeAll: () {},
                );
              },
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      final Finder mixChip = find.byKey(
        const ValueKey<String>('rail-segment-testRail-mix'),
      );
      final Finder movieChip = find.byKey(
        const ValueKey<String>('rail-segment-testRail-movies'),
      );
      final Finder seriesChip = find.byKey(
        const ValueKey<String>('rail-segment-testRail-series'),
      );
      expect(mixChip, findsOneWidget);
      expect(movieChip, findsOneWidget);
      expect(seriesChip, findsOneWidget);
      expect(find.text('Movie One'), findsOneWidget);
      expect(find.text('Series One'), findsOneWidget);
      expect(
        tester.getTopLeft(mixChip).dy,
        tester.getTopLeft(seriesChip).dy,
      );

      await tester.tap(movieChip);
      await tester.pumpAndSettle();
      expect(selected, 'movies');
      expect(find.text('Movie One'), findsOneWidget);
      expect(find.text('Movie Two'), findsOneWidget);
      expect(find.text('Series One'), findsNothing);
      expect(find.text('Series Two'), findsNothing);

      await tester.tap(seriesChip);
      await tester.pumpAndSettle();
      expect(selected, 'series');
      expect(find.text('Movie One'), findsNothing);
      expect(find.text('Series One'), findsOneWidget);

      await tester.tap(mixChip);
      await tester.pumpAndSettle();
      expect(selected, 'mix');
      expect(find.text('Movie One'), findsOneWidget);
      expect(find.text('Series One'), findsOneWidget);
    });

    testWidgets('Home wires the chips to real session data',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
            repository: MockHomeRepository(delay: Duration.zero),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await scrollUntilFound(
        tester,
        find.text('Recently Released'),
        const ValueKey<String>('home-scroll'),
      );
      final Finder movies = find.byKey(
        const ValueKey<String>('rail-segment-recentlyReleased-movies'),
      );
      expect(movies, findsOneWidget);
      await tester.tap(movies);
      await tester.pumpAndSettle();
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'recentlyReleased'),
        'movies',
      );
      final Finder series = find.byKey(
        const ValueKey<String>('rail-segment-recentlyReleased-series'),
      );
      expect(series, findsOneWidget);
      await tester.tap(series);
      await tester.pumpAndSettle();
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'recentlyReleased'),
        'series',
      );
    });
  });

  group('CR-39/CR-40 combined See All', () {
    testWidgets('the sheet shows counts and never a zero option',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<CatalogueEntry> entries = _entries(ContentType.movieTv);
      await tester.pumpWidget(
        testApp(
          SeeAllScreen(
            title: 'Movies',
            entries: entries,
            type: ContentType.movieTv,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('see-all-filter')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Movies'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('filter-section-toggle-format')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-section-toggle-format')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('filter-section-toggle-country')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-section-toggle-country')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('filter-section-format')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-section-country')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-option-origin-India')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('filter-option-origin-India · Hindi'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining(RegExp(r' · 0$')), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    });

    testWidgets('rail chip plus facets combine and filters persist per page',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<CatalogueEntry> entries = _entries(ContentType.movieTv);
      Finder filterBadge(int count) => find.descendant(
            of: find.byKey(const ValueKey<String>('see-all-filter')),
            matching: find.text('$count'),
          );

      Future<void> pumpPage({String key = 'm4-see-all'}) async {
        await tester.pumpWidget(
          testApp(
            SeeAllScreen(
              key: ValueKey<String>('see-all-$key'),
              title: 'Recently Released',
              entries: entries,
              type: ContentType.movieTv,
              railId: 'recentlyReleased',
              filterKey: key,
            ),
            settings,
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpPage();
      expect(
        find.byKey(const ValueKey<String>('see-all-option-all')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('see-all-option-movies')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('see-all-option-movies')),
      );
      await tester.pumpAndSettle();
      List<CataloguePoster> posters = tester
          .widgetList<CataloguePoster>(find.byType(CataloguePoster))
          .toList();
      expect(posters, isNotEmpty);
      expect(
        posters.every(
          (CataloguePoster poster) => poster.entry.title.format == 'Movie',
        ),
        isTrue,
      );

      await tester.tap(find.byKey(const ValueKey<String>('see-all-filter')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('filter-section-toggle-score')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-section-toggle-score')),
      );
      await tester.pumpAndSettle();
      final Finder scoreSlider =
          find.byKey(const ValueKey<String>('filter-score-slider'));
      await tester.ensureVisible(scoreSlider);
      final Rect sliderRect = tester.getRect(scoreSlider);
      await tester.tapAt(
        Offset(sliderRect.left + sliderRect.width * 0.8, sliderRect.center.dy),
      );
      await tester.pumpAndSettle();
      final Finder apply = find.byKey(const ValueKey<String>('filter-apply'));
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();

      expect(filterBadge(1), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-score')),
        findsOneWidget,
      );
      posters = tester
          .widgetList<CataloguePoster>(find.byType(CataloguePoster))
          .toList();
      expect(posters, isNotEmpty);
      expect(
        posters.every(
          (CataloguePoster poster) =>
              poster.entry.title.format == 'Movie' &&
              poster.entry.title.rating >= 8,
        ),
        isTrue,
      );

      // A new instance with the same key restores the rail chip and the
      // rating position, while a different page starts clean.
      await pumpPage();
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'recentlyReleased'),
        'movies',
      );
      expect(filterBadge(1), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-score')),
        findsOneWidget,
      );
      // Reset from the bar clears the position and the session entry.
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-reset-bar')),
      );
      await tester.pumpAndSettle();
      expect(filterBadge(1), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-score')),
        findsNothing,
      );
      await pumpPage();
      expect(filterBadge(1), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-score')),
        findsNothing,
      );
      // The rail chip is per rail, not per page key, so it stays Movies.
      expect(
        RailFilterStore.segmentIdFor(ContentType.movieTv, 'recentlyReleased'),
        'movies',
      );

      await pumpPage(key: 'm4-see-all-other');
      expect(filterBadge(1), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-score')),
        findsNothing,
      );
    });
  });
}
