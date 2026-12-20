import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/languages.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/core/progress/progress_models.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/content_widgets.dart';
import 'package:movexa/core/ui/poster_card.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/catalogue/data/mock_providers.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/discovery/genres_screen.dart';
import 'package:movexa/features/discovery/search_screen.dart';
import 'package:movexa/features/discovery/see_all_screen.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/settings/content_language_sheet.dart';
import 'package:movexa/features/settings/customise_home_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/settings/streaming_provider_screen.dart';
import 'package:movexa/features/settings/streaming_services_screen.dart';
import 'package:movexa/features/sources/source_capabilities.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

List<CatalogueEntry> _entriesOf(ContentType type) {
  return MockCatalogue.visibleAll()
      .where((CatalogueEntry entry) => entry.contentType == type)
      .toList(growable: false);
}

Future<AppSettingsController> _pumpHome(
  WidgetTester tester, {
  AppSettingsController? settings,
}) async {
  usePhoneSize(tester);
  final AppSettingsController controller = settings ?? await testSettings();
  await tester.pumpWidget(
    testApp(
      const HomeScreen(repository: MockHomeRepository(delay: Duration.zero)),
      controller,
    ),
  );
  await pumpSettled(tester);
  return controller;
}

void main() {
  group('CR-27 streaming providers', () {
    test('Movies & Series sees every provider and other types see none', () {
      final List<String> movieIds = providersForType(ContentType.movieTv)
          .map((StreamingProvider provider) => provider.id)
          .toList();
      expect(movieIds.length, kStreamingProviders.length - 1);
      expect(movieIds, isNot(contains('crunchyroll')));

      final List<String> animeIds = providersForType(ContentType.anime)
          .map((StreamingProvider provider) => provider.id)
          .toList();
      expect(animeIds, contains('crunchyroll'));
      expect(animeIds, isNot(contains('hbo')));
      expect(providersForType(ContentType.manga), isEmpty);
      expect(providersForType(ContentType.novel), isEmpty);
    });

    test('provider catalogues never show a type the provider lacks', () {
      final List<CatalogueEntry> crunchyroll = titlesForProvider(
        providerById('crunchyroll')!,
      );
      expect(crunchyroll, isNotEmpty);
      expect(
        crunchyroll.every(
          (CatalogueEntry entry) => entry.contentType == ContentType.anime,
        ),
        isTrue,
      );

      final List<CatalogueEntry> hbo = titlesForProvider(providerById('hbo')!);
      expect(hbo, isNotEmpty);
      expect(
        hbo.any(
          (CatalogueEntry entry) => entry.contentType == ContentType.anime,
        ),
        isFalse,
      );
    });

    test('provider logos come only from the supplied files', () {
      int withLogo = 0;
      for (final StreamingProvider provider in kStreamingProviders) {
        expect(provider.initial, provider.name.substring(0, 1));
        if (provider.hasLogo) {
          withLogo++;
          expect(
            File(provider.logoAsset!).existsSync(),
            isTrue,
            reason: provider.id,
          );
          if (provider.logoLightAsset != null) {
            expect(
              File(provider.logoLightAsset!).existsSync(),
              isTrue,
              reason: provider.id,
            );
          }
        } else {
          expect(
            <String>{
              'hulu',
              'jiohotstar',
              'peacock',
              'sonyliv',
              'zee5',
            },
            contains(provider.id),
          );
        }
      }
      expect(withLogo, 73);
    });

    testWidgets('Streaming services is a real grid only in Movies & Series',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const StreamingServicesScreen(), settings),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('streaming-provider-crunchyroll')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('streaming-provider-zee5')),
        findsOneWidget,
      );

      settings.setContentType(ContentType.anime);
      await tester.pumpAndSettle();
      expect(
        find.text('Streaming services live in Movies & Series'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('streaming-provider-crunchyroll')),
        findsNothing,
      );
    });

    testWidgets('provider page splits new releases and more, anime only',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('crunchyroll')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New releases'), findsOneWidget);
      expect(find.text('More from Crunchyroll'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('provider-title-astra-vale')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('provider-title-last-cartographer'),
        ),
        findsNothing,
      );
    });

    testWidgets('Home and Customise Home gate the row to Movies & Series',
        (WidgetTester tester) async {
      final AppSettingsController settings = await _pumpHome(tester);
      final HomeScreenState state =
          tester.state<HomeScreenState>(find.byType(HomeScreen));

      expect(find.text('Streaming services'), findsOneWidget);

      state.openSwitcher();
      await pumpSettled(tester);
      await tester.tap(find.byKey(const ValueKey<String>('section-manga')));
      await pumpSettled(tester);
      expect(find.text('Streaming services'), findsNothing);

      await tester.pumpWidget(
        testApp(const CustomiseHomeScreen(), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('Streaming services'), findsNothing);

      settings.setContentType(ContentType.movieTv);
      await tester.pumpAndSettle();
      expect(find.text('Streaming services'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
    testWidgets('Settings hides Streaming services outside Movies & Series',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'content_prefs.type': 'manga'},
      );
      // A cold launch now always opens Movies & Series; the gating test sets
      // the live section explicitly to keep checking Manga behaviour.
      settings.setContentType(ContentType.manga);
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'streaming',
      );
      await tester.pumpAndSettle();
      expect(find.text('Streaming services'), findsNothing);

      settings.setContentType(ContentType.movieTv);
      await tester.pumpAndSettle();
      expect(find.text('Streaming services'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
  group('CR-28 local progress', () {
    test('only 5-95 % entries of the current type continue', () async {
      final AppSettingsController settings = await testSettings();
      settings.recordProgress(
        titleId: 'astra-vale',
        contentType: ContentType.anime,
        unit: 'Episode 1',
        percent: 0.42,
      );
      settings.recordProgress(
        titleId: 'last-cartographer',
        contentType: ContentType.movieTv,
        unit: 'Episode 3',
        percent: 0.50,
      );
      settings.recordProgress(
        titleId: 'neon-koi',
        contentType: ContentType.anime,
        unit: 'Episode 2',
        percent: 0.02,
      );
      settings.recordProgress(
        titleId: 'glass-horizon',
        contentType: ContentType.anime,
        unit: 'Episode 5',
        percent: 0.97,
      );

      expect(
        settings
            .continueProgressFor(ContentType.anime)
            .map((ProgressEntry entry) => entry.titleId),
        <String>['astra-vale'],
      );
      expect(
        settings
            .continueProgressFor(ContentType.movieTv)
            .map((ProgressEntry entry) => entry.titleId),
        <String>['last-cartographer'],
      );
      expect(settings.continueProgressFor(ContentType.manga), isEmpty);
    });

    test('the 5 % and 95 % boundaries are inclusive', () {
      ProgressEntry at(double percent) => ProgressEntry(
            profileId: AppSettingsController.localProfileId,
            titleId: 'boundary',
            contentType: ContentType.movieTv,
            unit: 'Episode 1',
            percent: percent,
            updatedAt: DateTime(2026),
          );
      expect(at(0.05).inContinueRange, isTrue);
      expect(at(0.95).inContinueRange, isTrue);
      expect(at(0.0499).inContinueRange, isFalse);
      expect(at(0.9501).inContinueRange, isFalse);
    });

    test('progress persists chapter and page across a restart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController first = AppSettingsController(prefs);
      first.recordProgress(
        titleId: 'ink-and-iron',
        contentType: ContentType.manga,
        unit: 'Chapter 4 Â· page 7',
        percent: 0.30,
        chapter: 4,
        page: 7,
      );

      final AppSettingsController second = AppSettingsController(prefs);
      final ProgressEntry? restored = second.progressForTitle('ink-and-iron');
      expect(restored, isNotNull);
      expect(restored!.chapter, 4);
      expect(restored.page, 7);
      expect(restored.unit, 'Chapter 4 Â· page 7');
      expect(restored.percent, closeTo(0.30, 0.0001));
      expect(restored.contentType, ContentType.manga);
    });

    test('removeProgress drops only the selected title', () async {
      final AppSettingsController settings = await testSettings();
      settings.recordProgress(
        titleId: 'astra-vale',
        contentType: ContentType.anime,
        unit: 'Episode 1',
        percent: 0.4,
      );
      settings.recordProgress(
        titleId: 'neon-koi',
        contentType: ContentType.anime,
        unit: 'Episode 2',
        percent: 0.5,
      );
      settings.removeProgress('astra-vale');
      expect(settings.progressForTitle('astra-vale'), isNull);
      expect(settings.progressForTitle('neon-koi'), isNotNull);
      expect(settings.continueProgressFor(ContentType.anime).length, 1);
    });

    test('the debug seed replaces rows for the active profile', () async {
      final AppSettingsController settings = await testSettings();
      final bool seeded = settings.debugSeedProgress(<ProgressEntry>[
        ProgressEntry(
          profileId: AppSettingsController.localProfileId,
          titleId: 'astra-vale',
          contentType: ContentType.anime,
          unit: 'Episode 2',
          percent: 0.35,
          updatedAt: DateTime(2026, 1, 1),
        ),
        ProgressEntry(
          profileId: 'someone-else',
          titleId: 'neon-koi',
          contentType: ContentType.anime,
          unit: 'Episode 1',
          percent: 0.4,
          updatedAt: DateTime(2026, 1, 2),
        ),
      ]);
      expect(seeded, isTrue);
      expect(settings.progressForTitle('astra-vale'), isNotNull);
      expect(settings.progressForTitle('neon-koi'), isNull);
    });

    testWidgets('long-press removes a Continue card after confirmation',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      final String id = MockCatalogue.forType(ContentType.movieTv).first.id;
      settings.recordProgress(
        titleId: id,
        contentType: ContentType.movieTv,
        unit: 'Episode 2',
        percent: 0.42,
      );
      await _pumpHome(tester, settings: settings);
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('continue-card-0')),
        const ValueKey<String>('home-scroll'),
      );
      // ensureVisible parks the card at the top edge, under the Home top bar.
      // Pull the list back down so the card sits in the clear.
      await tester.drag(
        find.byKey(const ValueKey<String>('home-scroll')),
        const Offset(0, 160),
      );
      await pumpSettled(tester);

      await tester.longPress(
        find.byKey(const ValueKey<String>('continue-card-0')),
      );
      await pumpSettled(tester);
      expect(find.text('Remove from Continue Watching?'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('continue-remove-confirm')),
      );
      await pumpSettled(tester);
      expect(settings.progressForTitle(id), isNull);
      expect(
        find.byKey(const ValueKey<String>('continue-card-0')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Resume keeps the saved position when the detail writes it',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final CatalogueEntry entry = MockCatalogue.entryFor('last-cartographer')!;
      final ProgressEntry saved = ProgressEntry(
        profileId: AppSettingsController.localProfileId,
        titleId: entry.id,
        contentType: ContentType.movieTv,
        unit: 'Episode 3',
        percent: 0.42,
        updatedAt: DateTime(2026, 1, 1),
      );
      settings.recordProgress(
        titleId: saved.titleId,
        contentType: saved.contentType,
        unit: saved.unit,
        percent: saved.percent,
      );

      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(entry: entry, resumeProgress: saved),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.textContaining('Saved position: Episode 3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('detail-primary')));
      await tester.pumpAndSettle();
      final ProgressEntry? after = settings.progressForTitle(entry.id);
      expect(after, isNotNull);
      expect(after!.percent, closeTo(0.42, 0.0001));
      expect(after.unit, 'Episode 3');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('CR-29 shared filters', () {
    test('audio-language filtering uses dubs and is watching-only', () {
      final List<CatalogueEntry> anime = applyContentFilters(
        _entriesOf(ContentType.anime),
        const ContentFilters(audioLanguages: <String>{'Hindi'}),
      );
      final List<String> animeIds =
          anime.map((CatalogueEntry entry) => entry.id).toList();
      expect(animeIds, contains('astra-vale'));
      expect(animeIds, isNot(contains('neon-koi')));
      // Glass Horizon carries Hindi subtitles, not a Hindi dub.
      expect(animeIds, isNot(contains('glass-horizon')));

      // CR-38: Manga and Novels never expose a language facet.
      expect(
        buildFilterFacets(
          ContentType.manga,
          _entriesOf(ContentType.manga),
        ).where(
          (FilterFacet facet) => facet.id == FilterFacetId.audio,
        ),
        isEmpty,
      );
      final List<String> mangaIds = applyContentFilters(
        _entriesOf(ContentType.manga),
        const ContentFilters(audioLanguages: <String>{'Spanish'}),
      ).map((CatalogueEntry entry) => entry.id).toList();
      expect(mangaIds, isEmpty);
    });

    test('origin, release presets and custom ranges narrow the grid', () {
      final List<CatalogueEntry> movies = _entriesOf(ContentType.movieTv);
      final List<String> japan = applyContentFilters(
        _entriesOf(ContentType.anime),
        const ContentFilters(kinds: <String>{'Anime (Japan)'}),
      ).map((CatalogueEntry entry) => entry.title.origin).toSet().toList();
      expect(japan, <String>['Japan']);

      final List<int> thisYear = applyContentFilters(
        movies,
        const ContentFilters(release: ReleasePreset.thisYear),
        now: DateTime(2026, 12, 1),
      ).map((CatalogueEntry entry) => entry.title.releaseYear).toSet().toList();
      expect(thisYear, <int>[2026]);

      final List<int> custom = applyContentFilters(
        movies,
        const ContentFilters(
          release: ReleasePreset.custom,
          fromYear: 2024,
          toYear: 2025,
        ),
        now: DateTime(2026, 12, 1),
      ).map((CatalogueEntry entry) => entry.title.releaseYear).toList();
      expect(custom, isNotEmpty);
      expect(custom.every((int year) => year >= 2024 && year <= 2025), isTrue);
    });

    test('sort orders stay deterministic', () {
      final List<CatalogueEntry> movies = _entriesOf(ContentType.movieTv);
      final List<CatalogueEntry> newest = applyContentFilters(
        movies,
        const ContentFilters(sort: ContentSort.newest),
        now: DateTime(2026, 12, 1),
      );
      for (int index = 1; index < newest.length; index++) {
        expect(
          newest[index - 1].title.releaseYear,
          greaterThanOrEqualTo(newest[index].title.releaseYear),
        );
      }

      final List<CatalogueEntry> rating = applyContentFilters(
        movies,
        const ContentFilters(sort: ContentSort.rating),
      );
      for (int index = 1; index < rating.length; index++) {
        expect(
          rating[index - 1].title.rating,
          greaterThanOrEqualTo(rating[index].title.rating),
        );
      }

      final List<CatalogueEntry> az = applyContentFilters(
        movies,
        const ContentFilters(sort: ContentSort.az),
      );
      for (int index = 1; index < az.length; index++) {
        expect(
          az[index - 1].title.title.toLowerCase().compareTo(
                az[index].title.title.toLowerCase(),
              ),
          lessThanOrEqualTo(0),
        );
      }
    });

    test('active filters are counted for the badge and the bar', () {
      const ContentFilters filters = ContentFilters(
        audioLanguages: <String>{'Hindi'},
        kinds: <String>{'Anime (Japan)'},
        release: ReleasePreset.thisYear,
        sort: ContentSort.newest,
      );
      expect(filters.isActive, isTrue);
      expect(filters.activeCount, 4);
      expect(filters.cleared().isActive, isFalse);
      expect(filters.cleared().activeCount, 0);
    });

    testWidgets(
        'See All shows the filter bar, chips and a filtered empty state',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<CatalogueEntry> entries = _entriesOf(ContentType.movieTv);

      await tester.pumpWidget(
        testApp(
          SeeAllScreen(
            title: 'Movies',
            entries: entries,
            initialFilters: const ContentFilters(
              audioLanguages: <String>{'Hindi'},
              sort: ContentSort.az,
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('see-all-filter')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.text('Filters Â· 2'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('filter-chip-audio-Hindi')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-chip-sort')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        testApp(
          SeeAllScreen(
            key: const ValueKey<String>('see-all-filtered'),
            title: 'Movies',
            entries: entries,
            initialFilters: const ContentFilters(
              origins: <String>{'Atlantis'},
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No titles match these filters'), findsOneWidget);

      await tester.tap(find.text('Reset filters'));
      await tester.pumpAndSettle();
      expect(find.text('No titles match these filters'), findsNothing);
      expect(
        find.byKey(ValueKey<String>('see-all-${entries.first.id}')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Genres, Search and provider pages open the same sheet',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();

      await tester.pumpWidget(testApp(const GenresScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('genres-filter')));
      await tester.pumpAndSettle();
      expect(find.text('Filter genres'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(testApp(const SearchScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('search-field')),
        'the',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('search-filter')));
      await tester.pumpAndSettle();
      expect(find.text('Filter results'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('netflix')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('provider-filter')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Netflix'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('CR-30 content language', () {
    test('badges prefer the chosen dub, then DUB/SUB, then a translation', () {
      final CatalogueEntry astra = MockCatalogue.entryFor('astra-vale')!;
      expect(
        posterLanguageBadge(astra.title, ContentType.anime, 'Hindi'),
        'HINDI',
      );
      expect(
        posterLanguageBadge(astra.title, ContentType.anime, 'Tamil'),
        'DUB',
      );
      // English is the fallback dub language, so an English-only claim is a
      // dub badge rather than an ENGLISH original badge.
      expect(
        posterLanguageBadge(astra.title, ContentType.anime, 'English'),
        'DUB',
      );

      final CatalogueEntry subtitled = MockCatalogue.entryFor('static-bloom')!;
      expect(
        posterLanguageBadge(subtitled.title, ContentType.anime, 'English'),
        'SUB',
      );

      // CR-38: reading types never show a language badge, even when the
      // chosen language appears in their translations.
      final CatalogueEntry ink = MockCatalogue.entryFor('ink-and-iron')!;
      expect(
        posterLanguageBadge(ink.title, ContentType.manga, 'Hindi'),
        isNull,
      );
      expect(
        posterLanguageBadge(ink.title, ContentType.manga, 'German'),
        isNull,
      );
    });

    test('original language proves only itself, never a chosen dub', () {
      const MediaTitle hindiOriginal = MediaTitle(
        id: 'local-movie-9001',
        title: 'Hindi Original',
        tagline: '2026 · Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'Hindi',
      );
      // The original audio is really available; the picker is about audio a
      // source can serve, and original Hindi is exactly that.
      expect(
        languageAvailableFor(hindiOriginal, ContentType.movieTv, 'Hindi'),
        isTrue,
      );
      expect(
        posterLanguageBadge(hindiOriginal, ContentType.movieTv, 'Hindi'),
        'HINDI',
      );
      // Even a different dub list cannot turn an original Hindi title into a
      // DUB pill for the chosen Hindi audio.
      const MediaTitle hindiWithEnglishDub = MediaTitle(
        id: 'local-movie-9002',
        title: 'Hindi Original',
        tagline: '2026 · Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'Hindi',
        dubLanguages: <String>['English'],
      );
      expect(
        posterLanguageBadge(hindiWithEnglishDub, ContentType.movieTv, 'Hindi'),
        'HINDI',
      );
      expect(
        titleWithLanguage(hindiOriginal, ContentType.movieTv, 'Hindi'),
        'Hindi Original',
      );
      expect(
        posterLanguageBadge(
          hindiOriginal,
          ContentType.movieTv,
          'Hindi',
          observedAudio: const <String>['hindi'],
        ),
        'HINDI',
      );

      // An English original with a different chosen language is a DUB/SUB
      // preference, never an ENGLISH badge. Only a real source observation can
      // add the chosen Hindi badge on top.
      const MediaTitle englishOriginal = MediaTitle(
        id: 'local-movie-9003',
        title: 'English Original',
        tagline: '2026 · Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'English',
      );
      expect(
        posterLanguageBadge(englishOriginal, ContentType.movieTv, 'Hindi'),
        'DUB',
      );
      expect(
        posterLanguageBadge(englishOriginal, ContentType.movieTv, 'English'),
        'DUB',
      );
      // Selecting English never prints ENGLISH, even when English is missing.
      const MediaTitle hindiOriginalOnly = MediaTitle(
        id: 'local-movie-9004',
        title: 'Hindi Only',
        tagline: '2026 Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'Hindi',
      );
      expect(
        posterLanguageBadge(hindiOriginalOnly, ContentType.movieTv, 'English'),
        'SUB',
      );
      expect(
        posterLanguageBadge(
          englishOriginal,
          ContentType.movieTv,
          'Hindi',
          observedAudio: const <String>['hindi'],
        ),
        'HINDI',
      );

      // Anime has no originalLanguage in AniList metadata, so the real
      // country of origin supplies the original audio language.
      const MediaTitle animeJapan = MediaTitle(
        id: 'anilist-100',
        title: 'Anime Original',
        tagline: '2026 · TV',
        synopsis: '',
        type: 'TV',
        year: 2026,
        rating: 8.1,
        genres: <String>['Action'],
        artIndex: 1,
        origin: 'Japan',
      );
      expect(
        posterLanguageBadge(animeJapan, ContentType.anime, 'Hindi'),
        'SUB',
      );
      expect(
        posterLanguageBadge(
          animeJapan,
          ContentType.anime,
          'Hindi',
          observedAudio: const <String>['hindi'],
        ),
        'HINDI',
      );
      // TMDB titles follow the same truth rules as every other watching
      // title: a real dub prints the chosen language, otherwise DUB/SUB.
      const MediaTitle tmdbTitle = MediaTitle(
        id: 'tmdb-movie-9009',
        title: 'TMDB Title',
        tagline: '2026 � Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'English',
        dubLanguages: <String>['Hindi'],
      );
      expect(
        posterLanguageBadge(tmdbTitle, ContentType.movieTv, 'Hindi'),
        'HINDI',
      );
      expect(
        posterLanguageBadge(
          tmdbTitle,
          ContentType.movieTv,
          'Hindi',
          observedAudio: const <String>['hindi'],
        ),
        'HINDI',
      );
      expect(
        posterLanguageBadge(tmdbTitle, ContentType.movieTv, 'Tamil'),
        'DUB',
      );
      // Reading types still never show an audio badge.
      expect(
        posterLanguageBadge(hindiOriginal, ContentType.manga, 'Hindi'),
        isNull,
      );
    });

    testWidgets('search result rows keep the compact language badge',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'app.startupType': 'Anime'},
      );
      await tester.pumpWidget(testApp(const SearchScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('search-field')),
        'astra',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('search-result-astra-vale')),
        findsOneWidget,
      );
      // Astra is a Japanese anime with real English/Hindi dubs; the default
      // English choice is the fallback dub pill, exactly like its poster.
      expect(find.text('DUB'), findsWidgets);

      // Reading rows never draw an audio badge, even with the same layout.
      final CatalogueEntry ink = MockCatalogue.entryFor('ink-and-iron')!;
      await tester.pumpWidget(
        testApp(Scaffold(body: LibraryRow(entry: ink)), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('DUB'), findsNothing);
      expect(find.text('HINDI'), findsNothing);
    });

    testWidgets('an installed-source observation draws the chosen badge',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      const MediaTitle title = MediaTitle(
        id: 'local-movie-9001',
        title: 'Source Verified',
        tagline: '2026 · Movie',
        synopsis: '',
        type: 'Movie',
        year: 2026,
        rating: 8.1,
        genres: <String>['Drama'],
        artIndex: 1,
        originalLanguage: 'English',
      );
      final AppSettingsController settings = await testSettings(
        <String, Object>{'content_prefs.language': 'Hindi'},
      );
      SourceCapabilityStore(settings).recordTitleAudio(title.id, <String>{
        'hindi',
      });
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: Center(
              child: PosterCard(
                title: title.title,
                artIndex: title.artIndex,
                mediaTitle: title,
                contentType: ContentType.movieTv,
                rating: title.rating,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('HINDI'), findsOneWidget);
    });

    testWidgets('choosing Hindi changes the badge, never the poster title',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final CatalogueEntry astra = MockCatalogue.entryFor('astra-vale')!;
      final AppSettingsController settings = await testSettings(
        <String, Object>{'content_prefs.language': 'Hindi'},
      );
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: Center(
              child: PosterCard(
                title: astra.title.title,
                artIndex: astra.title.artIndex,
                mediaTitle: astra.title,
                contentType: ContentType.anime,
                rating: astra.title.rating,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Astra Vale'), findsOneWidget);
      expect(find.text('HINDI'), findsOneWidget);
      expect(find.textContaining('[Hindi]'), findsNothing);
    });

    test('content language never rewrites the title text', () {
      final CatalogueEntry astra = MockCatalogue.entryFor('astra-vale')!;
      expect(
        titleWithLanguage(astra.title, ContentType.anime, 'Hindi'),
        'Astra Vale',
      );
      expect(
        titleWithLanguage(astra.title, ContentType.anime, 'English'),
        'Astra Vale',
      );

      // Reading types keep their metadata names too.
      final CatalogueEntry ink = MockCatalogue.entryFor('ink-and-iron')!;
      expect(
        titleWithLanguage(ink.title, ContentType.manga, 'Hindi'),
        'Ink & Iron',
      );
      expect(
        titleWithLanguage(ink.title, ContentType.manga, 'French'),
        'Ink & Iron',
      );
    });

    test('the picker lists common languages first with native names', () {
      expect(kCommonContentLanguages.length, greaterThanOrEqualTo(20));
      expect(kContentLanguages.length,
          greaterThan(kCommonContentLanguages.length));
      expect(kCommonContentLanguages.first.name, 'English');
      expect(
        kCommonContentLanguages
            .map((ContentLanguage language) => language.name),
        containsAll(<String>['Hindi', 'Japanese', 'Spanish']),
      );
      final ContentLanguage? hindi = contentLanguageByName('Hindi');
      expect(hindi, isNotNull);
      expect(hindi!.nativeName, isNot('Hindi'));
      expect(
        searchContentLanguages('japan')
            .map((ContentLanguage language) => language.name),
        contains('Japanese'),
      );
      expect(searchContentLanguages('zzzzz'), isEmpty);
    });

    test('the choice persists across a controller restart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController first = AppSettingsController(prefs);
      expect(first.contentLanguageChosen, isFalse);
      expect(first.contentLanguagePromptPending, isTrue);
      first.setContentLanguage('Hindi');

      final AppSettingsController second = AppSettingsController(prefs);
      expect(second.contentLanguage, 'Hindi');
      expect(second.contentLanguageChosen, isTrue);
      expect(second.contentLanguagePromptPending, isFalse);

      second.skipContentLanguage();
      final AppSettingsController third = AppSettingsController(prefs);
      expect(third.contentLanguage, 'Hindi');
      expect(third.contentLanguageChosen, isTrue);
      expect(third.contentLanguagePromptPending, isFalse);
    });

    testWidgets('the first-launch sheet appears once and Skip is remembered',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'content_prefs.languageChosen': false},
      );
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
            repository: MockHomeRepository(delay: Duration.zero),
          ),
          settings,
        ),
      );
      await pumpSettled(tester);

      expect(find.text('Choose your content language'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('content-language-skip')),
      );
      await pumpSettled(tester);
      expect(settings.contentLanguageChosen, isTrue);
      expect(find.text('Choose your content language'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
            repository: MockHomeRepository(delay: Duration.zero),
          ),
          settings,
        ),
      );
      await pumpSettled(tester);
      expect(find.text('Choose your content language'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('an existing install sees the versioned picker exactly once',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{
          'content_prefs.languageChosen': true,
          'content_prefs.onboardingVersion': 0,
        },
      );
      expect(settings.contentLanguagePromptPending, isTrue);
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
            repository: MockHomeRepository(delay: Duration.zero),
          ),
          settings,
        ),
      );
      await pumpSettled(tester);
      expect(find.text('Choose your content language'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('content-language-skip')),
      );
      await pumpSettled(tester);
      expect(settings.contentLanguagePromptPending, isFalse);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController restarted = AppSettingsController(prefs);
      expect(restarted.contentLanguagePromptPending, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('picking a language stores it and closes the sheet',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'content_prefs.languageChosen': false},
      );
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
            repository: MockHomeRepository(delay: Duration.zero),
          ),
          settings,
        ),
      );
      await pumpSettled(tester);

      await tester.tap(
        find.byKey(const ValueKey<String>('content-language-Hindi')),
      );
      await pumpSettled(tester);
      expect(settings.contentLanguage, 'Hindi');
      expect(settings.contentLanguageChosen, isTrue);
      expect(find.text('Choose your content language'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('list rows keep the metadata title without a language suffix',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const SearchScreen(initialUniversal: true), settings),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('search-field')),
        'astra',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('Astra Vale'), findsOneWidget);
      expect(find.textContaining('[English]'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('the picker search filters by English and native names',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const ContentLanguageListHarness(), settings),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('content-language-search')),
        'japan',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('content-language-Japanese')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('content-language-English')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Settings search finds Content language and opens it',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'content language',
      );
      await tester.pumpAndSettle();
      expect(find.text('Content language'), findsOneWidget);

      await tester.tap(find.text('Content language'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('content-language-screen')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}

/// Keeps the picker in a real Scaffold for the widget test.
class ContentLanguageListHarness extends StatelessWidget {
  const ContentLanguageListHarness({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          ContentLanguageList(
            selected: 'English',
            onSelected: _ignore,
            showHeaders: false,
          ),
        ],
      ),
    );
  }

  static void _ignore(String _) {}
}
