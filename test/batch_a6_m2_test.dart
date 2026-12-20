import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/content_widgets.dart';
import 'package:movexa/core/ui/state_views.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/discovery/genres_screen.dart';
import 'package:movexa/features/discovery/search_screen.dart';
import 'package:movexa/features/discovery/see_all_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_mapping.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';
import 'package:movexa/features/metadata/data/tmdb_queries.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';

import 'test_harness.dart';

const String token = 'test-read-token-123';

Map<String, dynamic> _titleJson({int id = 603}) => <String, dynamic>{
      'id': id,
      'media_type': 'movie',
      'title': 'Fixture Movie',
      'name': 'Fixture Movie',
      'original_title': 'Fixture Movie',
      'original_name': 'Fixture Movie',
      'overview': 'A fixture used by the M2 query tests.',
      'poster_path': null,
      'backdrop_path': null,
      'release_date': '2019-01-01',
      'first_air_date': '2019-01-01',
      'vote_average': 7.5,
      'vote_count': 250,
      'popularity': 10.0,
      'original_language': 'en',
      'origin_country': <String>['US'],
      'status': 'Released',
      'adult': false,
      'genre_ids': <int>[18],
    };

String _listBody() => jsonEncode(<String, dynamic>{
      'page': 1,
      'total_pages': 1,
      'total_results': 1,
      'results': <Map<String, dynamic>>[_titleJson()],
    });

String _genreBody() => jsonEncode(<String, dynamic>{
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 18, 'name': 'Drama'},
        <String, dynamic>{'id': 27, 'name': 'Horror'},
        <String, dynamic>{'id': 35, 'name': 'Comedy'},
      ],
    });

class _FakeTransport implements MetadataTransport {
  _FakeTransport();

  final List<Uri> calls = <Uri>[];

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by TMDB');
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls.add(uri);
    final String body =
        uri.path.contains('/genre/') ? _genreBody() : _listBody();
    return MetadataResponse(statusCode: 200, body: body);
  }
}

/// Holds the genre response until the test releases it.
class _DelayedGenreTransport extends _FakeTransport {
  final Completer<void> gate = Completer<void>();

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls.add(uri);
    if (uri.path.contains('/genre/')) {
      await gate.future;
      return MetadataResponse(statusCode: 200, body: _genreBody());
    }
    return MetadataResponse(statusCode: 200, body: _listBody());
  }
}

/// The first genre request is empty, the second returns the vocabulary.
class _EmptyThenGenresTransport extends _FakeTransport {
  int genreCalls = 0;

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls.add(uri);
    if (uri.path.contains('/genre/')) {
      genreCalls += 1;
      // `genres()` asks for movies and TV separately. Both calls in the first
      // round fail; the retry round returns the vocabulary.
      return MetadataResponse(
        statusCode: 200,
        body: genreCalls <= 2 ? '{"genres":[]}' : _genreBody(),
      );
    }
    return MetadataResponse(statusCode: 200, body: _listBody());
  }
}

/// Returns a full page of titles per `page`, so See All paging can be tested
/// without a socket.
class _PagedTransport extends _FakeTransport {
  _PagedTransport();

  static const int perPage = 24;

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls.add(uri);
    if (uri.path.contains('/genre/')) {
      return MetadataResponse(statusCode: 200, body: _genreBody());
    }
    final int page = int.tryParse(uri.queryParameters['page'] ?? '1') ?? 1;
    return MetadataResponse(
      statusCode: 200,
      body: jsonEncode(<String, dynamic>{
        'page': page,
        'total_pages': 20,
        'total_results': perPage * 20,
        'results': <Map<String, dynamic>>[
          for (int index = 0; index < perPage; index++)
            _titleJson(id: page * 1000 + index),
        ],
      }),
    );
  }
}

TmdbProvider _provider(_FakeTransport transport) {
  return TmdbProvider(
    TmdbClient(
      config: const TmdbConfig(readToken: token),
      transport: transport,
      cache: MemoryMetadataCache(),
      sleep: (Duration _) async {},
    ),
  );
}

Iterable<Uri> _discoverCalls(
  _FakeTransport transport, {
  String type = 'movie',
}) =>
    transport.calls.where((Uri uri) => uri.path == '/3/discover/$type');

void main() {
  group('CR-74 chip mapping', () {
    test('every local Movies & Series chip has a real TMDB query, in order',
        () {
      for (final RailDefinition rail in homeRailsFor(ContentType.movieTv)) {
        final List<String> local =
            rail.chips.map((RailChip chip) => chip.id).toList(growable: false);
        final List<String> remote =
            tmdbChipsFor(rail.id).map((TmdbChipSpec chip) => chip.id).toList(
                  growable: false,
                );
        expect(remote, local, reason: 'rail ${rail.id} chip order');
        for (final String chipId in local) {
          expect(
            tmdbChipCriteria(rail.id, chipId),
            isNotNull,
            reason: 'rail ${rail.id} chip $chipId must be backed by TMDB',
          );
        }
      }
      expect(tmdbChipsFor('nowPlaying'), isEmpty);
      expect(tmdbChipsFor('trendingNow'), isEmpty);
    });

    test('filter sheet only exposes TMDB-backed facets in remote mode', () {
      final List<FilterFacet> facets = buildFilterFacets(
        ContentType.movieTv,
        const <CatalogueEntry>[],
        includeEmpty: true,
      );
      final Set<FilterFacetId> ids =
          facets.map((FilterFacet facet) => facet.id).toSet();
      expect(ids, contains(FilterFacetId.format));
      expect(ids, contains(FilterFacetId.status));
      expect(ids, contains(FilterFacetId.origin));
      expect(ids, contains(FilterFacetId.genre));
      expect(ids, contains(FilterFacetId.originalLanguage));
      expect(ids, isNot(contains(FilterFacetId.season)));
      expect(ids, isNot(contains(FilterFacetId.audio)));
    });

    test('country and language helpers map only known values', () {
      expect(tmdbCountryCode('India'), 'IN');
      expect(tmdbCountryCode('India · South Indian'), 'IN');
      expect(tmdbCountryCode('United States'), 'US');
      expect(tmdbCountryCode('Atlantis'), isNull);
      expect(tmdbLanguageCode('Hindi'), 'hi');
      expect(tmdbLanguageCode('Tamil'), 'ta');
      expect(tmdbLanguageCode('Klingon'), isNull);
      expect(tmdbLanguageName('hi'), 'Hindi');
      expect(tmdbLanguageName('sv'), 'Swedish');
      // A code with no known display name must never reach the language badge.
      expect(tmdbLanguageName('xx'), '');
    });
  });

  group('CR-74 provider rail queries', () {
    test('Bollywood maps to India + Hindi discover, never trending', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail('trendingMovies', chipId: 'bollywood');
      expect(transport.calls.any((Uri uri) => uri.path.contains('/trending/')),
          isFalse);
      final List<Uri> discover = _discoverCalls(transport).toList();
      expect(discover, hasLength(1));
      final Map<String, String> query = discover.single.queryParameters;
      expect(query['with_origin_country'], 'IN');
      expect(query['with_original_language'], 'hi');
      expect(query['include_adult'], 'false');
      expect(query['sort_by'], 'popularity.desc');
      expect(query.keys.any((String key) => key.startsWith('with_watch')),
          isFalse);
    });

    test('South Indian sends the four language codes as OR values', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail('trendingMovies', chipId: 'south-indian');
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['with_original_language'], 'ta|te|ml|kn');
      expect(query['with_origin_country'], 'IN');
    });

    test('All keeps the natural endpoint until a filter is applied', () async {
      final _FakeTransport transport = _FakeTransport();
      final TmdbProvider provider = _provider(transport);
      await provider.rail('trendingMovies');
      expect(
        transport.calls.where(
          (Uri uri) => uri.path == '/3/trending/movie/day',
        ),
        hasLength(1),
      );

      transport.calls.clear();
      await provider.rail(
        'trendingMovies',
        filters: const ContentFilters(
          originalLanguages: <String>{'Hindi'},
        ),
      );
      expect(transport.calls.any((Uri uri) => uri.path.contains('/trending/')),
          isFalse);
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['with_original_language'], 'hi');
    });

    test('See All filters override a conflicting chip constraint', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail(
        'trendingMovies',
        chipId: 'bollywood',
        filters: const ContentFilters(
          originalLanguages: <String>{'English'},
          origins: <String>{'Japan'},
        ),
      );
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['with_original_language'], 'en');
      expect(query['with_origin_country'], 'JP');
    });

    test('Cinemas + filters becomes a real in-cinema discover query', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail(
        'trendingMovies',
        chipId: 'cinemas',
        filters: const ContentFilters(
          originalLanguages: <String>{'Hindi'},
        ),
      );
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['with_release_type'], '2|3');
      expect(query['release_date.gte'], isNotNull);
      expect(query['release_date.lte'], isNotNull);
      expect(query['with_original_language'], 'hi');
    });

    test('Kids Mode keeps adult off and preserves the Horror exclusion',
        () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail(
        'trendingMovies',
        chipId: 'popular',
        kidsMode: true,
        filters: const ContentFilters(
          excludedGenres: <String>{'Comedy'},
        ),
      );
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['include_adult'], 'false');
      expect(query['certification.gte'], 'G');
      expect(query['certification.lte'], 'PG');
      final Set<String> omitted = query['without_genres']!.split(',').toSet();
      expect(omitted, containsAll(<String>['27', '35']));
    });

    test('Hollywood needs English and Western TV spans FR/DE', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail('trendingMovies', chipId: 'hollywood');
      expect(
        _discoverCalls(transport)
            .single
            .queryParameters['with_original_language'],
        'en',
      );

      transport.calls.clear();
      await _provider(transport).rail('trendingSeries', chipId: 'western');
      final Map<String, String> query =
          _discoverCalls(transport, type: 'tv').single.queryParameters;
      final Set<String> countries =
          query['with_origin_country']!.split('|').toSet();
      expect(
          countries, containsAll(<String>['US', 'GB', 'CA', 'AU', 'FR', 'DE']));
    });

    test('upcoming TV starts tomorrow and keeps the hours out', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).rail('upcoming');
      final DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
      final String expected = '${tomorrow.year.toString().padLeft(4, '0')}-'
          '${tomorrow.month.toString().padLeft(2, '0')}-'
          '${tomorrow.day.toString().padLeft(2, '0')}';
      final Map<String, String> tv =
          _discoverCalls(transport, type: 'tv').single.queryParameters;
      expect(tv['first_air_date.gte'], expected);
    });

    test('recommended reuses ranked library genres as a discover query',
        () async {
      final _FakeTransport transport = _FakeTransport();
      final List<String> genres = rankTmdbLibraryGenres(<List<String>>[
        <String>['Drama', 'Horror', 'Drama'],
        <String>['Drama', 'Comedy'],
        <String>['Unknown', 'Horror'],
      ]);
      expect(genres, <String>['Drama', 'Horror', 'Comedy']);
      expect(
          rankTmdbLibraryGenres(<List<String>>[
            <String>['Unknown'],
          ]),
          isEmpty);

      await _provider(transport).rail(
        'recommended',
        filters: ContentFilters(genres: genres.toSet()),
      );
      expect(
        transport.calls.any((Uri uri) => uri.path.contains('/trending/')),
        isFalse,
      );
      final List<Uri> discover = _discoverCalls(transport).toList();
      expect(discover, isNotEmpty);
      expect(
        discover.every(
          (Uri uri) => uri.queryParameters['with_genres'] == '18|27|35',
        ),
        isTrue,
      );
    });
  });

  group('CR-74 browse filters', () {
    test('every sheet field reaches the discover query', () async {
      final _FakeTransport transport = _FakeTransport();
      await _provider(transport).browse(
        type: ContentType.movieTv,
        genres: const <String>['Drama'],
        formats: const <String>['Movie'],
        countries: const <String>['India'],
        originalLanguages: const <String>['Hindi'],
        statuses: const <String>['Finished'],
        excludedGenres: const <String>['Horror'],
        yearFrom: 2010,
        yearTo: 2019,
        runtimeMin: 90,
        runtimeMax: 150,
        minScore: 7,
        sort: 'RATING',
        page: 2,
      );
      final Map<String, String> query =
          _discoverCalls(transport).single.queryParameters;
      expect(query['with_genres'], '18');
      expect(query['without_genres'], '27');
      expect(query['with_origin_country'], 'IN');
      expect(query['with_original_language'], 'hi');
      expect(query['with_status'], '5');
      expect(query['primary_release_date.gte'], '2010-01-01');
      expect(query['primary_release_date.lte'], '2019-12-31');
      expect(query['with_runtime.gte'], '90');
      expect(query['with_runtime.lte'], '150');
      expect(query['vote_average.gte'], '7');
      expect(query['vote_count.gte'], '50');
      expect(query['sort_by'], 'vote_average.desc');
      expect(query['page'], '2');
      expect(query['include_adult'], 'false');
    });

    test('ContentFilters map to year, length, score and sort', () {
      final TmdbBrowseParams params = TmdbBrowseParams.fromFilters(
        const ContentFilters(
          release: ReleasePreset.lastFive,
          contentLength: ContentLength.short,
          minimumScore: 7.5,
          sort: ContentSort.newest,
        ),
        now: DateTime(2026, 12, 6),
      );
      expect(params.yearFrom, 2022);
      expect(params.yearTo, 2026);
      expect(params.runtimeMax, 60);
      expect(params.minScore, 7.5);
      expect(params.sort, 'newest');
    });

    test('mergeChip lets sheet values win but keeps the rail type', () {
      const TmdbBrowseParams sheet = TmdbBrowseParams(
        genres: <String>['Comedy'],
        countries: <String>['Japan'],
        originalLanguages: <String>['Japanese'],
        statuses: <String>['Finished'],
        formats: <String>['Series'],
      );
      final TmdbBrowseParams merged = sheet.mergeChip(
        const TmdbChipCriteria(
          movie: true,
          genres: <String>{'Drama'},
          countries: <String>{'India'},
          languages: <String>{'Hindi'},
          status: 'Upcoming',
        ),
      );
      expect(merged.genres, <String>['Comedy']);
      expect(merged.countries, <String>['Japan']);
      expect(merged.originalLanguages, <String>['Japanese']);
      expect(merged.statuses, <String>['Finished']);
      expect(merged.formats, <String>['Movie']);
    });
  });

  group('CR-74 search and genres', () {
    test('search waits for two characters and sends include_adult=false',
        () async {
      final _FakeTransport transport = _FakeTransport();
      final TmdbProvider provider = _provider(transport);
      expect(
        await provider.search('a', type: ContentType.movieTv),
        isEmpty,
      );
      expect(transport.calls, isEmpty);

      final List<MediaTitle> results =
          await provider.search('ab', type: ContentType.movieTv);
      expect(results, hasLength(1));
      final Uri uri = transport.calls.firstWhere(
        (Uri value) => value.path == '/3/search/multi',
      );
      expect(uri.path, '/3/search/multi');
      expect(uri.queryParameters['query'], 'ab');
      expect(uri.queryParameters['include_adult'], 'false');
    });

    test('genre list is the sorted union of movie and TV genres', () async {
      final _FakeTransport transport = _FakeTransport();
      final List<String> genres = await _provider(transport).genres();
      expect(genres, <String>['Comedy', 'Drama', 'Horror']);
      expect(transport.calls.map((Uri uri) => uri.path).toSet(), <String>{
        '/3/genre/movie/list',
        '/3/genre/tv/list',
      });
    });

    test('Movies & Series are online only when the provider supports them', () {
      final MetadataService service = MetadataService.instance;
      final TmdbProvider? previous = service.provider is TmdbProvider
          ? service.provider as TmdbProvider
          : null;
      service.provider = _provider(_FakeTransport());
      expect(service.moviesOnline, isTrue);
      service.provider = null;
      expect(service.moviesOnline, isFalse);
      service.provider = previous;
    });
  });

  group('CR-74 mapping', () {
    test('origin country and original language reach MediaTitle', () {
      final TmdbTitle title = TmdbTitle.fromJson(
        _titleJson(),
        mediaType: 'movie',
      )!;
      final MediaTitle media = mapTmdbTitle(title);
      expect(media.origin, 'United States');
      expect(media.originalLanguage, 'English');
      expect(media.providerAdult, isFalse);
    });
  });

  group('CR-74 remote surfaces', () {
    late MetadataProvider? previous;

    setUp(() {
      previous = MetadataService.instance.provider;
      RailFilterStore.reset();
    });

    tearDown(() {
      MetadataService.instance.provider = previous;
      RailFilterStore.reset();
    });

    testWidgets('remote See All loads live results and switches chip query',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _FakeTransport transport = _FakeTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(
        testApp(
          const SeeAllScreen(
            key: ValueKey<String>('remote-live'),
            title: 'Trending Movies',
            entries: <CatalogueEntry>[],
            type: ContentType.movieTv,
            railId: 'trendingMovies',
            remote: true,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CataloguePoster), findsWidgets);
      expect(
        transport.calls.where(
          (Uri uri) => uri.path == '/3/trending/movie/day',
        ),
        hasLength(1),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('see-all-option-bollywood')),
      );
      await tester.pumpAndSettle();
      final Map<String, String> query =
          _discoverCalls(transport).last.queryParameters;
      expect(query['with_origin_country'], 'IN');
      expect(query['with_original_language'], 'hi');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('remote See All appends the next page near the end',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _PagedTransport transport = _PagedTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(
        testApp(
          const SeeAllScreen(
            key: ValueKey<String>('remote-paged'),
            title: 'Trending Movies',
            entries: <CatalogueEntry>[],
            type: ContentType.movieTv,
            railId: 'trendingMovies',
            remote: true,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
          transport.calls.where(
            (Uri uri) =>
                uri.path == '/3/trending/movie/day' &&
                uri.queryParameters['page'] == '1',
          ),
          hasLength(1),
          reason: 'first page');

      await tester.fling(
        find.byType(GridView),
        const Offset(0, -4000),
        5000,
      );
      await tester.pumpAndSettle();

      expect(
        transport.calls.where(
          (Uri uri) =>
              uri.path == '/3/trending/movie/day' &&
              uri.queryParameters['page'] == '2',
        ),
        hasLength(1),
        reason: 'second page',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('search waits for two characters before asking TMDB',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _FakeTransport transport = _FakeTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(
        testApp(const SearchScreen(initialUniversal: true), settings),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('search-field')),
        'a',
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        transport.calls.where((Uri uri) => uri.path == '/3/search/multi'),
        isEmpty,
      );
      expect(find.text('Keep typing'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('search-field')),
        'ab',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(
        transport.calls.where((Uri uri) => uri.path == '/3/search/multi'),
        hasLength(1),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('genres use the TMDB list and open a remote genre page',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _FakeTransport transport = _FakeTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(testApp(const GenresScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('genre-Drama')), findsOneWidget);
      expect(
          find.byKey(const ValueKey<String>('genre-Adventure')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('genre-Drama')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('see-all-screen')),
        findsOneWidget,
      );
      expect(
        _discoverCalls(transport)
            .where((Uri uri) => uri.queryParameters['with_genres'] == '18'),
        isNotEmpty,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('genres show a loader while the provider list is pending',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _DelayedGenreTransport transport = _DelayedGenreTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(testApp(const GenresScreen(), settings));
      // GenresScreen keeps its 220 ms local skeleton while the live request is
      // pending; advance past it without settling the blocked network call.
      await tester.pump(const Duration(milliseconds: 300));
      // The old screen showed "No genres" from the first frame, which made a
      // slow request look like the section had been removed.
      expect(find.byType(AppLoadingView), findsOneWidget);
      expect(find.text('No genres'), findsNothing);
      expect(find.text('Genres did not load'), findsNothing);

      transport.gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('genre-Drama')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('a failed genre load offers a retry that recovers',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final AppSettingsController settings = await testSettings();
      final _EmptyThenGenresTransport transport = _EmptyThenGenresTransport();
      MetadataService.instance.provider = _provider(transport);

      await tester.pumpWidget(testApp(const GenresScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('Genres did not load'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Genres did not load'), findsNothing);
      expect(find.byKey(const ValueKey<String>('genre-Drama')), findsOneWidget);
      expect(
        transport.calls.where((Uri uri) => uri.path.contains('/genre/')),
        hasLength(4),
        reason: 'movie + TV once per attempt',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  });
}
