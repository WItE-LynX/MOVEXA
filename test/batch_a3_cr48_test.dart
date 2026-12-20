import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_client.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/anilist_provider.dart';
import 'package:movexa/features/metadata/data/anilist_queries.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_mapping.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';

Map<String, dynamic> mediaJson(
  int id, {
  String english = 'Title',
  String? country = 'JP',
  String format = 'TV',
  String? trailerId,
  bool adult = false,
  List<String> genres = const <String>['Action'],
}) =>
    <String, dynamic>{
      'id': id,
      'title': <String, dynamic>{
        'romaji': english,
        'english': english,
        'native': null,
      },
      'description': '<p>A synopsis &amp; more</p>',
      'coverImage': <String, dynamic>{
        'extraLarge': 'https://s4.anilist.co/file/anilistcdn/$id.jpg',
      },
      'bannerImage': 'https://s4.anilist.co/file/anilistcdn/banner-$id.jpg',
      'format': format,
      'status': 'RELEASING',
      'season': 'SPRING',
      'seasonYear': 2026,
      'startDate': <String, dynamic>{'year': 2026, 'month': 4, 'day': 6},
      'episodes': 12,
      'countryOfOrigin': country,
      'averageScore': 84,
      'genres': genres,
      'tags': <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Shounen', 'rank': 90, 'isAdult': false},
      ],
      'trailer': trailerId == null
          ? null
          : <String, dynamic>{
              'id': trailerId,
              'site': 'youtube',
              'thumbnail': 'https://i.ytimg.com/vi/$trailerId/hqdefault.jpg',
            },
      'isAdult': adult,
      'siteUrl': 'https://anilist.co/anime/$id',
    };

class FakeTransport implements MetadataTransport {
  FakeTransport(this.body, {this.error});

  final String body;
  final MetadataNetworkException? error;
  int calls = 0;
  final List<Uri> uris = <Uri>[];

  @override
  Future<MetadataResponse> post(Uri uri, String requestBody) async {
    calls += 1;
    uris.add(uri);
    final MetadataNetworkException? failure = error;
    if (failure != null) throw failure;
    return MetadataResponse(statusCode: 200, body: body);
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) {
    throw UnsupportedError('GET is not used by this fake');
  }
}

void main() {
  group('CR-48 network allowlist', () {
    test('accepts only the AniList and official YouTube hosts over https', () {
      expect(
        NetworkAllowlist.isAllowed(Uri.parse('https://graphql.anilist.co/')),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(Uri.parse('https://s4.anilist.co/a.jpg')),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://www.youtube-nocookie.com/embed/abc'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
            Uri.parse('https://www.youtube.com/embed/x')),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(
            Uri.parse('https://i.ytimg.com/vi/a/hq.jpg')),
        isTrue,
      );
      expect(
        NetworkAllowlist.isAllowed(Uri.parse('http://graphql.anilist.co/')),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(Uri.parse('https://anilist.co.evil.test/')),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(Uri.parse('https://example.com/')),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://user:pass@graphql.anilist.co/'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isAllowed(
          Uri.parse('https://graphql.anilist.co:8443/'),
        ),
        isFalse,
      );
    });

    test('lib has no hard-coded host outside the allowlist', () {
      final RegExp pattern = RegExp(r'https?://([A-Za-z0-9.\-]+)');
      final List<String> bad = <String>[];
      for (final FileSystemEntity entity
          in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final String source = entity.readAsStringSync();
        for (final RegExpMatch match in pattern.allMatches(source)) {
          final String host = match.group(1)!.toLowerCase();
          if (host == 'graphql.anilist.co' ||
              host == 'anilist.co' ||
              host.endsWith('.anilist.co') ||
              host == 'api.themoviedb.org' ||
              host == 'api.tmdb.org' ||
              host == 'image.tmdb.org' ||
              host == 'www.youtube-nocookie.com' ||
              host == 'www.youtube.com' ||
              host == 'i.ytimg.com' ||
              NetworkAllowlist.repositoryHosts.contains(host)) {
            continue;
          }
          bad.add('${entity.path}: $host');
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('main manifest declares INTERNET', () {
      final String manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android.permission.INTERNET'));
    });
  });

  group('CR-48 mapping', () {
    test('maps AniList media to MediaTitle without inventing languages', () {
      final AniListMedia media = AniListMedia.fromJson(mediaJson(7));
      final MediaTitle title =
          mapAniListMedia(media, contentType: ContentType.anime);
      expect(title.id, 'anilist-7');
      expect(title.title, 'Title');
      expect(title.rating, 8.4);
      expect(title.year, 2026);
      expect(title.episodes, 12);
      expect(title.kind, 'Anime (Japan)');
      expect(title.format, 'TV');
      expect(title.status, 'Airing');
      expect(title.audio, isEmpty);
      expect(title.dubLanguages, isEmpty);
      expect(title.posterUrl, contains('s4.anilist.co'));
      expect(title.synopsis, 'A synopsis & more');
      expect(title.source, 'Metadata provided by AniList');
      expect(title.trailerId, isNull);
    });

    test('parses character and staff names supplied as full', () {
      final Map<String, dynamic> json = mediaJson(213457);
      json['characters'] = <String, dynamic>{
        'edges': <Map<String, dynamic>>[
          <String, dynamic>{
            'role': 'MAIN',
            'node': <String, dynamic>{
              'id': 305110,
              'name': <String, dynamic>{'full': 'Toshirou Kamiya'},
              'image': <String, dynamic>{
                'large': 'https://s4.anilist.co/file/character.png',
              },
            },
            'voiceActors': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 96764,
                'name': <String, dynamic>{'full': 'Kouki Uchiyama'},
                'languageV2': 'Japanese',
              },
            ],
          },
        ],
      };
      json['staff'] = <String, dynamic>{
        'edges': <Map<String, dynamic>>[
          <String, dynamic>{
            'role': 'Director',
            'node': <String, dynamic>{
              'id': 1,
              'name': <String, dynamic>{'full': 'A Director'},
            },
          },
        ],
      };
      final AniListMedia media = AniListMedia.fromJson(json);
      expect(media.characters.single.name, 'Toshirou Kamiya');
      expect(media.characters.single.voiceActors.single.name, 'Kouki Uchiyama');
      expect(media.staff.single.name, 'A Director');
    });

    test('CR-38 origin rules: Donghua, Manhwa and Manhua', () {
      expect(
        mapAniListMedia(
          AniListMedia.fromJson(mediaJson(1, country: 'CN')),
          contentType: ContentType.anime,
        ).kind,
        'Donghua (China)',
      );
      expect(
        mapAniListMedia(
          AniListMedia.fromJson(mediaJson(2, country: 'KR')),
          contentType: ContentType.manga,
        ).kind,
        'Manhwa',
      );
      expect(
        mapAniListMedia(
          AniListMedia.fromJson(mediaJson(3, country: 'CN')),
          contentType: ContentType.manga,
        ).kind,
        'Manhua',
      );
      expect(
        mapAniListMedia(
          AniListMedia.fromJson(mediaJson(4, country: 'US')),
          contentType: ContentType.novel,
        ).kind,
        'Novel',
      );
    });

    test('mature media is detected for Kids Mode', () {
      final AniListMedia hentai = AniListMedia.fromJson(
        mediaJson(9, genres: const <String>['Hentai']),
      );
      expect(isMatureMedia(hentai), isTrue);
      final AniListMedia adult =
          AniListMedia.fromJson(mediaJson(10, adult: true));
      expect(isMatureMedia(adult), isTrue);
      final AniListMedia safe = AniListMedia.fromJson(mediaJson(11));
      expect(isMatureMedia(safe), isFalse);
    });
  });

  group('CR-48 cache and client', () {
    test('cache entry ttl decides freshness', () {
      final CacheEntry fresh = CacheEntry(
        savedAt: DateTime.now(),
        ttl: const Duration(hours: 1),
        payload: const <String, dynamic>{'ok': true},
      );
      final CacheEntry stale = CacheEntry(
        savedAt: DateTime.now().subtract(const Duration(hours: 2)),
        ttl: const Duration(hours: 1),
        payload: const <String, dynamic>{'ok': true},
      );
      expect(fresh.isFresh, isTrue);
      expect(stale.isExpired, isTrue);
    });

    test('client dedupes identical in-flight queries and caches the result',
        () async {
      final Map<String, dynamic> data = <String, dynamic>{
        'Page': <String, dynamic>{'total': 0, 'media': <Object>[]},
      };
      final FakeTransport transport = FakeTransport(
        jsonEncode(<String, dynamic>{'data': data}),
      );
      final MemoryMetadataCache cache = MemoryMetadataCache();
      final AniListClient client = AniListClient(
        transport: transport,
        cache: cache,
      );
      final Future<Map<String, dynamic>> first = client.query(
        'query { x }',
        cacheKey: 'k',
        ttl: const Duration(hours: 1),
      );
      final Future<Map<String, dynamic>> second = client.query(
        'query { x }',
        cacheKey: 'k',
        ttl: const Duration(hours: 1),
      );
      await Future.wait(<Future<Map<String, dynamic>>>[first, second]);
      expect(transport.calls, 1);
      await client.query(
        'query { x }',
        cacheKey: 'k',
        ttl: const Duration(hours: 1),
      );
      expect(transport.calls, 1);
      expect(transport.uris.single.host, 'graphql.anilist.co');
    });

    test('token bucket drains, refills and reports the wait', () {
      DateTime now = DateTime(2026, 12, 4, 12);
      final TokenBucket bucket = TokenBucket(
        capacity: 2,
        refillPerMinute: 60,
        clock: () => now,
      );
      expect(bucket.delayFor(), Duration.zero);
      bucket.take();
      bucket.take();
      expect(bucket.tokens, lessThan(1));
      expect(bucket.delayFor(), greaterThan(Duration.zero));
      now = now.add(const Duration(seconds: 1));
      expect(bucket.delayFor(), Duration.zero);
      bucket.take();
      expect(bucket.delayFor(), greaterThan(Duration.zero));
    });

    test('429 honours Retry-After and retries', () async {
      final Map<String, dynamic> data = <String, dynamic>{'ok': true};
      int attempts = 0;
      final _RetryTransport transport = _RetryTransport(
        jsonEncode(<String, dynamic>{'data': data}),
        onPost: () => attempts++,
      );
      final AniListClient client = AniListClient(
        transport: transport,
        cache: MemoryMetadataCache(),
        sleep: (Duration _) async {},
      );
      final Map<String, dynamic> result = await client.query(
        'query { x }',
        cacheKey: 'retry',
        ttl: const Duration(hours: 1),
      );
      expect(result['ok'], isTrue);
      expect(attempts, 2);
    });
  });

  group('CR-48 home provider', () {
    test('maps the nine aliased rails and filters mature media in Kids Mode',
        () async {
      final Map<String, dynamic> pages = <String, dynamic>{};
      for (int index = 0; index < 9; index++) {
        pages[AniListQueries.homeAliases[index]] = <String, dynamic>{
          'pageInfo': <String, dynamic>{'total': 1},
          'media': <Map<String, dynamic>>[
            mediaJson(100 + index, english: 'Show $index'),
            mediaJson(200 + index, english: 'Adult $index', adult: true),
          ],
        };
      }
      final FakeTransport transport = FakeTransport(
        jsonEncode(<String, dynamic>{'data': pages}),
      );
      final AniListProvider provider = AniListProvider(
        AniListClient(transport: transport, cache: MemoryMetadataCache()),
      );
      final HomeFeed feed = await provider.home(ContentType.anime);
      expect(feed.heroes.length, 5);
      expect(feed.rows.length, 9);
      expect(
        feed.rows.map((HomeRow row) => row.id).toList(),
        <String>[
          'trendingNow',
          'freshReleases',
          'airingNow',
          'classicAnime',
          'isekai',
          'inProgress',
          'topRated',
          'comingSoon',
          'recommended',
        ],
      );
      expect(
        feed.rows.every((HomeRow row) => row.items.length == 1),
        isTrue,
      );
      final HomeFeed adult =
          await provider.home(ContentType.anime, adultMode: true);
      expect(
        adult.rows.every((HomeRow row) => row.items.length == 2),
        isTrue,
      );
      final HomeFeed kids = await provider.home(
        ContentType.anime,
        kidsMode: true,
        adultMode: true,
      );
      expect(kids.heroes.length, 5);
      expect(kids.rows.length, 9);
      expect(
        kids.rows.every((HomeRow row) => row.items.length == 1),
        isTrue,
      );
      expect(
        kids.rows.expand((HomeRow row) => row.items).any(
              (HomeRowItem item) => item.title.id.startsWith('anilist-2'),
            ),
        isFalse,
      );
      expect(
        transport.uris.every(
          (Uri uri) => uri.host == 'graphql.anilist.co',
        ),
        isTrue,
      );
    });
  });

  group('CR-48 settings', () {
    test('defaults and persistence', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController settings = AppSettingsController(prefs);
      expect(settings.onlineMetadata, isTrue);
      expect(settings.loadImages, ImageLoadPolicy.always);
      expect(settings.autoplayTrailers, TrailerAutoplayPolicy.always);

      settings.onlineMetadata = false;
      settings.loadImages = ImageLoadPolicy.wifiOnly;
      settings.autoplayTrailers = TrailerAutoplayPolicy.off;

      final AppSettingsController next = AppSettingsController(prefs);
      expect(next.onlineMetadata, isFalse);
      expect(next.loadImages, ImageLoadPolicy.wifiOnly);
      expect(next.autoplayTrailers, TrailerAutoplayPolicy.off);
    });
  });
}

class _RetryTransport implements MetadataTransport {
  _RetryTransport(this.body, {required this.onPost});

  final String body;
  final void Function() onPost;

  int _count = 0;

  @override
  Future<MetadataResponse> post(Uri uri, String requestBody) async {
    _count += 1;
    onPost();
    if (_count == 1) {
      throw const MetadataNetworkException(
        'rate limited',
        statusCode: 429,
        retryAfter: Duration.zero,
      );
    }
    return MetadataResponse(statusCode: 200, body: body);
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) {
    throw UnsupportedError('GET is not used by this fake');
  }
}
