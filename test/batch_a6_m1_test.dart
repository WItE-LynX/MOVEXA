import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/title_artwork.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_mapping.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';

const String token = 'test-read-token-123';

Map<String, dynamic> titleJson(
  int id, {
  String type = 'movie',
  String? name,
  String? poster,
  String? backdrop,
  double vote = 7.5,
  int votes = 100,
  bool adult = false,
  List<int> genres = const <int>[28],
  String date = '2025-06-01',
}) {
  final String resolvedName = name ?? 'Title $id';
  final String resolvedPoster = poster ?? '/poster$id.jpg';
  final String resolvedBackdrop = backdrop ?? '/back$id.jpg';
  return <String, dynamic>{
    'id': id,
    'media_type': type,
    'title': type == 'movie' ? resolvedName : null,
    'name': type == 'tv' ? resolvedName : null,
    'original_title': type == 'movie' ? resolvedName : null,
    'original_name': type == 'tv' ? resolvedName : null,
    'overview': 'Overview $id',
    'poster_path': resolvedPoster,
    'backdrop_path': resolvedBackdrop,
    'vote_average': vote,
    'vote_count': votes,
    'popularity': 100.0 + id,
    'original_language': 'en',
    'adult': adult,
    'genre_ids': genres,
    'release_date': type == 'movie' ? date : null,
    'first_air_date': type == 'tv' ? date : null,
  };
}

String pageJson(List<Map<String, dynamic>> results) => jsonEncode(
      <String, dynamic>{
        'page': 1,
        'total_pages': 1,
        'total_results': results.length,
        'results': results,
      },
    );

Map<String, dynamic> genreListJson({required bool movie}) => <String, dynamic>{
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 28, 'name': 'Action'},
        <String, dynamic>{'id': 35, 'name': 'Comedy'},
        if (!movie)
          <String, dynamic>{'id': 10759, 'name': 'Action & Adventure'},
      ],
    };

Map<String, dynamic> movieDetailsJson({
  int id = 603,
  bool adult = false,
  String certification = 'PG',
}) =>
    <String, dynamic>{
      'id': id,
      'title': 'The Matrix',
      'original_title': 'The Matrix',
      'overview': 'A hacker learns the truth.',
      'tagline': 'Welcome to the real world.',
      'poster_path': '/matrix.jpg',
      'backdrop_path': '/matrix-back.jpg',
      'release_date': '1999-03-31',
      'runtime': 136,
      'status': 'Released',
      'vote_average': 8.2,
      'vote_count': 24000,
      'popularity': 99.0,
      'adult': adult,
      'original_language': 'en',
      'origin_country': <String>['US'],
      'homepage': 'https://example.invalid/matrix',
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 28, 'name': 'Action'},
        <String, dynamic>{'id': 878, 'name': 'Science Fiction'},
        if (adult) <String, dynamic>{'id': 27, 'name': 'Horror'},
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
      'images': <String, dynamic>{
        'posters': <Map<String, dynamic>>[
          <String, dynamic>{
            'file_path': '/poster-en.jpg',
            'width': 1000,
            'height': 1500,
            'iso_639_1': 'en',
          },
        ],
        'backdrops': <Map<String, dynamic>>[
          <String, dynamic>{
            'file_path': '/backdrop-en.jpg',
            'width': 1920,
            'height': 1080,
          },
        ],
      },
      'recommendations': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          titleJson(605, name: 'Recommended'),
        ],
      },
      'similar': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          titleJson(606, name: 'Similar'),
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
          if (certification.isNotEmpty)
            <String, dynamic>{
              'iso_3166_1': 'IN',
              'release_dates': <Map<String, dynamic>>[
                <String, dynamic>{'certification': certification, 'type': 3},
              ],
            },
        ],
      },
      'content_ratings': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{'iso_3166_1': 'US', 'rating': 'TV-MA'},
          if (certification.isNotEmpty)
            <String, dynamic>{'iso_3166_1': 'IN', 'rating': certification},
        ],
      },
    };

Map<String, dynamic> tvDetailsJson({
  int id = 1399,
  String certification = 'TV-PG',
  List<Map<String, dynamic>>? seasons,
}) =>
    <String, dynamic>{
      ...movieDetailsJson(id: id, certification: certification),
      'title': null,
      'name': 'Game of Thrones',
      'original_name': 'Game of Thrones',
      'first_air_date': '2011-04-17',
      'release_date': null,
      'number_of_seasons': 1,
      'number_of_episodes': 2,
      'episode_run_time': <int>[57],
      'runtime': null,
      'status': 'Ended',
      'seasons': seasons ??
          <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 3624,
              'season_number': 1,
              'name': 'Season 1',
              'overview': 'First season',
              'poster_path': '/season1.jpg',
              'air_date': '2011-04-17',
              'episode_count': 2,
            },
          ],
    };

Map<String, dynamic> seasonJson() => <String, dynamic>{
      'id': 3624,
      'season_number': 1,
      'name': 'Season 1',
      'overview': 'First season',
      'poster_path': '/season1.jpg',
      'air_date': '2011-04-17',
      'episodes': <Map<String, dynamic>>[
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
      ],
    };

class FakeTmdbTransport implements MetadataTransport {
  FakeTmdbTransport(this.handler);

  final MetadataResponse Function(Uri uri, Map<String, String> headers) handler;
  final List<Uri> calls = <Uri>[];
  final List<Map<String, String>> headers = <Map<String, String>>[];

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
    this.headers.add(headers);
    return handler(uri, headers);
  }
}

MetadataResponse jsonResponse(Object value) =>
    MetadataResponse(statusCode: 200, body: jsonEncode(value));

Map<String, dynamic> providerFixture(Uri uri) {
  final String path = uri.path;
  if (path.contains('genre/movie/list')) return genreListJson(movie: true);
  if (path.contains('genre/tv/list')) return genreListJson(movie: false);
  if (path.contains('trending/all')) {
    return jsonDecode(
      pageJson(<Map<String, dynamic>>[
        titleJson(1, type: 'movie', name: 'Trending Movie'),
        titleJson(2, type: 'tv', name: 'Trending Show'),
      ]),
    ) as Map<String, dynamic>;
  }
  if (path.contains('discover/movie') || path.contains('movie/')) {
    return jsonDecode(
      pageJson(<Map<String, dynamic>>[titleJson(10, name: 'Movie 10')]),
    ) as Map<String, dynamic>;
  }
  if (path.contains('discover/tv') || path.contains('tv/')) {
    return jsonDecode(
      pageJson(<Map<String, dynamic>>[
        titleJson(20, type: 'tv', name: 'Show 20'),
      ]),
    ) as Map<String, dynamic>;
  }
  return jsonDecode(pageJson(const <Map<String, dynamic>>[]))
      as Map<String, dynamic>;
}

void main() {
  group('A6 CR-73 allowlist', () {
    test('accepts exactly the TMDB API and image hosts over https', () {
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://api.themoviedb.org/3/trending/all/day'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://api.tmdb.org/3/trending/all/day'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://image.tmdb.org/t/p/w500/a.jpg'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('http://api.tmdb.org/3/trending/all/day'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://api.tmdb.org.evil.test/3/x'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('http://api.themoviedb.org/3/trending/all/day'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://api.themoviedb.org.evil.test/3/x'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://api.themoviedb.org:8443/3/x'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://user:pass@api.themoviedb.org/3/x'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.tmdbApi('trending/all/day').toString(),
        'https://api.themoviedb.org/3/trending/all/day',
      );
      expect(
        NetworkAllowlist.tmdbApi(
          'trending/all/day',
          const <String, String>{},
          NetworkAllowlist.tmdbApiAltHost,
        ).toString(),
        'https://api.tmdb.org/3/trending/all/day',
      );
      expect(
        () => NetworkAllowlist.tmdbApi(
          'trending/all/day',
          const <String, String>{},
          'evil.test',
        ),
        throwsArgumentError,
      );
      expect(
        NetworkAllowlist.tmdbImage('/a.jpg', size: 'w342').toString(),
        'https://image.tmdb.org/t/p/w342/a.jpg',
      );
      expect(NetworkAllowlist.tmdbImage(null), isNull);
      expect(NetworkAllowlist.isTmdbId('tmdb-movie-603'), isTrue);
      expect(NetworkAllowlist.isTmdbId('tmdb-tv-1399'), isTrue);
      expect(NetworkAllowlist.isTmdbId('anilist-1'), isFalse);
    });
  });

  group('A6 CR-73 config', () {
    test('token presence, language mapping and image widths', () {
      expect(const TmdbConfig(readToken: '').isConfigured, isFalse);
      expect(const TmdbConfig(readToken: 'REPLACE_ME').isConfigured, isFalse);
      expect(const TmdbConfig(readToken: token).isConfigured, isTrue);
      expect(TmdbConfig.languageForContentLanguage('English'), 'en-US');
      expect(TmdbConfig.languageForContentLanguage('Hindi'), 'hi-IN');
      expect(TmdbConfig.languageForContentLanguage('Klingon'), 'en-US');
      expect(TmdbConfig.imageSizeForWidth(140), 'w185');
      expect(TmdbConfig.imageSizeForWidth(300), 'w342');
      expect(TmdbConfig.imageSizeForWidth(500), 'w500');
      expect(TmdbConfig.imageSizeForWidth(900), 'w780');
      expect(const TmdbConfig(readToken: token).rateLimitPerSecond, 20);
      expect(const TmdbConfig(readToken: token).redactedToken,
          '<redacted:${token.length}>');
      expect(TmdbConfig.regionFromLocale('en-IN'), 'IN');
      expect(TmdbConfig.regionFromLocale('en_US'), 'US');
      expect(TmdbConfig.regionFromLocale('en'), 'IN');
      expect(TmdbConfig.regionFromLocale('pt-BR'), 'BR');
    });
  });

  group('A6 CR-73 client', () {
    late MemoryMetadataCache cache;

    setUp(() => cache = MemoryMetadataCache());

    test('sends Bearer auth and the configured locale, never the token in URL',
        () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(<Map<String, dynamic>>[titleJson(1)]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      await client.trending('movie');
      final Uri uri = transport.calls.single;
      expect(uri.host, NetworkAllowlist.tmdbApiAltHost);
      expect(uri.path, '/3/trending/movie/day');
      expect(uri.queryParameters['language'], 'en-US');
      expect(uri.queryParameters['region'], 'IN');
      expect(uri.queryParameters.containsKey('Authorization'), isFalse);
      expect(
        transport.headers.single['Authorization'],
        'Bearer $token',
      );
      expect(transport.headers.single['Accept'], 'application/json');
    });

    test('adds include_adult=false to discover and search', () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(const <Map<String, dynamic>>[]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      await client.discover('movie');
      await client.search('matrix');
      expect(transport.calls[0].queryParameters['include_adult'], 'false');
      expect(transport.calls[1].queryParameters['include_adult'], 'false');
    });

    test('fetches configuration and a single episode through typed endpoints',
        () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) {
          if (uri.path == '/3/configuration') {
            return jsonResponse(<String, dynamic>{
              'images': <String, dynamic>{
                'secure_base_url': 'https://image.tmdb.org/t/p/',
                'poster_sizes': <String>['w500', 'original'],
                'backdrop_sizes': <String>['w780'],
                'logo_sizes': <String>['w45'],
                'still_sizes': <String>['w300'],
                'profile_sizes': <String>['w45'],
              },
            });
          }
          return jsonResponse(
            (seasonJson()['episodes'] as List<dynamic>).single,
          );
        },
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      final TmdbConfiguration configuration = await client.configuration();
      expect(configuration.secureImageBaseUrl, 'https://image.tmdb.org/t/p/');
      expect(configuration.posterSizes, contains('w500'));
      expect(configuration.profileSizes, isNotEmpty);
      await client.configuration();
      expect(transport.calls.length, 1);

      final TmdbEpisode? episode = await client.episode(1399, 1, 1);
      expect(episode?.name, 'Winter Is Coming');
      expect(transport.calls.last.path, '/3/tv/1399/season/1/episode/1');
      expect(transport.calls.last.queryParameters['language'], 'en-US');
    });

    test('dedupes identical in-flight calls and caches fresh entries',
        () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(<Map<String, dynamic>>[titleJson(1)]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      final Future<TmdbPage> first = client.trending('movie');
      final Future<TmdbPage> second = client.trending('movie');
      await Future.wait<TmdbPage>(<Future<TmdbPage>>[first, second]);
      expect(transport.calls.length, 1);
      await client.trending('movie');
      expect(transport.calls.length, 1);
    });

    test('429 honours Retry-After and backs off in test time', () async {
      int attempts = 0;
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) {
          attempts += 1;
          if (attempts == 1) {
            return const MetadataResponse(
              statusCode: 429,
              body: '{}',
              headers: <String, String>{'retry-after': '0'},
            );
          }
          return jsonResponse(
            jsonDecode(pageJson(<Map<String, dynamic>>[titleJson(1)]))
                as Map<String, dynamic>,
          );
        },
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
        random: Random(1),
      );
      final TmdbPage page = await client.trending('movie');
      expect(page.results.length, 1);
      expect(attempts, 2);
    });

    test('token bucket waits when calls exceed the configured rate', () async {
      final List<Duration> sleeps = <Duration>[];
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(const <Map<String, dynamic>>[]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token, rateLimitPerSecond: 1),
        transport: transport,
        cache: cache,
        sleep: (Duration duration) async => sleeps.add(duration),
      );
      await client.trending('movie');
      await client.tvList('popular');
      expect(sleeps, isNotEmpty);
      expect(sleeps.first, greaterThan(Duration.zero));
    });

    test('offline serves the fresh cache without calling the network',
        () async {
      await cache.write(
        'trending:movie:day:1|en-US|IN',
        CacheEntry(
          savedAt: DateTime.now(),
          ttl: const Duration(hours: 12),
          payload: jsonDecode(pageJson(<Map<String, dynamic>>[
            titleJson(9, name: 'Offline cached'),
          ])) as Map<String, dynamic>,
        ),
      );
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) =>
            throw const MetadataNetworkException('offline'),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      final TmdbPage page = await client.trending('movie');
      expect(page.results.single.title, 'Offline cached');
      expect(transport.calls, isEmpty);
    });

    test('ignores cache entries older than 30 days', () async {
      await cache.write(
        'trending:movie:day:1|en-US|IN',
        CacheEntry(
          savedAt: DateTime.now().subtract(const Duration(days: 31)),
          ttl: const Duration(days: 60),
          payload: <String, dynamic>{'old': true},
        ),
      );
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(<Map<String, dynamic>>[titleJson(1)]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      final TmdbPage page = await client.trending('movie');
      expect(page.results.length, 1);
      expect(transport.calls.length, 1);
    });

    test('serves stale data immediately and revalidates behind the UI',
        () async {
      final CacheEntry stale = CacheEntry(
        savedAt: DateTime.now().subtract(const Duration(hours: 13)),
        ttl: const Duration(hours: 12),
        payload: jsonDecode(pageJson(<Map<String, dynamic>>[
          titleJson(9, name: 'Cached'),
        ])) as Map<String, dynamic>,
      );
      await cache.write('trending:movie:day:1|en-US|IN', stale);
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(<Map<String, dynamic>>[titleJson(1)]))
              as Map<String, dynamic>,
        ),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: transport,
        cache: cache,
        sleep: (Duration _) async {},
      );
      final TmdbPage page = await client.trending('movie');
      expect(page.results.single.title, 'Cached');
      for (int i = 0; i < 20 && transport.calls.isEmpty; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(transport.calls.length, 1);
    });

    test('malformed payload and failures never leak the token', () async {
      final FakeTmdbTransport malformed = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) =>
            const MetadataResponse(statusCode: 200, body: 'not json'),
      );
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: malformed,
        cache: cache,
        sleep: (Duration _) async {},
      );
      Object? error;
      try {
        await client.trending('movie');
      } on Object catch (caught) {
        error = caught;
      }
      expect(error, isA<MetadataNetworkException>());
      expect(error.toString(), isNot(contains(token)));

      final FakeTmdbTransport denied = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) =>
            throw MetadataNetworkException(
          'Authorization Bearer $token rejected',
          statusCode: 401,
        ),
      );
      final TmdbClient deniedClient = TmdbClient(
        config: const TmdbConfig(readToken: token),
        transport: denied,
        cache: cache,
        sleep: (Duration _) async {},
      );
      Object? deniedError;
      try {
        await deniedClient.trending('movie');
      } on Object catch (caught) {
        deniedError = caught;
      }
      expect(deniedError.toString(), isNot(contains(token)));
      expect(deniedError.toString(), contains('<redacted>'));
    });
  });

  group('A6 CR-73 mapping', () {
    test('maps a summary without inventing dub, sub or language badges', () {
      final MediaTitle media = mapTmdbTitle(
        TmdbTitle.fromJson(titleJson(603))!,
        genreNames: const <int, String>{28: 'Action'},
      );
      expect(media.id, 'tmdb-movie-603');
      expect(media.title, 'Title 603');
      expect(media.type, 'Movie');
      expect(media.year, 2025);
      expect(media.rating, 7.5);
      expect(media.genres, <String>['Action']);
      expect(media.audio, isEmpty);
      expect(media.subtitles, isEmpty);
      expect(media.dubLanguages, isEmpty);
      expect(media.subtitleLanguages, isEmpty);
      expect(media.source, 'Metadata provided by TMDB');
      expect(media.posterUrl, contains('image.tmdb.org/t/p/w500'));
      expect(media.bannerUrl, contains('image.tmdb.org/t/p/w780'));
      expect(parseTmdbId(media.id), (mediaType: 'movie', id: 603));
      expect(tmdbId('tv', 1399), 'tmdb-tv-1399');
      final MediaTitle unrated = mapTmdbTitle(
        TmdbTitle.fromJson(titleJson(7, vote: 0, votes: 0))!,
      );
      expect(unrated.rating, 0);
    });

    test('parses details, regional certification, cast, trailer and seasons',
        () {
      final TmdbTitleDetails details = TmdbTitleDetails.fromJson(
        movieDetailsJson(),
        isMovie: true,
        region: 'IN',
      );
      expect(details.certification, 'PG');
      expect(details.cast.length, 2);
      expect(details.cast.first.name, 'Keanu Reeves');
      expect(details.cast.first.character, 'Neo');
      expect(details.officialTrailer?.key, 'm8e-FF8MsqU');
      expect(details.officialTrailer?.official, isTrue);
      expect(details.collection?.parts.length, 2);
      expect(details.externalIds.imdbId, 'tt0133093');
      expect(details.images.posters.single.path, '/poster-en.jpg');
      expect(details.genres.first.name, 'Action');
      expect(details.runtimeMinutes, 136);

      final TmdbTitleDetails tv = TmdbTitleDetails.fromJson(
        tvDetailsJson(),
        isMovie: false,
        region: 'IN',
      );
      expect(tv.certification, 'TV-PG');
      expect(tv.numberOfSeasons, 1);
      expect(tv.numberOfEpisodes, 2);
      expect(tv.seasons.single.name, 'Season 1');
      expect(tv.episodeRuntimeMinutes, 57);

      final TmdbSeasonDetails season = TmdbSeasonDetails.fromJson(seasonJson());
      expect(season.episodes.single.name, 'Winter Is Coming');
      expect(season.episodes.single.runtimeMinutes, 62);
    });

    test('Kids Mode keeps only known kid certifications and safe genres', () {
      expect(
        isTmdbKidSafe(
          adult: false,
          certification: 'PG',
          genres: const <String>['Animation'],
        ),
        isTrue,
      );
      expect(
        isTmdbKidSafe(adult: false, certification: null),
        isFalse,
      );
      expect(
        isTmdbKidSafe(adult: false, certification: 'R'),
        isFalse,
      );
      expect(
        isTmdbKidSafe(
          adult: false,
          certification: 'PG',
          genres: const <String>['Horror'],
        ),
        isFalse,
      );
      expect(
        isTmdbKidSafe(adult: true, certification: 'G'),
        isFalse,
      );
    });

    test('builds the existing bundle plus the typed TMDB payload', () {
      final TmdbTitleDetails details = TmdbTitleDetails.fromJson(
        movieDetailsJson(),
        isMovie: true,
        region: 'IN',
      );
      final TitleMetadataBundle bundle = tmdbBundle(details);
      expect(bundle.isTmdb, isTrue);
      expect(bundle.tmdb?.id, 603);
      expect(bundle.media.id, 603);
      expect(bundle.media.format, 'Movie');
      expect(bundle.media.genres, contains('Action'));
      expect(bundle.media.trailer?.id, 'm8e-FF8MsqU');
    });
  });

  group('A6 CR-73 provider', () {
    test('home returns the eleven CR-57 rails in order', () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) =>
            jsonResponse(providerFixture(uri)),
      );
      final TmdbProvider provider = TmdbProvider(
        TmdbClient(
          config: const TmdbConfig(readToken: token),
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
        clock: () => DateTime(2026, 12, 6),
      );
      final HomeFeed feed = await provider.home(ContentType.movieTv);
      expect(
        feed.rows.map((HomeRow row) => row.id).toList(),
        <String>[
          'nowPlaying',
          'recentlyReleased',
          'airingNow',
          'trendingNow',
          'trendingMovies',
          'trendingSeries',
          'originalKdrama',
          'originalCdrama',
          'topRated',
          'upcoming',
          'recommended',
        ],
      );
      expect(feed.heroes, isNotEmpty);
      expect(feed.heroes.length, lessThanOrEqualTo(5));
      expect(
        feed.rows.every(
          (HomeRow row) => row.items.every(
            (HomeRowItem item) => item.title.id.startsWith('tmdb-'),
          ),
        ),
        isTrue,
      );
    });

    test('scoped search filters people out and keeps movie/tv only', () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          jsonDecode(pageJson(<Map<String, dynamic>>[
            titleJson(1, name: 'Movie Hit'),
            titleJson(2, type: 'tv', name: 'TV Hit'),
            <String, dynamic>{'id': 9, 'media_type': 'person', 'name': 'Actor'},
          ])) as Map<String, dynamic>,
        ),
      );
      final TmdbProvider provider = TmdbProvider(
        TmdbClient(
          config: const TmdbConfig(readToken: token),
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );
      final List<MediaTitle> results = await provider.search(
        'hit',
        type: ContentType.movieTv,
      );
      expect(results.length, 2);
      expect(results[0].id, 'tmdb-movie-1');
      expect(results[1].id, 'tmdb-tv-2');
      final int calls = transport.calls.length;
      await provider.search('x', type: ContentType.movieTv);
      expect(transport.calls.length, calls);
    });

    test('details loads the typed bundle and hides unsafe kids titles',
        () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) => jsonResponse(
          uri.path.contains('/movie/')
              ? movieDetailsJson(adult: false, certification: 'G')
              : tvDetailsJson(certification: 'TV-PG'),
        ),
      );
      final TmdbProvider provider = TmdbProvider(
        TmdbClient(
          config: const TmdbConfig(readToken: token),
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );
      final TitleMetadataBundle? bundle = await provider.details(
        'tmdb-movie-603',
        kidsMode: true,
      );
      expect(bundle, isNotNull);
      expect(bundle!.tmdb?.cast.first.character, 'Neo');
      expect(bundle.tmdb?.certification, 'G');
      expect(await provider.details('anilist-1'), isNull);
    });

    test('genres merges movie and TV lists without duplicates', () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) =>
            jsonResponse(providerFixture(uri)),
      );
      final TmdbProvider provider = TmdbProvider(
        TmdbClient(
          config: const TmdbConfig(readToken: token),
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );
      final List<String> genres = await provider.genres();
      expect(genres, <String>['Action', 'Action & Adventure', 'Comedy']);
    });

    test('hero title art searches TMDB for an AniList movie', () async {
      final FakeTmdbTransport transport = FakeTmdbTransport(
        (Uri uri, Map<String, String> headers) {
          if (uri.path.contains('search/multi')) {
            return jsonResponse(<String, dynamic>{
              'page': 1,
              'total_pages': 1,
              'total_results': 2,
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'media_type': 'tv',
                  'id': 11,
                  'name': 'Anime Movie',
                },
                <String, dynamic>{
                  'media_type': 'movie',
                  'id': 22,
                  'title': 'Anime Movie',
                },
              ],
            });
          }
          if (uri.path.contains('movie/22/images')) {
            return jsonResponse(<String, dynamic>{
              'logos': <Map<String, dynamic>>[
                <String, dynamic>{
                  'file_path': '/ja.png',
                  'iso_639_1': 'ja',
                },
                <String, dynamic>{
                  'file_path': '/en.png',
                  'iso_639_1': 'en',
                },
              ],
              'backdrops': <Map<String, dynamic>>[
                <String, dynamic>{
                  'file_path': '/printed.jpg',
                  'iso_639_1': 'en',
                },
                <String, dynamic>{
                  'file_path': '/clean.jpg',
                  'iso_639_1': null,
                },
              ],
            });
          }
          return jsonResponse(<String, dynamic>{});
        },
      );
      final TmdbProvider provider = TmdbProvider(
        TmdbClient(
          config: const TmdbConfig(readToken: token),
          transport: transport,
          cache: MemoryMetadataCache(),
          sleep: (Duration _) async {},
        ),
      );
      const MediaTitle source = MediaTitle(
        id: 'anilist-42',
        title: 'Anime Movie',
        tagline: '',
        synopsis: '',
        type: 'MOVIE',
        year: 2026,
        rating: 8,
        genres: <String>['Action'],
        artIndex: 0,
      );

      final TitleArtwork? artwork = await provider.titleArtwork(source);
      expect(artwork, isNotNull);
      expect(artwork!.logoUrl, 'https://image.tmdb.org/t/p/w500/en.png');
      expect(
        artwork.backdropUrl,
        'https://image.tmdb.org/t/p/original/clean.jpg',
      );
      expect(
        transport.calls.any(
          (Uri uri) => uri.path.contains('movie/22/images'),
        ),
        isTrue,
      );
    });
  });

  group('A6 CR-73 metadata service', () {
    test('allows movieTv only when the provider supports it', () async {
      MetadataService.instance.provider = _FakeProvider(false);
      MetadataService.instance.settings = null;
      expect(
        await MetadataService.instance.home(ContentType.movieTv),
        isNull,
      );
      MetadataService.instance.provider = _FakeProvider(true);
      expect(
        await MetadataService.instance.search(
          'matrix',
          type: ContentType.movieTv,
        ),
        isNotEmpty,
      );
      MetadataService.instance.provider = null;
    });
  });
}

class _FakeProvider implements MetadataProvider {
  _FakeProvider(this.supported);

  final bool supported;

  @override
  bool get supportsMoviesAndSeries => supported;

  @override
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async =>
      const <MediaTitle>[];

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async =>
      const HomeFeed(
        mode: ContentType.movieTv,
        heroes: <MediaTitle>[],
        rows: <HomeRow>[],
      );

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
  }) async =>
      <MediaTitle>[
        mapTmdbTitle(TmdbTitle.fromJson(titleJson(1))!),
      ];

  @override
  Future<List<MediaTitle>> browse({
    required ContentType type,
    List<String> genres = const <String>[],
    List<String> tags = const <String>[],
    String? format,
    String? status,
    String? season,
    int? seasonYear,
    int? minScore,
    String? country,
    String sort = 'POPULARITY_DESC',
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
    List<String> formats = const <String>[],
    List<String> countries = const <String>[],
    List<String> originalLanguages = const <String>[],
    List<String> statuses = const <String>[],
    List<String> excludedGenres = const <String>[],
    int? yearFrom,
    int? yearTo,
    int? runtimeMin,
    int? runtimeMax,
  }) async =>
      const <MediaTitle>[];

  @override
  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false, bool adultMode = false,
  }) async =>
      null;

  @override
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async =>
      null;

  @override
  void updateLocale({required String language, required String region}) {}

  @override
  Future<List<String>> genres() async => const <String>[];
}
