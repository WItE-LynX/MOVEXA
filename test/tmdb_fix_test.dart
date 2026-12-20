import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/core/ui/state_views.dart';
import 'package:movexa/features/catalogue/data/mock_providers.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/content_row.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_mapping.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';
import 'package:movexa/features/settings/streaming_provider_screen.dart';

import 'test_harness.dart';

const String _token = 'test-read-token-123';

class _Transport implements MetadataTransport {
  _Transport(this.handler);

  final MetadataResponse Function(Uri uri) handler;
  int calls = 0;

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by TMDB');
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls += 1;
    return handler(uri);
  }
}

class _SlowTransport implements MetadataTransport {
  int active = 0;
  int peak = 0;

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by TMDB');
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    active += 1;
    peak = max(peak, active);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    active -= 1;
    return _page(<Map<String, dynamic>>[_title(1)]);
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

Map<String, dynamic> _title(int id, {String type = 'movie'}) {
  return <String, dynamic>{
    'id': id,
    'media_type': type,
    'title': type == 'movie' ? 'Title $id' : null,
    'name': type == 'tv' ? 'Title $id' : null,
    'original_title': type == 'movie' ? 'Title $id' : null,
    'original_name': type == 'tv' ? 'Title $id' : null,
    'overview': 'Overview $id',
    'poster_path': '/poster$id.jpg',
    'backdrop_path': '/back$id.jpg',
    'vote_average': 7.5,
    'vote_count': 100,
    'popularity': 100.0,
    'original_language': 'en',
    'adult': false,
    'genre_ids': <int>[28],
    'release_date': type == 'movie' ? '2025-06-01' : null,
    'first_air_date': type == 'tv' ? '2025-06-01' : null,
  };
}

MetadataResponse _fixture(Uri uri) {
  final String path = uri.path;
  if (path.contains('genre/movie/list')) return _genrePage(movie: true);
  if (path.contains('genre/tv/list')) return _genrePage(movie: false);
  if (path.contains('trending/tv') || path.contains('/tv/')) {
    return _page(<Map<String, dynamic>>[_title(2, type: 'tv')]);
  }
  if (path.contains('trending/movie') || path.contains('/movie/')) {
    return _page(<Map<String, dynamic>>[_title(1)]);
  }
  if (path.contains('trending/all')) {
    return _page(<Map<String, dynamic>>[_title(1), _title(2, type: 'tv')]);
  }
  return _page(<Map<String, dynamic>>[_title(1)]);
}

TmdbClient _client(
  MetadataTransport transport, {
  TmdbConfig config = const TmdbConfig(readToken: _token),
}) {
  return TmdbClient(
    config: config,
    transport: transport,
    cache: MemoryMetadataCache(),
    sleep: (Duration _) async {},
    random: Random(1),
  );
}

class _ChipProvider implements MetadataProvider {
  final List<String> railCalls = <String>[];

  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async {
    return HomeFeed(
      mode: type,
      heroes: const <MediaTitle>[],
      rows: <HomeRow>[
        HomeRow(
          id: 'recentlyReleased',
          title: 'Recently Released',
          items: <HomeRowItem>[
            HomeRowItem(_media('base', 'Base Title')),
          ],
        ),
      ],
    );
  }

  @override
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async {
    railCalls.add('$railId:$chipId');
    if (railId == 'recentlyReleased' && chipId == 'movies') {
      return <MediaTitle>[_media('chip', 'Chip Movie')];
    }
    return const <MediaTitle>[];
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
  }) async =>
      const <MediaTitle>[];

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

MediaTitle _media(String id, String title) {
  return MediaTitle(
    id: id,
    title: title,
    tagline: '',
    synopsis: '',
    type: 'Movie',
    year: 2026,
    rating: 7.5,
    genres: const <String>['Action'],
    artIndex: 0,
  );
}

class _BrowseProvider implements MetadataProvider {
  _BrowseProvider({this.empty = false});

  final bool empty;
  int browseCalls = 0;
  List<String> capturedGenres = const <String>[];
  List<String> capturedOriginalLanguages = const <String>[];
  List<String> capturedCountries = const <String>[];
  List<String> capturedFormats = const <String>[];

  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async =>
      const HomeFeed(
        mode: ContentType.movieTv,
        heroes: <MediaTitle>[],
        rows: <HomeRow>[],
      );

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
  }) async {
    browseCalls += 1;
    capturedGenres = genres;
    capturedOriginalLanguages = originalLanguages;
    capturedCountries = countries;
    capturedFormats = formats;
    if (empty) return const <MediaTitle>[];
    return <MediaTitle>[_media('tmdb-movie-77', 'Anime Live Title')];
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
  }) async =>
      const <MediaTitle>[];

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

class _ThrowingProvider implements MetadataProvider {
  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async {
    throw const MetadataNetworkException('offline');
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
  }) async =>
      const <MediaTitle>[];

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

void main() {
  group('TMDB transient failures', () {
    test('retries a SocketException and succeeds', () async {
      int attempts = 0;
      final _Transport transport = _Transport((Uri uri) {
        attempts += 1;
        if (attempts == 1) throw const SocketException('network dropped');
        return _page(<Map<String, dynamic>>[_title(1)]);
      });
      final TmdbClient client = _client(transport);

      await client.trending('movie');

      expect(attempts, 2);
    });

    test('retries a TimeoutException and succeeds', () async {
      int attempts = 0;
      final _Transport transport = _Transport((Uri uri) {
        attempts += 1;
        if (attempts == 1) throw TimeoutException('timed out');
        return _page(<Map<String, dynamic>>[_title(1)]);
      });
      final TmdbClient client = _client(transport);

      await client.trending('movie');

      expect(attempts, 2);
    });

    test('retries 5xx and succeeds', () async {
      int attempts = 0;
      final _Transport transport = _Transport((Uri uri) {
        attempts += 1;
        if (attempts == 1) {
          return const MetadataResponse(statusCode: 503, body: '{}');
        }
        return _page(<Map<String, dynamic>>[_title(1)]);
      });
      final TmdbClient client = _client(transport);

      await client.trending('movie');

      expect(attempts, 2);
    });

    test('stops after three retries on a persistent failure', () async {
      final _Transport transport = _Transport(
        (Uri uri) => const MetadataResponse(statusCode: 503, body: '{}'),
      );
      final TmdbClient client = _client(transport);

      await expectLater(
        client.trending('movie'),
        throwsA(isA<MetadataNetworkException>()),
      );

      expect(transport.calls, 4);
    });

    test('fails over when one TMDB API host is blocked', () async {
      final List<String> hosts = <String>[];
      final _Transport transport = _Transport((Uri uri) {
        hosts.add(uri.host);
        if (uri.host == NetworkAllowlist.tmdbApiAltHost) {
          throw const SocketException('host blocked');
        }
        return _page(<Map<String, dynamic>>[_title(1)]);
      });
      final TmdbClient client = _client(transport);

      await client.trending('movie');
      await client.trending('movie', page: 2);

      expect(hosts, <String>[
        NetworkAllowlist.tmdbApiAltHost,
        NetworkAllowlist.tmdbApiHost,
        NetworkAllowlist.tmdbApiHost,
      ]);
    });

    test('tries both TMDB API hosts when they are all unreachable', () async {
      final List<String> hosts = <String>[];
      final _Transport transport = _Transport((Uri uri) {
        hosts.add(uri.host);
        throw const SocketException('offline');
      });
      final TmdbClient client = _client(transport);

      await expectLater(
        client.trending('movie'),
        throwsA(isA<MetadataNetworkException>()),
      );

      expect(hosts, contains(NetworkAllowlist.tmdbApiAltHost));
      expect(hosts, contains(NetworkAllowlist.tmdbApiHost));
      expect(hosts.first, NetworkAllowlist.tmdbApiAltHost);
      expect(hosts.length.isEven, isTrue);
    });

    test('limits parallel requests to four', () async {
      final _SlowTransport transport = _SlowTransport();
      final TmdbClient client = _client(transport);

      await Future.wait<TmdbPage>(<Future<TmdbPage>>[
        for (int page = 1; page <= 8; page++)
          client.trending('movie', page: page),
      ]);

      expect(transport.peak, lessThanOrEqualTo(4));
    });
  });

  group('TMDB failed rail state', () {
    test('keeps every rail and marks only the failed one', () async {
      final _Transport transport = _Transport((Uri uri) {
        if (uri.path.contains('/tv/top_rated')) {
          return const MetadataResponse(statusCode: 503, body: '{}');
        }
        return _fixture(uri);
      });
      final TmdbProvider provider = TmdbProvider(_client(transport));

      final HomeFeed feed = await provider.home(ContentType.movieTv);

      expect(feed.rows.length, 11);
      final HomeRow failed = feed.rows.firstWhere(
        (HomeRow row) => row.id == 'topRated',
      );
      expect(failed.status, HomeRowStatus.error);
      expect(failed.items, isEmpty);
      expect(failed.error, isNotNull);
      expect(
        feed.rows.where((HomeRow row) => row.id != 'topRated').every(
              (HomeRow row) => row.status == HomeRowStatus.ready,
            ),
        isTrue,
      );
    });
  });

  group('Rail presentation', () {
    testWidgets('an empty loading rail shows poster skeletons',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SizedBox(
            height: 420,
            child: ContentRow(
              row: const HomeRow(
                id: 'nowPlaying',
                title: 'Now Playing',
                items: <HomeRowItem>[],
              ),
              type: ContentType.movieTv,
              showTitle: true,
              showRating: true,
              segments: const <RailSegment>[],
              segment: const RailSegment(id: 'all', label: 'All'),
              onSegmentChanged: (RailSegment _) {},
              onOpen: (MediaTitle _) {},
              onSeeAll: () {},
              loading: true,
            ),
          ),
          settings,
        ),
      );

      expect(find.byType(SkeletonBox), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('rail-retry-nowPlaying')),
        findsNothing,
      );
    });

    testWidgets('a failed rail shows a working retry action',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      bool retried = false;
      await tester.pumpWidget(
        testApp(
          SizedBox(
            height: 420,
            child: ContentRow(
              row: const HomeRow(
                id: 'nowPlaying',
                title: 'Now Playing',
                items: <HomeRowItem>[],
              ),
              type: ContentType.movieTv,
              showTitle: true,
              showRating: true,
              segments: const <RailSegment>[],
              segment: const RailSegment(id: 'all', label: 'All'),
              onSegmentChanged: (RailSegment _) {},
              onOpen: (MediaTitle _) {},
              onSeeAll: () {},
              error: 'request-failed',
              onRetry: () => retried = true,
            ),
          ),
          settings,
        ),
      );

      expect(
        find.byKey(const ValueKey<String>('rail-retry-nowPlaying')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('rail-retry-nowPlaying')),
      );
      await tester.pump();
      expect(retried, isTrue);
    });
  });

  group('TMDB rail chips', () {
    testWidgets('tapping a chip shows the fetched chip results',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      final _ChipProvider provider = _ChipProvider();
      MetadataService.instance.provider = provider;
      MetadataService.instance.settings = settings;
      addTearDown(() {
        MetadataService.instance.provider = null;
        MetadataService.instance.settings = null;
      });

      await tester.pumpWidget(testApp(const HomeScreen(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final Finder chip = find.byKey(
        const ValueKey<String>('rail-segment-recentlyReleased-movies'),
      );
      expect(chip, findsOneWidget);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(provider.railCalls, contains('recentlyReleased:movies'));
      expect(find.text('Chip Movie'), findsOneWidget);
      expect(find.text('Base Title'), findsNothing);
    });
  });

  group('Streaming provider TMDB shelf', () {
    test('ISO codes from provider profiles survive filter mapping', () {
      expect(tmdbLanguageCode('ja'), 'ja');
      expect(tmdbLanguageCode('ko'), 'ko');
      expect(tmdbLanguageCode('bn'), 'bn');
      expect(tmdbCountryCode('in'), 'IN');
      expect(tmdbCountryCode('gb'), 'GB');
      expect(tmdbCountryCode('us'), 'US');
    });

    testWidgets('Crunchyroll asks TMDB for Japanese animation only',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      final _BrowseProvider provider = _BrowseProvider();
      MetadataService.instance.provider = provider;
      MetadataService.instance.settings = settings;
      addTearDown(() {
        MetadataService.instance.provider = null;
        MetadataService.instance.settings = null;
      });

      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('crunchyroll')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(provider.browseCalls, 1);
      expect(provider.capturedGenres, contains('Animation'));
      expect(provider.capturedOriginalLanguages, contains('ja'));
      expect(
        find.byKey(const ValueKey<String>('provider-tmdb-badge')),
        findsOneWidget,
      );
      expect(find.text('Anime Live Title'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('provider-sample-badge')),
        findsNothing,
      );
    });

    testWidgets('an empty anime query keeps the local placeholder',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      final _BrowseProvider provider = _BrowseProvider(empty: true);
      MetadataService.instance.provider = provider;
      MetadataService.instance.settings = settings;
      addTearDown(() {
        MetadataService.instance.provider = null;
        MetadataService.instance.settings = null;
      });

      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('crunchyroll')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      // Crunchyroll never falls back to a generic movie shelf: no TMDB anime
      // data means the bundled anime placeholders stay visible.
      expect(provider.browseCalls, 1);
      expect(provider.capturedGenres, contains('Animation'));
      expect(provider.capturedOriginalLanguages, contains('ja'));
      expect(
        find.byKey(const ValueKey<String>('provider-tmdb-badge')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('provider-sample-badge')),
        findsOneWidget,
      );
    });

    testWidgets('an empty brand query falls back to a generic TMDB shelf',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      final _BrowseProvider provider = _BrowseProvider(empty: true);
      MetadataService.instance.provider = provider;
      MetadataService.instance.settings = settings;
      addTearDown(() {
        MetadataService.instance.provider = null;
        MetadataService.instance.settings = null;
      });

      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('bbc-iplayer')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(provider.browseCalls, 2);
      expect(provider.capturedGenres, isEmpty);
      expect(provider.capturedOriginalLanguages, isEmpty);
      expect(provider.capturedFormats, contains('Movie'));
    });
  });

  group('Online metadata failure', () {
    testWidgets('shows a retry state instead of the SAMPLE catalogue',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final settings = await testSettings();
      MetadataService.instance.provider = _ThrowingProvider();
      MetadataService.instance.settings = settings;
      addTearDown(() {
        MetadataService.instance.provider = null;
        MetadataService.instance.settings = null;
      });

      await tester.pumpWidget(testApp(const HomeScreen(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Live catalogue didn’t load'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
