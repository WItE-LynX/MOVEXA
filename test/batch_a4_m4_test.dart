import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';

List<CatalogueEntry> _entries(ContentType type) {
  return MockCatalogue.visibleAll()
      .where((CatalogueEntry entry) => entry.contentType == type)
      .toList(growable: false);
}

Future<void> _openSheet(
  WidgetTester tester, {
  required List<CatalogueEntry> entries,
  required ContentType type,
  ContentFilters initial = const ContentFilters(),
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(light: false, accent: AppColors.accent),
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showContentFilterSheet(
                context,
                initial: initial,
                entries: entries,
                type: type,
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
}

void main() {
  group('CR-60 facets', () {
    test('Movies and Series expose the backed format and status sections', () {
      final List<CatalogueEntry> entries = _entries(ContentType.movieTv);
      final Map<FilterFacetId, FilterFacet> facets =
          <FilterFacetId, FilterFacet>{
        for (final FilterFacet facet in buildFilterFacets(
          ContentType.movieTv,
          entries,
        ))
          facet.id: facet,
      };
      expect(
        facets[FilterFacetId.format]!
            .options
            .map((FilterFacetOption o) => o.value),
        containsAll(<String>['Movie', 'Series', 'Reality']),
      );
      expect(
        facets[FilterFacetId.status]!
            .options
            .map((FilterFacetOption o) => o.value),
        containsAll(<String>['Finished', 'Upcoming']),
      );
      expect(facets.containsKey(FilterFacetId.season), isFalse);
      expect(facets.containsKey(FilterFacetId.kind), isFalse);
    });

    test('Country starts with the briefed popular order', () {
      final List<CatalogueEntry> entries = _entries(ContentType.movieTv);
      final FilterFacet country = buildFilterFacets(
        ContentType.movieTv,
        entries,
      ).firstWhere((FilterFacet facet) => facet.id == FilterFacetId.origin);
      final List<String> values = country.options
          .map((FilterFacetOption option) => option.value)
          .toList();
      expect(values.first, 'India');
      expect(values.indexOf('Japanese'), lessThan(values.indexOf('Korean')));
      expect(values.indexOf('Korean'), lessThan(values.indexOf('Chinese')));
      expect(
        values.indexOf('Chinese'),
        lessThan(values.indexOf('Hollywood and US')),
      );
      expect(
          values.indexOf('Hollywood and US'), lessThan(values.indexOf('UK')));
    });

    test('Length buckets use per-type thresholds', () {
      expect(
        ContentLength.short.matches(
          type: ContentType.anime,
          count: 12,
          minutes: 24,
        ),
        isTrue,
      );
      expect(
        ContentLength.medium.matches(
          type: ContentType.anime,
          count: 24,
          minutes: 24,
        ),
        isTrue,
      );
      expect(
        ContentLength.long.matches(
          type: ContentType.anime,
          count: 27,
          minutes: 24,
        ),
        isTrue,
      );
      expect(
        ContentLength.short.matches(
          type: ContentType.movieTv,
          count: 1,
          minutes: 55,
        ),
        isTrue,
      );
      expect(
        ContentLength.long.matches(
          type: ContentType.movieTv,
          count: 1,
          minutes: 151,
        ),
        isTrue,
      );
      expect(
        ContentLength.short.matches(
          type: ContentType.manga,
          count: 30,
          minutes: 0,
        ),
        isTrue,
      );
      expect(
        ContentLength.medium.matches(
          type: ContentType.manga,
          count: 60,
          minutes: 0,
        ),
        isTrue,
      );
      expect(
        ContentLength.long.matches(
          type: ContentType.novel,
          count: 101,
          minutes: 0,
        ),
        isTrue,
      );
    });

    test('minimum score filters at half-point precision', () {
      final List<CatalogueEntry> entries = _entries(ContentType.anime);
      final List<CatalogueEntry> filtered = applyContentFilters(
        entries,
        const ContentFilters(minimumScore: 7.5),
      );
      expect(filtered, isNotEmpty);
      expect(
        filtered.every((CatalogueEntry entry) => entry.title.rating >= 7.5),
        isTrue,
      );
    });
  });

  group('CR-60 sheet', () {
    testWidgets('shows the ten sections in order and expands on demand',
        (WidgetTester tester) async {
      final List<CatalogueEntry> entries = _entries(ContentType.anime);
      await _openSheet(
        tester,
        entries: entries,
        type: ContentType.anime,
      );

      const List<String> order = <String>[
        'sort',
        'year',
        'status',
        'score',
        'season',
        'format',
        'genres',
        'language',
        'country',
        'length',
      ];
      for (final String id in order) {
        expect(
          find.byKey(ValueKey<String>('filter-section-$id')),
          findsOneWidget,
          reason: id,
        );
      }
      expect(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
        findsNothing,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('filter-section-toggle-genres')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-section-toggle-genres')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
        findsOneWidget,
      );
    });

    testWidgets('Kind and Country cannot contradict each other',
        (WidgetTester tester) async {
      final List<CatalogueEntry> entries = _entries(ContentType.anime);
      await _openSheet(
        tester,
        entries: entries,
        type: ContentType.anime,
      );
      final Finder country =
          find.byKey(const ValueKey<String>('filter-section-toggle-country'));
      await tester.ensureVisible(country);
      await tester.tap(country);
      await tester.pumpAndSettle();

      final Finder donghua = find
          .byKey(const ValueKey<String>('filter-option-kind-Donghua (China)'));
      await tester.ensureVisible(donghua);
      await tester.tap(donghua);
      await tester.pumpAndSettle();
      final FilterChip chinese = tester.widget<FilterChip>(
        find.byKey(const ValueKey<String>('filter-option-origin-Chinese')),
      );
      expect(chinese.selected, isTrue);

      final Finder japanese =
          find.byKey(const ValueKey<String>('filter-option-origin-Japanese'));
      await tester.ensureVisible(japanese);
      await tester.tap(japanese);
      await tester.pumpAndSettle();
      final FilterChip kind = tester.widget<FilterChip>(
        find.byKey(
            const ValueKey<String>('filter-option-kind-Donghua (China)')),
      );
      expect(kind.selected, isFalse);
      final FilterChip japaneseChip = tester.widget<FilterChip>(
        japanese,
      );
      expect(japaneseChip.selected, isTrue);
    });

    testWidgets('Reset clears the live count and Apply returns the state',
        (WidgetTester tester) async {
      final List<CatalogueEntry> entries = _entries(ContentType.anime);
      ContentFilters? result;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
      final Finder genreSection =
          find.byKey(const ValueKey<String>('filter-section-toggle-genres'));
      await tester.ensureVisible(genreSection);
      await tester.tap(genreSection);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
      );
      await tester.pumpAndSettle();
      final String before =
          tester.widget<Text>(find.textContaining('Apply ·').first).data!;
      await tester.tap(find.byKey(const ValueKey<String>('filter-reset')));
      await tester.pumpAndSettle();
      final String after =
          tester.widget<Text>(find.textContaining('Apply ·').first).data!;
      expect(after, isNot(before));
      await tester.tap(
        find.byKey(const ValueKey<String>('filter-option-genre-Action')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('filter-apply')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.genres, <String>{'Action'});
    });
  });
}
