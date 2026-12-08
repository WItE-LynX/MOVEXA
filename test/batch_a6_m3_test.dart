import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_mapping.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';

import 'test_harness.dart';

const String token = 'test-read-token-123';

Map<String, dynamic> movieDetailsJson({
  bool adult = false,
  int votes = 24000,
  double vote = 8.2,
  String certification = 'PG',
}) =>
    <String, dynamic>{
      'id': 603,
      'title': 'The Matrix',
      'original_title': 'The Matrix',
      'overview': 'A hacker learns the truth.',
      'tagline': 'Welcome to the real world.',
      'poster_path': '/matrix.jpg',
      'backdrop_path': '/matrix-back.jpg',
      'release_date': '1999-03-31',
      'runtime': 136,
      'status': 'Released',
      'vote_average': vote,
      'vote_count': votes,
      'popularity': 99.0,
      'adult': adult,
      'original_language': 'en',
      'origin_country': <String>['US'],
      'homepage': 'https://example.invalid/matrix',
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 28, 'name': 'Action'},
        <String, dynamic>{'id': 878, 'name': 'Science Fiction'},
      ],
      'spoken_languages': <Map<String, dynamic>>[
        <String, dynamic>{
          'iso_639_1': 'en',
          'name': 'English',
          'english_name': 'English',
        },
      ],
      'production_companies': <Map<String, dynamic>>[
        <String, dynamic>{'id': 79, 'name': 'Village Roadshow'},
      ],
      'belongs_to_collection': <String, dynamic>{
        'id': 2344,
        'name': 'The Matrix Collection',
        'poster_path': '/collection.jpg',
        'parts': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 603,
            'media_type': 'movie',
            'title': 'The Matrix',
            'poster_path': '/matrix.jpg',
            'release_date': '1999-03-31',
            'vote_average': 8.2,
          },
          <String, dynamic>{
            'id': 604,
            'media_type': 'movie',
            'title': 'The Matrix Reloaded',
            'poster_path': '/reloaded.jpg',
            'release_date': '2003-05-15',
            'vote_average': 7.0,
          },
        ],
      },
      'credits': <String, dynamic>{
        'cast': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 6384,
            'name': 'Keanu Reeves',
            'character': 'Neo',
            'order': 0,
            'profile_path': '/keanu.jpg',
          },
          <String, dynamic>{
            'id': 2975,
            'name': 'Laurence Fishburne',
            'character': 'Morpheus',
            'order': 1,
          },
        ],
      },
      'videos': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'v1',
            'key': 'vKQi3bBA1y8',
            'site': 'YouTube',
            'type': 'Teaser',
            'name': 'Teaser',
            'official': false,
          },
          <String, dynamic>{
            'id': 'v2',
            'key': 'm8e-FF8MsqU',
            'site': 'YouTube',
            'type': 'Trailer',
            'name': 'Official Trailer',
            'official': true,
          },
        ],
      },
      'recommendations': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 605,
            'title': 'Recommended Fixture',
            'release_date': '2021-01-01',
            'vote_average': 7.0,
            'vote_count': 20,
            'genre_ids': <int>[28],
          },
        ],
      },
      'similar': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 606,
            'title': 'Similar Fixture',
            'release_date': '2022-01-01',
            'vote_average': 6.5,
            'vote_count': 10,
            'genre_ids': <int>[28],
          },
        ],
      },
      'external_ids': <String, dynamic>{'imdb_id': 'tt0133093'},
      'release_dates': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{
            'iso_3166_1': 'US',
            'release_dates': <Map<String, dynamic>>[
              <String, dynamic>{'certification': 'R', 'type': 3},
            ],
          },
          <String, dynamic>{
            'iso_3166_1': 'IN',
            'release_dates': <Map<String, dynamic>>[
              <String, dynamic>{'certification': certification, 'type': 3},
            ],
          },
        ],
      },
    };

Map<String, dynamic> tvDetailsJson() => <String, dynamic>{
      ...movieDetailsJson(),
      'id': 1399,
      'title': null,
      'original_title': null,
      'name': 'Game of Thrones',
      'original_name': 'Game of Thrones',
      'first_air_date': '2011-04-17',
      'release_date': null,
      'number_of_seasons': 2,
      'number_of_episodes': 3,
      'episode_run_time': <int>[57],
      'runtime': null,
      'status': 'Ended',
      'networks': <Map<String, dynamic>>[
        <String, dynamic>{'id': 49, 'name': 'HBO'},
      ],
      'seasons': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 3624,
          'season_number': 1,
          'name': 'Season 1',
          'overview': 'First season',
          'poster_path': '/season1.jpg',
          'air_date': '2011-04-17',
          'episode_count': 2,
        },
        <String, dynamic>{
          'id': 3625,
          'season_number': 2,
          'name': 'Season 2',
          'overview': 'Second season',
          'poster_path': '/season2.jpg',
          'air_date': '2012-04-01',
          'episode_count': 1,
        },
      ],
      'content_ratings': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{'iso_3166_1': 'IN', 'rating': 'TV-PG'},
        ],
      },
      'release_dates': null,
      'recommendations': <String, dynamic>{
        'results': <Map<String, dynamic>>[],
      },
      'similar': <String, dynamic>{
        'results': <Map<String, dynamic>>[],
      },
    };

Map<String, dynamic> seasonJson(int number) => <String, dynamic>{
      'id': 3623 + number,
      'season_number': number,
      'name': 'Season $number',
      'overview': 'Season $number overview',
      'poster_path': '/season$number.jpg',
      'air_date': number == 1 ? '2011-04-17' : '2012-04-01',
      'episodes': number == 1
          ? <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'episode_number': 1,
                'season_number': 1,
                'name': 'Winter Is Coming',
                'overview': 'North of the Wall.',
                'still_path': '/still1.jpg',
                'air_date': '2011-04-17',
                'runtime': 62,
                'vote_average': 8.0,
                'vote_count': 100,
              },
              <String, dynamic>{
                'id': 2,
                'episode_number': 2,
                'season_number': 1,
                'name': 'The Kingsroad',
                'overview': 'The journey south begins.',
                'still_path': '/still2.jpg',
                'air_date': '2011-04-24',
                'runtime': 56,
                'vote_average': 7.8,
                'vote_count': 90,
              },
            ]
          : <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 3,
                'episode_number': 1,
                'season_number': 2,
                'name': 'The North Remembers',
                'overview': 'A new season begins.',
                'still_path': '/still3.jpg',
                'air_date': '2012-04-01',
                'runtime': 53,
                'vote_average': 8.1,
                'vote_count': 80,
              },
            ],
    };

class _FakeTransport implements MetadataTransport {
  _FakeTransport({this.certification = 'PG'});

  final String certification;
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
    final String path = uri.path;
    if (path == '/3/movie/603') {
      return MetadataResponse(
        statusCode: 200,
        body: jsonEncode(movieDetailsJson(certification: certification)),
      );
    }
    if (path == '/3/tv/1399') {
      return MetadataResponse(
        statusCode: 200,
        body: jsonEncode(tvDetailsJson()),
      );
    }
    final RegExpMatch? season =
        RegExp(r'^/3/tv/1399/season/(\d+)$').firstMatch(path);
    if (season != null) {
      return MetadataResponse(
        statusCode: 200,
        body: jsonEncode(seasonJson(int.parse(season.group(1)!))),
      );
    }
    return const MetadataResponse(statusCode: 404, body: '{}');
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

TmdbTitleDetails _movieDetails() => TmdbTitleDetails.fromJson(
      movieDetailsJson(),
      isMovie: true,
      region: 'IN',
    );

TmdbTitleDetails _tvDetails() => TmdbTitleDetails.fromJson(
      tvDetailsJson(),
      isMovie: false,
      region: 'IN',
    );

CatalogueEntry _entryFromDetails(TmdbTitleDetails details) {
  final MediaTitle base = MediaTitle(
    id: 'tmdb-${details.mediaType}-${details.id}',
    title: details.title,
    tagline: '',
    synopsis: '',
    type: details.isMovie ? 'Movie' : 'Series',
    year: 0,
    rating: 0,
    genres: const <String>[],
    artIndex: details.id.abs() % 12,
  );
  return CatalogueEntry(
    contentType: ContentType.movieTv,
    title: mapTmdbDetailsToMediaTitle(base, details),
  );
}

void main() {
  group('CR-75 TMDB details mapping', () {
    test('details bundle carries cast character names and official trailer',
        () async {
      final _FakeTransport transport = _FakeTransport();
      final TitleMetadataBundle? bundle =
          await _provider(transport).details('tmdb-movie-603');
      expect(bundle, isNotNull);
      final TmdbTitleDetails tmdb = bundle!.tmdb!;
      expect(tmdb.title, 'The Matrix');
      expect(tmdb.certification, 'PG');
      expect(tmdb.officialTrailer!.key, 'm8e-FF8MsqU');
      expect(tmdb.collection!.parts.length, 2);
      expect(tmdb.recommendations.single.title, 'Recommended Fixture');
      expect(tmdb.similar.single.title, 'Similar Fixture');

      expect(bundle.cast.length, 2);
      expect(bundle.cast.first.name, 'Keanu Reeves');
      expect(bundle.cast.first.characterName, 'Neo');
      expect(bundle.cast.first.image, contains('image.tmdb.org/t/p/w185'));
    });

    test('the detail payload enriches the list title without inventing fields',
        () {
      final TmdbTitleDetails details = _movieDetails();
      final MediaTitle base = mapTmdbTitle(
        TmdbTitle.fromJson(<String, dynamic>{
          'id': 603,
          'media_type': 'movie',
          'title': 'The Matrix',
          'release_date': '1999-03-31',
          'vote_average': 8.2,
          'vote_count': 24000,
          'genre_ids': <int>[28],
        })!,
      );
      final MediaTitle mapped = mapTmdbDetailsToMediaTitle(base, details);
      expect(mapped.id, 'tmdb-movie-603');
      expect(mapped.title, 'The Matrix');
      expect(mapped.tagline, 'Welcome to the real world.');
      expect(mapped.rating, 8.2);
      expect(mapped.durationMinutes, 136);
      expect(mapped.status, 'Completed');
      expect(mapped.trailerId, 'm8e-FF8MsqU');
      expect(mapped.originalLanguage, 'English');
      expect(mapped.genres, contains('Science Fiction'));
      expect(mapped.posterUrl, contains('image.tmdb.org/t/p/w500'));
      expect(mapped.bannerUrl, contains('/t/p/original'));
    });

    test('zero votes stay unrated in the enriched entry', () {
      final TmdbTitleDetails details = TmdbTitleDetails.fromJson(
        movieDetailsJson(votes: 0, vote: 0),
        isMovie: true,
        region: 'IN',
      );
      final MediaTitle mapped = mapTmdbDetailsToMediaTitle(
        MediaTitle(
          id: 'tmdb-movie-603',
          title: 'The Matrix',
          tagline: '',
          synopsis: '',
          type: 'Movie',
          year: 1999,
          rating: 0,
          genres: const <String>[],
          artIndex: 3,
        ),
        details,
      );
      expect(mapped.rating, 0);
    });

    test('season endpoint maps real episodes and rejects non-TV ids', () async {
      final _FakeTransport transport = _FakeTransport();
      final TmdbProvider provider = _provider(transport);
      final TmdbSeasonDetails? season =
          await provider.tmdbSeason('tmdb-tv-1399', 1);
      expect(season, isNotNull);
      expect(season!.episodes.length, 2);
      expect(season.episodes.first.name, 'Winter Is Coming');
      expect(season.episodes.first.runtimeMinutes, 62);
      expect(season.episodes.first.stillPath, '/still1.jpg');

      expect(await provider.tmdbSeason('tmdb-movie-603', 1), isNull);
      expect(await provider.tmdbSeason('anilist-21', 1), isNull);
      expect(
        transport.calls.single.path,
        '/3/tv/1399/season/1',
      );
    });

    test('Kids Mode hides a title whose details certification is unsafe',
        () async {
      final _FakeTransport transport = _FakeTransport(certification: 'R');
      final TitleMetadataBundle? bundle = await _provider(transport).details(
        'tmdb-movie-603',
        kidsMode: true,
      );
      expect(bundle, isNull);
    });
  });

  group('CR-75 title page sections', () {
    testWidgets('movie uses installed sources and keeps the TMDB footer',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _movieDetails();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('detail-play-own-file')),
        findsNothing,
      );
      expect(find.text('Play your own file'), findsNothing);
      expect(
        find.textContaining('Play asks your installed sources'),
        findsOneWidget,
      );
      expect(find.text('Official trailer available'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('hero-trailer-play')),
        findsOneWidget,
      );
    });

    testWidgets('details list every real TMDB field and the exact footer',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _movieDetails();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
            initialTab: 3,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Runtime'), findsOneWidget);
      expect(find.text('136 min'), findsOneWidget);
      expect(find.text('Village Roadshow'), findsOneWidget);
      expect(find.text('PG'), findsOneWidget);
      expect(find.text('8.2 / 10 · 24000 votes'), findsOneWidget);
      expect(find.text('Original language'), findsOneWidget);
      expect(find.text('English'), findsNWidgets(2));
      expect(find.text('Metadata provided by TMDB'), findsWidgets);
    });

    testWidgets('series season selector loads real episodes from TMDB',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _tvDetails();
      final List<int> requested = <int>[];
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
            seasonLoader: (String id, int number) async {
              requested.add(number);
              return TmdbSeasonDetails.fromJson(seasonJson(number));
            },
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seasons · 2'), findsOneWidget);
      expect(find.text('Winter Is Coming'), findsOneWidget);
      expect(find.text('North of the Wall.'), findsOneWidget);
      expect(
        find.text('Episode 1 · 2011-04-17 · 62 min · 8.0 / 10'),
        findsOneWidget,
      );
      expect(requested, <int>[1]);

      await tester.drag(
        find.byType(CustomScrollView),
        const Offset(0, -360),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('detail-tmdb-season-2')),
      );
      await tester.pumpAndSettle();
      expect(requested, <int>[1, 2]);
      expect(find.text('The North Remembers'), findsOneWidget);
      expect(find.text('A new season begins.'), findsOneWidget);
    });

    testWidgets('details that arrive after build still load the first season',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final MetadataService service = MetadataService.instance;
      final previous = service.provider;
      addTearDown(() => service.provider = previous);
      service.provider = _provider(_FakeTransport());

      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: CatalogueEntry(
              contentType: ContentType.movieTv,
              title: MediaTitle(
                id: 'tmdb-tv-1399',
                title: 'Game of Thrones',
                tagline: '',
                synopsis: '',
                type: 'Series',
                year: 2011,
                rating: 0,
                genres: const <String>[],
                artIndex: 3,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seasons · 2'), findsOneWidget);
      expect(find.text('Winter Is Coming'), findsOneWidget);
      expect(find.text('North of the Wall.'), findsOneWidget);
    });

    testWidgets('a failed season load offers Retry and never fakes episodes',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _tvDetails();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
            seasonLoader: (String id, int number) async => null,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('detail-tmdb-season-retry')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Episode listings are unavailable'),
        findsOneWidget,
      );
      expect(find.text('Winter Is Coming'), findsNothing);
    });

    testWidgets('cast shows actors and the characters they play',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _movieDetails();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
            initialTab: 1,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cast · 2'), findsOneWidget);
      expect(find.text('Keanu Reeves'), findsOneWidget);
      expect(find.text('as Neo'), findsOneWidget);
      expect(find.text('Laurence Fishburne'), findsOneWidget);
      expect(find.text('as Morpheus'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('detail-cast-language')),
        findsNothing,
      );
    });

    testWidgets('relations keep collection, recommendations and similar apart',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _movieDetails();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
            initialTab: 2,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Collection · The Matrix Collection'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('detail-collection-604')),
        findsOneWidget,
      );
      expect(find.text('Recommendations · 1'), findsOneWidget);
      expect(find.text('Recommended Fixture'), findsOneWidget);
      expect(find.text('Similar · 1'), findsOneWidget);
      expect(find.text('Similar Fixture'), findsOneWidget);
      expect(find.text('Relations · local sample'), findsNothing);
    });
  });
}
