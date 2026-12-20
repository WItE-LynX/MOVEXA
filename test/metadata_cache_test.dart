import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';

CacheEntry _entry() => CacheEntry(
      savedAt: DateTime.now(),
      ttl: const Duration(hours: 1),
      payload: <String, dynamic>{
        'genres': <Map<String, dynamic>>[
          <String, dynamic>{'id': 18, 'name': 'Drama'},
        ],
      },
    );

class _CacheWriteFails implements MetadataCacheStore {
  @override
  Future<CacheEntry?> read(String key) async => null;

  @override
  Future<void> write(String key, CacheEntry entry) async {
    throw const FileSystemException('cache directory deleted');
  }

  @override
  Future<void> clear() async {}

  @override
  Future<int> sizeBytes() async => 0;
}

class _CacheBroken implements MetadataCacheStore {
  @override
  Future<CacheEntry?> read(String key) async {
    throw const FileSystemException('cache folder unavailable');
  }

  @override
  Future<void> write(String key, CacheEntry entry) async {
    throw const FileSystemException('cache folder unavailable');
  }

  @override
  Future<void> clear() async {}

  @override
  Future<int> sizeBytes() async => 0;
}

class _JsonTransport implements MetadataTransport {
  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    if (uri.path.contains('/genre/')) {
      return const MetadataResponse(
        statusCode: 200,
        body: '{"genres":[{"id":18,"name":"Drama"}]}',
      );
    }
    return const MetadataResponse(
      statusCode: 200,
      body: '{"page":1,"total_pages":1,"total_results":1,"results":'
          '[{"id":1,"media_type":"movie","title":"Recovered",'
          '"poster_path":null,"backdrop_path":null,"vote_average":7.0,'
          '"vote_count":10,"popularity":1.0,"original_language":"en",'
          '"adult":false,"genre_ids":[]}]}',
    );
  }

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by TMDB');
  }
}

void main() {
  group('FileMetadataCache', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('movexa_metadata_cache_');
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('recreates a cache folder deleted by the OS mid-session', () async {
      final FileMetadataCache cache = FileMetadataCache(
        directoryProvider: () async => root,
      );
      await cache.write('genres:movie', _entry());
      expect(await cache.read('genres:movie'), isNotNull);

      // Settings -> Clear cache (or Android trimming app storage) removes the
      // folder while Flutter keeps running.
      await root.delete(recursive: true);
      expect(await root.exists(), isFalse);

      await expectLater(
        cache.write('genres:movie', _entry()),
        completes,
      );
      expect(await root.exists(), isTrue);
      expect(await cache.read('genres:movie'), isNotNull);
    });

    test('a write failure is swallowed instead of breaking metadata',
        () async {
      final File blocker = File('${root.path}/blocked');
      await blocker.writeAsString('not a directory');
      final FileMetadataCache cache = FileMetadataCache(
        directoryProvider: () async => Directory('${blocker.path}/metadata'),
      );

      await expectLater(
        cache.write('genres:movie', _entry()),
        completes,
      );
    });
  });

  group('TmdbClient cache tolerance', () {
    test('returns a genre list even when the cache write fails', () async {
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: 'test-token'),
        transport: _JsonTransport(),
        cache: _CacheWriteFails(),
        sleep: (Duration _) async {},
      );

      final List<TmdbGenre> genres = await client.genres(isMovie: true);
      expect(genres, hasLength(1));
      expect(genres.single.name, 'Drama');
    });

    test('returns rail titles even when the cache write fails', () async {
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: 'test-token'),
        transport: _JsonTransport(),
        cache: _CacheWriteFails(),
        sleep: (Duration _) async {},
      );

      final TmdbPage page = await client.trending('movie');
      expect(page.results.single.title, 'Recovered');
    });

    test('treats an unreadable cache as a miss instead of a failure', () async {
      final TmdbClient client = TmdbClient(
        config: const TmdbConfig(readToken: 'test-token'),
        transport: _JsonTransport(),
        cache: _CacheBroken(),
        sleep: (Duration _) async {},
      );

      final List<TmdbGenre> genres = await client.genres(isMovie: true);
      expect(genres.single.name, 'Drama');
    });
  });
}
