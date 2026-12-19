import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_client.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/anilist_provider.dart';
import 'package:movexa/features/metadata/data/anilist_queries.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';
import 'package:movexa/features/notifications/notifications_screen.dart';
import 'package:movexa/features/profiles/edit_profile_screen.dart';
import 'package:movexa/features/profiles/profile_image_service.dart';

import 'test_harness.dart';

const String _token = 'test-read-token-123';

class _Transport implements MetadataTransport {
  _Transport(this.handler);

  final MetadataResponse Function(Uri uri) handler;
  final List<Uri> requests = <Uri>[];

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by TMDB');
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    requests.add(uri);
    return handler(uri);
  }
}

MetadataResponse _page(List<Map<String, dynamic>> results) {
  return MetadataResponse(
    statusCode: 200,
    body: jsonEncode(<String, dynamic>{
      'page': 1,
      'total_pages': 1,
      'total_results': results.length,
      'results': results,
    }),
  );
}

MetadataResponse _genrePage({required bool movie}) {
  return MetadataResponse(
    statusCode: 200,
    body: jsonEncode(<String, dynamic>{
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 28, 'name': 'Action'},
        if (!movie) <String, dynamic>{'id': 10759, 'name': 'Adventure'},
      ],
    }),
  );
}

Map<String, dynamic> _movie(int id, {bool adult = false}) {
  return <String, dynamic>{
    'id': id,
    'media_type': 'movie',
    'title': 'Title $id',
    'original_title': 'Title $id',
    'overview': 'Overview $id',
    'poster_path': '/poster$id.jpg',
    'backdrop_path': '/back$id.jpg',
    'vote_average': 7.5,
    'vote_count': 100,
    'popularity': 100.0,
    'original_language': 'en',
    'adult': adult,
    'genre_ids': <int>[28],
    'release_date': '2025-06-01',
  };
}

MetadataResponse _fixture(Uri uri) {
  final String path = uri.path;
  if (path.contains('genre/movie/list')) return _genrePage(movie: true);
  if (path.contains('genre/tv/list')) return _genrePage(movie: false);
  if (path.contains('search/multi')) {
    return _page(<Map<String, dynamic>>[
      _movie(1),
      _movie(2, adult: true),
    ]);
  }
  if (path.contains('trending/all')) {
    return _page(<Map<String, dynamic>>[
      _movie(1),
      _movie(4, adult: true),
    ]);
  }
  if (path.contains('discover/')) {
    return _page(<Map<String, dynamic>>[
      _movie(1),
      _movie(2, adult: true),
    ]);
  }
  return _page(<Map<String, dynamic>>[_movie(1)]);
}

TmdbClient _client(MetadataTransport transport, MetadataCacheStore cache) {
  return TmdbClient(
    config: const TmdbConfig(readToken: _token),
    transport: transport,
    cache: cache,
    sleep: (Duration _) async {},
    random: Random(1),
  );
}

class _AniListTransport implements MetadataTransport {
  _AniListTransport(this.data);

  final Map<String, dynamic> data;
  final List<String> bodies = <String>[];

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    bodies.add(body);
    return MetadataResponse(
      statusCode: 200,
      body: jsonEncode(<String, dynamic>{'data': data}),
    );
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) {
    throw UnsupportedError('GET is not used by AniList');
  }
}

Map<String, dynamic> _animeJson(int id, {bool adult = false}) {
  return <String, dynamic>{
    'id': id,
    'title': <String, dynamic>{
      'romaji': 'Anime $id',
      'english': 'Anime $id',
      'native': null,
    },
    'description': 'Synopsis $id',
    'coverImage': <String, dynamic>{
      'extraLarge': 'https://s4.anilist.co/file/anilistcdn/$id.jpg',
    },
    'bannerImage': null,
    'type': 'ANIME',
    'format': 'TV',
    'status': 'RELEASING',
    'season': 'WINTER',
    'seasonYear': 2026,
    'startDate': <String, dynamic>{'year': 2026, 'month': 1, 'day': 1},
    'episodes': 12,
    'chapters': null,
    'volumes': null,
    'duration': 24,
    'countryOfOrigin': 'JP',
    'source': 'ORIGINAL',
    'averageScore': 80,
    'popularity': 100,
    'favourites': 10,
    'rankings': <Map<String, dynamic>>[],
    'genres': <String>['Action'],
    'tags': <Map<String, dynamic>>[],
    'studios': <String, dynamic>{'nodes': <Map<String, dynamic>>[]},
    'trailer': null,
    'externalLinks': <Map<String, dynamic>>[],
    'synonyms': <String>[],
    'nextAiringEpisode': null,
    'streamingEpisodes': <Map<String, dynamic>>[],
    'isAdult': adult,
    'siteUrl': 'https://anilist.co/anime/$id',
  };
}

Future<void> _pumpEditor(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  await tester.pumpWidget(
    testApp(
      Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const ValueKey<String>('open-editor'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditProfileScreen(
                    imagePicker: (ProfileImageKind kind) async => null,
                  ),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
      settings,
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-editor')));
  await tester.pumpAndSettle();
}

void main() {
  group('Adult Mode setting', () {
    test('defaults off, notifies once and persists across launch', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.profileAdultMode, isFalse);
      expect(settings.showsAdultContent, isFalse);

      int notifications = 0;
      settings.addListener(() => notifications += 1);

      expect(settings.setProfileAdultMode(false), isFalse);
      expect(notifications, 0);

      expect(settings.setProfileAdultMode(true), isTrue);
      expect(settings.profileAdultMode, isTrue);
      expect(settings.showsAdultContent, isTrue);
      expect(notifications, 1);
      expect(settings.setProfileAdultMode(true), isFalse);
      expect(notifications, 1);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController restored = AppSettingsController(prefs);
      expect(restored.profileAdultMode, isTrue);
      expect(restored.showsAdultContent, isTrue);
    });

    test('Kids Mode always hides adult content even when Adult Mode is on',
        () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.setProfileAdultMode(true), isTrue);
      expect(settings.showsAdultContent, isTrue);

      expect(settings.setProfileKidsMode(true), isTrue);
      expect(settings.profileAdultMode, isTrue);
      expect(settings.showsAdultContent, isFalse);

      expect(settings.setProfileKidsMode(false), isTrue);
      expect(settings.showsAdultContent, isTrue);
    });

    testWidgets('Edit profile defaults off, warns with Kids Mode and saves',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await _pumpEditor(tester, settings);

      final Finder adult =
          find.byKey(const ValueKey<String>('edit-profile-adult'));
      await tester.scrollUntilVisible(
        adult,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(adult, findsOneWidget);
      expect(tester.widget<SwitchListTile>(adult).value, isFalse);
      expect(
        find.text('Show adult rated catalogue titles'),
        findsOneWidget,
      );
      expect(
        find.text('Kids Mode hides adult titles even when this is on'),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('edit-profile-kids')));
      await tester.pumpAndSettle();
      expect(
        find.text('Kids Mode hides adult titles even when this is on'),
        findsOneWidget,
      );

      await tester.ensureVisible(adult);
      await tester.pumpAndSettle();
      await tester.tap(adult);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(adult).value, isTrue);

      await tester.tap(find.byKey(const ValueKey<String>('edit-profile-save')));
      await tester.pumpAndSettle();
      expect(settings.profileAdultMode, isTrue);
      expect(settings.profileKidsMode, isTrue);
      expect(settings.showsAdultContent, isFalse);
    });
  });

  group('TMDB adult gating', () {
    test('client sends include_adult only as allowed and splits cache keys',
        () async {
      final _Transport transport = _Transport(_fixture);
      final TmdbClient client = _client(transport, MemoryMetadataCache());

      await client.search('hero');
      expect(transport.requests.last.queryParameters['include_adult'], 'false');

      await client.search('hero', includeAdult: true);
      expect(transport.requests.last.queryParameters['include_adult'], 'true');
      expect(
        transport.requests
            .where((Uri uri) => uri.path.contains('search/multi'))
            .length,
        2,
      );

      // Repeated calls hit their own cache entries: adult and default never
      // share a cached response.
      await client.search('hero');
      await client.search('hero', includeAdult: true);
      expect(
        transport.requests
            .where((Uri uri) => uri.path.contains('search/multi'))
            .length,
        2,
      );

      await client.discover('movie');
      expect(transport.requests.last.queryParameters['include_adult'], 'false');
      await client.discover('movie', includeAdult: true);
      expect(transport.requests.last.queryParameters['include_adult'], 'true');

      await client.trending('all');
      expect(transport.requests.last.queryParameters.containsKey('include_adult'),
          isFalse);
      await client.trending('all', includeAdult: true);
      expect(transport.requests.last.queryParameters['include_adult'], 'true');

      await client.movieList('popular');
      expect(transport.requests.last.queryParameters.containsKey('include_adult'),
          isFalse);
      await client.movieList('popular', includeAdult: true);
      expect(transport.requests.last.queryParameters['include_adult'], 'true');
    });

    test('provider search and rail hide adult titles unless Adult Mode is on',
        () async {
      final _Transport transport = _Transport(_fixture);
      final TmdbClient client = _client(transport, MemoryMetadataCache());
      final TmdbProvider provider = TmdbProvider(client);

      Future<List<String>> search({
        bool kidsMode = false,
        bool adultMode = false,
        String query = 'hero',
      }) async {
        final List<MediaTitle> results = await provider.search(
          query,
          type: ContentType.movieTv,
          kidsMode: kidsMode,
          adultMode: adultMode,
        );
        return results
            .map((MediaTitle title) => title.id)
            .toList(growable: false);
      }

      Uri lastSearch() => transport.requests.lastWhere(
            (Uri uri) => uri.path.contains('search/multi'),
          );

      final List<String> safe = await search();
      expect(safe, <String>['tmdb-movie-1']);
      expect(lastSearch().queryParameters['include_adult'], 'false');

      final List<String> adult = await search(adultMode: true);
      expect(adult, containsAll(<String>['tmdb-movie-1', 'tmdb-movie-2']));
      expect(lastSearch().queryParameters['include_adult'], 'true');

      final List<String> kids = await search(
        kidsMode: true,
        adultMode: true,
        query: 'hero kids',
      );
      expect(kids, isNot(contains('tmdb-movie-2')));
      expect(lastSearch().queryParameters['include_adult'], 'false');

      // Rail endpoints apply the same gate.
      final List<MediaTitle> railDefault = await provider.rail(
        'trendingNow',
        type: ContentType.movieTv,
      );
      expect(
        railDefault.map((MediaTitle title) => title.id),
        <String>['tmdb-movie-1'],
      );
      final Uri trendingDefault = transport.requests.lastWhere(
        (Uri uri) => uri.path.contains('trending/all'),
      );
      expect(
        trendingDefault.queryParameters.containsKey('include_adult'),
        isFalse,
      );

      final List<MediaTitle> railAdult = await provider.rail(
        'trendingNow',
        type: ContentType.movieTv,
        adultMode: true,
      );
      expect(
        railAdult.map((MediaTitle title) => title.id),
        containsAll(<String>['tmdb-movie-1', 'tmdb-movie-4']),
      );
      final Uri trendingAdult = transport.requests.lastWhere(
        (Uri uri) => uri.path.contains('trending/all'),
      );
      expect(trendingAdult.queryParameters['include_adult'], 'true');
    });
  });

  group('AniList adult gating', () {
    test('documents drop isAdult: false only for adult-enabled queries', () {
      for (final ContentType type in ContentType.values) {
        expect(
          AniListQueries.home(type),
          contains('isAdult: false'),
          reason: 'home ${type.name}',
        );
        expect(
          AniListQueries.home(type, includeAdult: true),
          isNot(contains('isAdult: false')),
          reason: 'adult home ${type.name}',
        );
      }
      for (final String document in <String>[
        AniListQueries.search(),
        AniListQueries.browse(),
        AniListQueries.rail(),
        AniListQueries.detailsFor(),
      ]) {
        expect(document, contains('isAdult: false'));
      }
      for (final String document in <String>[
        AniListQueries.search(includeAdult: true),
        AniListQueries.browse(includeAdult: true),
        AniListQueries.rail(includeAdult: true),
        AniListQueries.detailsFor(includeAdult: true),
      ]) {
        expect(document, isNot(contains('isAdult: false')));
      }
      expect(AniListQueries.detailsFor(), AniListQueries.details);
    });

    test('provider search filters adult media and varies query/cache by mode',
        () async {
      final _AniListTransport transport = _AniListTransport(<String, dynamic>{
        'Page': <String, dynamic>{
          'media': <Map<String, dynamic>>[
            _animeJson(1),
            _animeJson(2, adult: true),
          ],
        },
      });
      final AniListProvider provider = AniListProvider(
        AniListClient(
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );

      final List<MediaTitle> safe = await provider.search(
        'hero',
        type: ContentType.anime,
      );
      expect(
        safe.map((MediaTitle title) => title.id),
        <String>['anilist-1'],
      );
      final Map<String, dynamic> safeBody =
          jsonDecode(transport.bodies.single) as Map<String, dynamic>;
      expect(safeBody['query'], contains('isAdult: false'));

      final List<MediaTitle> adult = await provider.search(
        'hero',
        type: ContentType.anime,
        adultMode: true,
      );
      expect(
        adult.map((MediaTitle title) => title.id).toSet(),
        <String>{'anilist-1', 'anilist-2'},
      );
      final Map<String, dynamic> adultBody =
          jsonDecode(transport.bodies.last) as Map<String, dynamic>;
      expect(adultBody['query'], isNot(contains('isAdult: false')));

      final List<MediaTitle> kids = await provider.search(
        'hero',
        type: ContentType.anime,
        kidsMode: true,
        adultMode: true,
      );
      expect(
        kids.map((MediaTitle title) => title.id),
        <String>['anilist-1'],
      );
      final Map<String, dynamic> kidsBody =
          jsonDecode(transport.bodies.last) as Map<String, dynamic>;
      expect(kidsBody['query'], contains('isAdult: false'));
    });

    test('provider details rejects mature media unless Adult Mode is on',
        () async {
      final _AniListTransport transport = _AniListTransport(<String, dynamic>{
        'Media': _animeJson(2, adult: true),
      });
      final AniListProvider provider = AniListProvider(
        AniListClient(
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );

      expect(await provider.details('anilist-2'), isNull);
      final Map<String, dynamic> safeBody =
          jsonDecode(transport.bodies.single) as Map<String, dynamic>;
      expect(safeBody['query'], contains('isAdult: false'));

      final TitleMetadataBundle? adult = await provider.details(
        'anilist-2',
        adultMode: true,
      );
      expect(adult, isNotNull);
      expect(adult!.media.id, 2);
      final Map<String, dynamic> adultBody =
          jsonDecode(transport.bodies.last) as Map<String, dynamic>;
      expect(adultBody['query'], isNot(contains('isAdult: false')));

      expect(
        await provider.details(
          'anilist-2',
          kidsMode: true,
          adultMode: true,
        ),
        isNull,
      );
    });
  });

  group('Local catalogue visibility', () {
    test('adult-flagged fixtures stay hidden until Adult Mode is on', () {
      final Set<String> adultIds = MockCatalogue.all
          .where((CatalogueEntry entry) => entry.title.adultRated)
          .map((CatalogueEntry entry) => entry.id)
          .toSet();
      expect(
        adultIds,
        containsAll(<String>[
          'static-bloom',
          'midnight-transit',
          'thornfield',
          'ninth-door',
        ]),
      );

      expect(
        MockCatalogue.visibleAll().any(
          (CatalogueEntry entry) => entry.title.adultRated,
        ),
        isFalse,
      );
      expect(MockCatalogue.visibleAll(adultMode: true).length,
          MockCatalogue.all.length);
      expect(
        MockCatalogue.visibleAll(kidsMode: true, adultMode: true)
            .any((CatalogueEntry entry) => entry.title.adultRated),
        isFalse,
      );

      for (final ContentType type in ContentType.values) {
        final int rawCount = MockCatalogue.byType[type]!.length;
        expect(
          MockCatalogue.forType(type)
              .any((MediaTitle title) => title.adultRated),
          isFalse,
          reason: type.name,
        );
        expect(
          MockCatalogue.forType(type, adultMode: true).length,
          rawCount,
          reason: type.name,
        );
        expect(
          MockCatalogue.forType(type, kidsMode: true, adultMode: true)
              .any((MediaTitle title) => title.adultRated),
          isFalse,
          reason: type.name,
        );
      }

      expect(
        MockCatalogue.search('Static Bloom')
            .any((CatalogueEntry entry) => adultIds.contains(entry.id)),
        isFalse,
      );
      expect(
        MockCatalogue.search('Static Bloom', adultMode: true)
            .map((CatalogueEntry entry) => entry.id),
        contains('static-bloom'),
      );
      expect(
        MockCatalogue.search(
          'Static Bloom',
          kidsMode: true,
          adultMode: true,
        ).any((CatalogueEntry entry) => adultIds.contains(entry.id)),
        isFalse,
      );

      final List<String> defaultGenres = MockCatalogue.genresFor();
      final List<String> expectedDefaultGenres = <String>{
        for (final CatalogueEntry entry in MockCatalogue.all)
          if (!entry.title.adultRated) ...entry.title.genres,
      }.toList()
        ..sort();
      expect(defaultGenres, expectedDefaultGenres);
      expect(
        MockCatalogue.genresFor(kidsMode: true, adultMode: true),
        expectedDefaultGenres,
      );
      final List<String> adultGenres = MockCatalogue.genresFor(adultMode: true);
      expect(
        adultGenres,
        <String>{for (final CatalogueEntry entry in MockCatalogue.all)
          ...entry.title.genres}.toList()
          ..sort(),
      );

      expect(
        MockCatalogue.forGenre('Horror', adultMode: true)
            .any((CatalogueEntry entry) => adultIds.contains(entry.id)),
        isTrue,
      );
      expect(
        MockCatalogue.forGenre('Horror')
            .any((CatalogueEntry entry) => adultIds.contains(entry.id)),
        isFalse,
      );
      for (final String genre in defaultGenres) {
        expect(
          MockCatalogue.forGenre(genre)
              .any((CatalogueEntry entry) => adultIds.contains(entry.id)),
          isFalse,
          reason: genre,
        );
      }

      // Direct lookup still resolves an adult title for saved/deep links; the
      // visibility helpers above are what gate rendering.
      expect(
        MockCatalogue.entryFor('midnight-transit')?.title.adultRated,
        isTrue,
      );
    });
  });

  group('Adult Mode UI gates', () {
    testWidgets('Title detail blocks adult titles by mode with Kids Mode priority',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final CatalogueEntry entry = MockCatalogue.entryFor('static-bloom')!;
      expect(entry.title.adultRated, isTrue);

      await tester.pumpWidget(
        testApp(TitleDetailScreen(entry: entry), settings),
      );
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('detail-adult-blocked')),
        findsOneWidget,
      );
      expect(
        find.text('Not available with Adult Mode off'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('detail-kids-blocked')),
        findsNothing,
      );

      settings.setProfileAdultMode(true);
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('detail-adult-blocked')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('detail-kids-blocked')),
        findsNothing,
      );

      settings.setProfileKidsMode(true);
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('detail-kids-blocked')),
        findsOneWidget,
      );
      expect(find.text('Not available in Kids Mode'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('detail-adult-blocked')),
        findsNothing,
      );

      settings.setProfileKidsMode(false);
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('detail-kids-blocked')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Notifications hides the adult fixture until Adult Mode is on',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const NotificationsScreen(), settings));
      await tester.pumpAndSettle();

      const Key adultNotification =
          ValueKey<String>('notification-notif-static-finale');
      expect(find.byKey(adultNotification), findsNothing);

      settings.setProfileAdultMode(true);
      await tester.pumpAndSettle();
      await scrollUntilFound(
        tester,
        find.byKey(adultNotification),
        const ValueKey<String>('notifications-list'),
        maxSteps: 20,
      );
      expect(find.byKey(adultNotification), findsOneWidget);

      settings.setProfileKidsMode(true);
      await tester.pumpAndSettle();
      expect(find.byKey(adultNotification), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
