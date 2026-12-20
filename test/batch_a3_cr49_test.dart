import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/home/models/home_models.dart';

CatalogueEntry entry({
  required String id,
  String type = 'TV',
  int episodes = 12,
  int duration = 24,
  double rating = 8.2,
  int year = 2026,
  List<String> genres = const <String>['Action'],
  List<String> tags = const <String>['Shounen'],
  String source = 'Manga',
  String status = 'Ongoing',
  ContentType contentType = ContentType.anime,
}) {
  return CatalogueEntry(
    contentType: contentType,
    title: MediaTitle(
      id: id,
      title: id,
      tagline: '',
      synopsis: '',
      type: type,
      year: year,
      rating: rating,
      genres: genres,
      artIndex: 0,
      episodes: episodes,
      durationMinutes: duration,
      tags: tags,
      source: source,
      status: status,
      releaseDate: '$year-04-06',
    ),
  );
}

void main() {
  setUp(SavedFilterPresets.clear);

  group('CR-49 filter model V2', () {
    test('genre is tri-state and excluded genres remove titles', () {
      ContentFilters filters = const ContentFilters();
      expect(filters.genreState('Action'), isNull);
      filters = filters.cycleGenre('Action');
      expect(filters.genreState('Action'), isTrue);
      filters = filters.cycleGenre('Action');
      expect(filters.genreState('Action'), isFalse);
      expect(filters.excludedGenres, contains('Action'));
      filters = filters.cycleGenre('Action');
      expect(filters.genreState('Action'), isNull);

      final List<CatalogueEntry> entries = <CatalogueEntry>[
        entry(id: 'a', genres: <String>['Action', 'Fantasy']),
        entry(id: 'b', genres: <String>['Fantasy']),
      ];
      final List<CatalogueEntry> excluded = applyContentFilters(
        entries,
        const ContentFilters(excludedGenres: <String>{'Action'}),
      );
      expect(excluded.map((CatalogueEntry e) => e.id), <String>['b']);
    });

    test('tags, sources, length and duration narrow the list', () {
      final List<CatalogueEntry> entries = <CatalogueEntry>[
        entry(
            id: 'a', tags: <String>['Shounen'], source: 'Manga', episodes: 12),
        entry(
          id: 'b',
          tags: <String>['Shoujo'],
          source: 'Light novel',
          episodes: 24,
          duration: 45,
        ),
        entry(
          id: 'c',
          tags: <String>['Seinen'],
          source: 'Original',
          episodes: 60,
          duration: 25,
        ),
      ];
      expect(
        applyContentFilters(
          entries,
          const ContentFilters(tags: <String>{'Shounen'}),
        ).map((CatalogueEntry e) => e.id),
        <String>['a'],
      );
      expect(
        applyContentFilters(
          entries,
          const ContentFilters(sources: <String>{'Original'}),
        ).map((CatalogueEntry e) => e.id),
        <String>['c'],
      );
      expect(
        applyContentFilters(
          entries,
          const ContentFilters(length: LengthPreset.thirteenTo24),
        ).map((CatalogueEntry e) => e.id),
        <String>['b'],
      );
      expect(
        applyContentFilters(
          entries,
          const ContentFilters(duration: DurationPreset.under30),
        ).map((CatalogueEntry e) => e.id),
        <String>['a', 'c'],
      );
    });

    test('active count includes the new facets', () {
      const ContentFilters filters = ContentFilters(
        genres: <String>{'Action'},
        excludedGenres: <String>{'Ecchi'},
        tags: <String>{'Shounen'},
        sources: <String>{'Manga'},
        length: LengthPreset.over50,
        duration: DurationPreset.thirtyTo60,
      );
      expect(filters.activeCount, 6);
    });

    test('saved presets are scoped per page and replace duplicates', () {
      const ContentFilters a = ContentFilters(genres: <String>{'Action'});
      const ContentFilters b = ContentFilters(genres: <String>{'Fantasy'});
      SavedFilterPresets.add(
        'page-a',
        const SavedFilterPreset(name: 'Mine', filters: a),
      );
      expect(SavedFilterPresets.read('page-a').single.filters.genres, a.genres);
      expect(SavedFilterPresets.read('page-b'), isEmpty);
      SavedFilterPresets.add(
        'page-a',
        const SavedFilterPreset(name: 'Mine', filters: b),
      );
      expect(SavedFilterPresets.read('page-a').single.filters.genres, b.genres);
      SavedFilterPresets.remove('page-a', 'Mine');
      expect(SavedFilterPresets.read('page-a'), isEmpty);
    });

    test('empty facets are hidden', () {
      final List<FilterFacet> facets = buildFilterFacets(
        ContentType.anime,
        <CatalogueEntry>[
          entry(id: 'a', genres: <String>['Action']),
        ],
      );
      final FilterFacet genre = facets.firstWhere(
        (FilterFacet facet) => facet.id == FilterFacetId.genre,
      );
      expect(genre.options.map((FilterFacetOption o) => o.value),
          <String>['Action']);
      expect(
          facets.any((FilterFacet f) => f.id == FilterFacetId.format), isTrue);
    });
  });

  group('CR-49 sheet', () {
    testWidgets('tracks the live count and toggles genres',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final List<CatalogueEntry> entries = <CatalogueEntry>[
        entry(id: 'a', genres: <String>['Action', 'Fantasy']),
        entry(id: 'b', genres: <String>['Fantasy']),
      ];
      ContentFilters? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(light: false, accent: AppColors.accent),
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showContentFilterSheet(
                      context,
                      initial: const ContentFilters(),
                      entries: entries,
                      type: ContentType.anime,
                      presetKey: 'test',
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Apply · 2'), findsOneWidget);

      final Finder genreSection =
          find.byKey(const ValueKey<String>('filter-section-toggle-genres'));
      await tester.ensureVisible(genreSection);
      await tester.tap(genreSection);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apply · 1'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apply · 2'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('filter-apply')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.genres, <String>{'Action'});
    });

    testWidgets('removed CR-49 extras are not in the sheet',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final List<CatalogueEntry> entries = <CatalogueEntry>[
        entry(id: 'a', tags: <String>['Shounen', 'Isekai']),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(light: false, accent: AppColors.accent),
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showContentFilterSheet(
                    context,
                    initial: const ContentFilters(),
                    entries: entries,
                    type: ContentType.anime,
                    presetKey: 'tags',
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('filter-tag-search')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-saved-presets')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-quick-presets')),
        findsNothing,
      );
      final Finder genreSection =
          find.byKey(const ValueKey<String>('filter-section-toggle-genres'));
      await tester.ensureVisible(genreSection);
      await tester.tap(genreSection);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
        findsOneWidget,
      );
    });
  });

  group('CR-49 persistence placeholder', () {
    test('ContentFilterSession still holds per-page state', () {
      const ContentFilters filters = ContentFilters(tags: <String>{'Isekai'});
      ContentFilterSession.reset();
      ContentFilterSession.write('page', filters);
      expect(ContentFilterSession.read('page')!.tags, <String>{'Isekai'});
      ContentFilterSession.reset('page');
      expect(ContentFilterSession.read('page'), isNull);
    });
  });
}
