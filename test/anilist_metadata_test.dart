import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/discovery/genres_screen.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_client.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/anilist_provider.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';

import 'test_harness.dart';

class _CaptureTransport implements MetadataTransport {
  _CaptureTransport(this.data);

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
    throw UnsupportedError('GET is not used by this fake');
  }
}

class _FakeMetadataProvider implements MetadataProvider {
  _FakeMetadataProvider(
    this.tag, {
    required this.supportsMoviesAndSeries,
    this.homeRowId = 'rail',
    this.railItems = const <MediaTitle>[],
  });

  final String tag;
  final String homeRowId;
  final List<MediaTitle> railItems;
  final List<String> calls = <String>[];

  @override
  final bool supportsMoviesAndSeries;

  MediaTitle _title(ContentType type) => MockCatalogue.forType(type).first;

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async {
    calls.add('home:${type.name}');
    final MediaTitle title = _title(type);
    return HomeFeed(
      mode: type,
      heroes: <MediaTitle>[title],
      rows: <HomeRow>[
        HomeRow(
          id: homeRowId,
          title: 'Rail',
          items: <HomeRowItem>[HomeRowItem(title)],
        ),
      ],
    );
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false, bool adultMode = false,
  }) async {
    calls.add('search:${type.name}:$query');
    return <MediaTitle>[_title(type)];
  }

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
    calls.add('browse:${type.name}');
    return <MediaTitle>[_title(type)];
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
    calls.add('rail:$railId:$chipId:${type.name}');
    return railItems;
  }

  @override
  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false, bool adultMode = false,
  }) async {
    calls.add('details:$id');
    return null;
  }

  @override
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async =>
      null;

  @override
  void updateLocale({required String language, required String region}) {}

  @override
  Future<List<String>> genres() async {
    calls.add('genres');
    return <String>['Genre-$tag'];
  }
}

Map<String, dynamic> _novelJson(int id) => <String, dynamic>{
      'id': id,
      'title': <String, dynamic>{
        'romaji': 'Novel $id',
        'english': 'Novel $id',
        'native': null,
      },
      'description': 'A novel synopsis',
      'coverImage': <String, dynamic>{
        'extraLarge': 'https://s4.anilist.co/file/anilistcdn/$id.jpg',
      },
      'bannerImage': null,
      'type': 'MANGA',
      'format': 'NOVEL',
      'status': 'RELEASING',
      'season': null,
      'seasonYear': 2026,
      'startDate': <String, dynamic>{'year': 2026, 'month': 1, 'day': 1},
      'episodes': null,
      'chapters': 12,
      'volumes': 2,
      'duration': null,
      'countryOfOrigin': 'JP',
      'averageScore': 81,
      'genres': <String>['Fantasy'],
      'tags': <Map<String, dynamic>>[],
      'trailer': null,
      'isAdult': false,
      'siteUrl': 'https://anilist.co/manga/$id',
    };

void main() {
  test('MetadataService routes Movies to TMDB and the rest to AniList',
      () async {
    final _FakeMetadataProvider movies =
        _FakeMetadataProvider('tmdb', supportsMoviesAndSeries: true);
    final _FakeMetadataProvider anime =
        _FakeMetadataProvider('anilist', supportsMoviesAndSeries: false);
    final MetadataProvider? previousProvider =
        MetadataService.instance.provider;
    final MetadataProvider? previousAnime =
        MetadataService.instance.animeProvider;
    final MetadataCacheStore? previousCache = MetadataService.instance.cache;
    final AppSettingsController? previousSettings =
        MetadataService.instance.settings;
    addTearDown(() {
      MetadataService.instance.provider = previousProvider;
      MetadataService.instance.animeProvider = previousAnime;
      MetadataService.instance.cache = previousCache;
      MetadataService.instance.settings = previousSettings;
    });

    MetadataService.instance.provider = movies;
    MetadataService.instance.animeProvider = anime;
    MetadataService.instance.cache = null;
    MetadataService.instance.settings = null;

    expect(MetadataService.instance.moviesOnline, isTrue);
    for (final ContentType type in ContentType.values) {
      expect(MetadataService.instance.canServe(type), isTrue);
    }

    await MetadataService.instance.home(ContentType.movieTv);
    await MetadataService.instance.home(ContentType.anime);
    await MetadataService.instance.home(ContentType.manga);
    await MetadataService.instance.home(ContentType.novel);
    expect(movies.calls, contains('home:movieTv'));
    expect(
        anime.calls,
        containsAll(<String>[
          'home:anime',
          'home:manga',
          'home:novel',
        ]));

    await MetadataService.instance.search('x', type: ContentType.movieTv);
    await MetadataService.instance.search('x', type: ContentType.manga);
    expect(movies.calls, contains('search:movieTv:x'));
    expect(anime.calls, contains('search:manga:x'));

    await MetadataService.instance.browse(type: ContentType.novel);
    expect(anime.calls, contains('browse:novel'));

    await MetadataService.instance.details('tmdb-movie-1');
    await MetadataService.instance.details('anilist-1');
    expect(movies.calls, contains('details:tmdb-movie-1'));
    expect(anime.calls, contains('details:anilist-1'));

    expect(
      await MetadataService.instance.genres(type: ContentType.anime),
      <String>['Genre-anilist'],
    );
    expect(
      await MetadataService.instance.genres(type: ContentType.movieTv),
      <String>['Genre-tmdb'],
    );
    expect(await MetadataService.instance.genres(), <String>['Genre-tmdb']);
  });

  test('AniList-only configuration leaves Movies & Series on SAMPLE', () async {
    final _FakeMetadataProvider anime =
        _FakeMetadataProvider('anilist', supportsMoviesAndSeries: false);
    final MetadataProvider? previousProvider =
        MetadataService.instance.provider;
    final MetadataProvider? previousAnime =
        MetadataService.instance.animeProvider;
    final AppSettingsController? previousSettings =
        MetadataService.instance.settings;
    addTearDown(() {
      MetadataService.instance.provider = previousProvider;
      MetadataService.instance.animeProvider = previousAnime;
      MetadataService.instance.settings = previousSettings;
    });

    MetadataService.instance.provider = null;
    MetadataService.instance.animeProvider = anime;
    MetadataService.instance.settings = null;

    expect(MetadataService.instance.moviesOnline, isFalse);
    expect(
      MetadataService.instance.canServe(ContentType.movieTv),
      isFalse,
    );
    expect(MetadataService.instance.canServe(ContentType.anime), isTrue);
    expect(
      await MetadataService.instance.home(ContentType.movieTv),
      isNull,
    );
    expect(
      await MetadataService.instance.home(ContentType.anime),
      isNotNull,
    );
  });

  test('AniList novel search asks for the NOVEL format', () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'Page': <String, dynamic>{'media': <Map<String, dynamic>>[]},
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.search('x', type: ContentType.novel);
    final Map<String, dynamic> body =
        jsonDecode(transport.bodies.single) as Map<String, dynamic>;
    final Map<String, dynamic> variables =
        body['variables'] as Map<String, dynamic>;
    expect(variables['type'], 'MANGA');
    expect(variables['format'], 'NOVEL');
    expect(body['query'], contains('format: \$format'));
  });

  test('AniList novel browse defaults to NOVEL; manga excludes NOVEL',
      () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'Page': <String, dynamic>{'media': <Map<String, dynamic>>[]},
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.browse(type: ContentType.novel);
    await provider.browse(
      type: ContentType.manga,
      excludedGenres: const <String>['Hentai'],
    );

    final Map<String, dynamic> novel =
        jsonDecode(transport.bodies[0]) as Map<String, dynamic>;
    final Map<String, dynamic> manga =
        jsonDecode(transport.bodies[1]) as Map<String, dynamic>;
    expect(
      (novel['variables'] as Map<String, dynamic>)['format'],
      'NOVEL',
    );
    expect(
      (manga['variables'] as Map<String, dynamic>).containsKey('format'),
      isFalse,
    );
    expect(
      (manga['variables'] as Map<String, dynamic>)['formatNot'],
      'NOVEL',
    );
    expect(
      (manga['variables'] as Map<String, dynamic>)['excludedGenres'],
      <String>['Hentai'],
    );
    expect(manga['query'], contains('genre_not_in: \$excludedGenres'));
  });

  test('AniList manga Home excludes NOVEL media', () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'trendingNow': <String, dynamic>{
          'media': <Map<String, dynamic>>[_novelJson(2)],
        },
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.home(ContentType.manga);
    final Map<String, dynamic> body =
        jsonDecode(transport.bodies.first) as Map<String, dynamic>;
    expect(body['query'], contains('format_not: NOVEL'));
    expect(body['query'], isNot(contains('format: NOVEL')));
  });

  test('AniList novel Home queries only NOVEL media', () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'trendingNow': <String, dynamic>{
          'media': <Map<String, dynamic>>[_novelJson(1)],
        },
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    final HomeFeed feed = await provider.home(ContentType.novel);
    final Map<String, dynamic> body =
        jsonDecode(transport.bodies.first) as Map<String, dynamic>;
    expect(body['query'], contains('format: NOVEL'));
    expect(feed.heroes, isNotEmpty);
    expect(feed.rows.any((HomeRow row) => row.id == 'trendingNow'), isTrue);
  });

  test('AniList Anime rail chips are real server queries', () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'Page': <String, dynamic>{'media': <Map<String, dynamic>>[]},
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.rail(
      'trendingNow',
      chipId: 'japanese',
      type: ContentType.anime,
    );
    await provider.rail(
      'classicAnime',
      chipId: '90s',
      type: ContentType.anime,
    );
    await provider.rail(
      'freshReleases',
      chipId: 'week',
      type: ContentType.anime,
    );

    final Map<String, dynamic> japanese =
        jsonDecode(transport.bodies[0]) as Map<String, dynamic>;
    final Map<String, dynamic> classic =
        jsonDecode(transport.bodies[1]) as Map<String, dynamic>;
    final Map<String, dynamic> week =
        jsonDecode(transport.bodies[2]) as Map<String, dynamic>;
    final Map<String, dynamic> japaneseVars =
        japanese['variables'] as Map<String, dynamic>;
    final Map<String, dynamic> classicVars =
        classic['variables'] as Map<String, dynamic>;
    final Map<String, dynamic> weekVars =
        week['variables'] as Map<String, dynamic>;

    expect(japaneseVars['type'], 'ANIME');
    expect(japaneseVars['country'], 'JP');
    expect(japaneseVars['sort'], <String>['TRENDING_DESC']);
    expect(classicVars['statuses'], <String>['FINISHED']);
    expect(classicVars['startGreater'], 19900101);
    expect(classicVars['startLesser'], 19991231);
    expect(weekVars['statuses'], <String>['RELEASING']);
    expect(weekVars['sort'], <String>['UPDATED_AT_DESC']);
    expect(weekVars['startGreater'], isNotNull);
    expect(weekVars['startLesser'], isNotNull);
  });

  test('AniList manga and novel rail chips keep their media boundary',
      () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'Page': <String, dynamic>{'media': <Map<String, dynamic>>[]},
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.rail(
      'topRated',
      chipId: 'manhwa',
      type: ContentType.manga,
    );
    await provider.rail(
      'popularThisWeek',
      chipId: 'fantasy',
      type: ContentType.novel,
    );

    final Map<String, dynamic> manga =
        jsonDecode(transport.bodies[0]) as Map<String, dynamic>;
    final Map<String, dynamic> novel =
        jsonDecode(transport.bodies[1]) as Map<String, dynamic>;
    final Map<String, dynamic> mangaVars =
        manga['variables'] as Map<String, dynamic>;
    final Map<String, dynamic> novelVars =
        novel['variables'] as Map<String, dynamic>;

    expect(mangaVars['type'], 'MANGA');
    expect(mangaVars['formatNot'], 'NOVEL');
    expect(mangaVars['country'], 'KR');
    expect(mangaVars['sort'], <String>['SCORE_DESC']);
    expect(novelVars['type'], 'MANGA');
    expect(novelVars['formats'], <String>['NOVEL']);
    expect(novelVars['genres'], <String>['Fantasy']);
    expect(manga['query'], contains('genre_not_in: \$excludedGenres'));
    expect(novel['query'], contains('format_in: \$formats'));
  });

  test('AniList recommended rail keeps the library genres', () async {
    final _CaptureTransport transport = _CaptureTransport(
      <String, dynamic>{
        'Page': <String, dynamic>{'media': <Map<String, dynamic>>[]},
      },
    );
    final AniListProvider provider = AniListProvider(
      AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      ),
    );

    await provider.rail(
      'recommended',
      type: ContentType.anime,
      filters: const ContentFilters(
        genres: <String>{'Action', 'Fantasy'},
      ),
    );

    final Map<String, dynamic> body =
        jsonDecode(transport.bodies.single) as Map<String, dynamic>;
    final Map<String, dynamic> vars = body['variables'] as Map<String, dynamic>;
    expect(vars['genres'], containsAll(<String>['Action', 'Fantasy']));
    expect(vars['sort'], <String>['FAVOURITES_DESC']);
  });

  testWidgets('Anime Home keeps every rail chip and queries it live',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    final AppSettingsController settings = await testSettings(
      <String, Object>{
        'content_prefs.type': 'anime',
        'app.startupType': 'Anime',
      },
    );
    final MediaTitle chipTitle = MockCatalogue.forType(ContentType.anime)[1];
    final _FakeMetadataProvider movies =
        _FakeMetadataProvider('tmdb', supportsMoviesAndSeries: true);
    final _FakeMetadataProvider anime = _FakeMetadataProvider(
      'anilist',
      supportsMoviesAndSeries: false,
      homeRowId: 'trendingNow',
      railItems: <MediaTitle>[chipTitle],
    );
    final MetadataProvider? previousProvider =
        MetadataService.instance.provider;
    final MetadataProvider? previousAnime =
        MetadataService.instance.animeProvider;
    final MetadataCacheStore? previousCache = MetadataService.instance.cache;
    final AppSettingsController? previousSettings =
        MetadataService.instance.settings;
    addTearDown(() {
      MetadataService.instance.provider = previousProvider;
      MetadataService.instance.animeProvider = previousAnime;
      MetadataService.instance.cache = previousCache;
      MetadataService.instance.settings = previousSettings;
    });
    MetadataService.instance.provider = movies;
    MetadataService.instance.animeProvider = anime;
    MetadataService.instance.cache = null;
    MetadataService.instance.settings = settings;

    await tester.pumpWidget(testApp(const HomeScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    for (final String chip in <String>[
      'japanese',
      'donghua',
      'korean',
      'western',
    ]) {
      expect(
        find.byKey(ValueKey<String>('rail-segment-trendingNow-$chip')),
        findsOneWidget,
      );
    }

    final Finder donghua =
        find.byKey(const ValueKey<String>('rail-segment-trendingNow-donghua'));
    await tester.ensureVisible(donghua);
    await tester.pump();
    await tester.tap(donghua);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(anime.calls, contains('rail:trendingNow:donghua:anime'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('Genres routes Anime to AniList and See All browses live',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    final AppSettingsController settings = await testSettings(
      <String, Object>{
        'content_prefs.type': 'anime',
        'app.startupType': 'Anime',
      },
    );
    final _FakeMetadataProvider movies =
        _FakeMetadataProvider('tmdb', supportsMoviesAndSeries: true);
    final _FakeMetadataProvider anime =
        _FakeMetadataProvider('anilist', supportsMoviesAndSeries: false);
    final MetadataProvider? previousProvider =
        MetadataService.instance.provider;
    final MetadataProvider? previousAnime =
        MetadataService.instance.animeProvider;
    final MetadataCacheStore? previousCache = MetadataService.instance.cache;
    final AppSettingsController? previousSettings =
        MetadataService.instance.settings;
    addTearDown(() {
      MetadataService.instance.provider = previousProvider;
      MetadataService.instance.animeProvider = previousAnime;
      MetadataService.instance.cache = previousCache;
      MetadataService.instance.settings = previousSettings;
    });
    MetadataService.instance.provider = movies;
    MetadataService.instance.animeProvider = anime;
    MetadataService.instance.cache = null;
    MetadataService.instance.settings = settings;

    await tester.pumpWidget(testApp(const GenresScreen(), settings));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('genre-Genre-anilist')),
      findsOneWidget,
    );
    expect(movies.calls, isNot(contains('genres')));

    await tester.tap(
      find.byKey(const ValueKey<String>('genre-Genre-anilist')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('see-all-screen')),
      findsOneWidget,
    );
    expect(anime.calls, contains('browse:anime'));
    expect(
      movies.calls.where((String call) => call.startsWith('browse:')),
      isEmpty,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
