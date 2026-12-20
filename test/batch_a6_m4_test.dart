import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/metadata/data/metadata_cache.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/metadata_transport.dart';
import 'package:movexa/features/metadata/data/tmdb_client.dart';
import 'package:movexa/features/metadata/data/tmdb_config.dart';
import 'package:movexa/features/metadata/data/tmdb_provider.dart';
import 'package:movexa/features/settings/contributors_screen.dart';
import 'package:movexa/features/settings/privacy_centre_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';

import 'test_harness.dart';

const String token = 'test-read-token-123';
const String tmdbNotice =
    'This product uses the TMDb API but is not endorsed or certified by TMDb.';

String emptyPage() => jsonEncode(<String, dynamic>{
      'page': 1,
      'total_pages': 1,
      'total_results': 0,
      'results': <Map<String, dynamic>>[],
    });

class _FakeTransport implements MetadataTransport {
  _FakeTransport();

  final List<Uri> calls = <Uri>[];

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    throw UnsupportedError('POST is not used by this test');
  }

  @override
  Future<MetadataResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls.add(uri);
    return MetadataResponse(statusCode: 200, body: emptyPage());
  }
}

TmdbClient _client(_FakeTransport transport, {MemoryMetadataCache? cache}) {
  return TmdbClient(
    config: const TmdbConfig(readToken: token),
    transport: transport,
    cache: cache ?? MemoryMetadataCache(),
    sleep: (Duration _) async {},
  );
}

Finder _pageScrollable() => find
    .descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: _pageScrollable(),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CR-76 metadata settings', () {
    test('content language is separate from metadata language and region',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'content_prefs.languageChosen': true,
        'content_prefs.language': 'Hindi',
        'appearance.profileDance': false,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController settings =
          AppSettingsController(prefs, deviceRegion: 'US');
      // Choosing Hindi for badge preference must not ask TMDB for Hindi
      // titles. Only the explicit Metadata language does that.
      expect(settings.contentLanguage, 'Hindi');
      expect(settings.metadataLanguage, 'English');
      expect(settings.metadataRegion, 'US');

      settings.metadataLanguage = 'Japanese';
      settings.metadataRegion = 'JP';

      final AppSettingsController reloaded =
          AppSettingsController(prefs, deviceRegion: 'US');
      expect(reloaded.contentLanguage, 'Hindi');
      expect(reloaded.metadataLanguage, 'Japanese');
      expect(reloaded.metadataRegion, 'JP');
    });

    test('invalid language and region values are ignored', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.metadataLanguage, 'English');
      expect(settings.metadataRegion, 'IN');

      settings.metadataRegion = 'in';
      expect(settings.metadataRegion, 'IN');
      settings.metadataRegion = 'USA';
      expect(settings.metadataRegion, 'IN');
      settings.metadataRegion = 'fr';
      expect(settings.metadataRegion, 'FR');

      settings.metadataLanguage = '   ';
      expect(settings.metadataLanguage, 'English');
    });

    test('reset all settings restores the default locale', () async {
      final AppSettingsController settings = await testSettings();
      settings.metadataLanguage = 'Korean';
      settings.metadataRegion = 'KR';

      settings.resetAllSettings();

      expect(settings.metadataLanguage, 'English');
      expect(settings.metadataRegion, 'IN');
    });

    test('client applies a locale change to the URL and cache key', () async {
      final _FakeTransport transport = _FakeTransport();
      final MemoryMetadataCache cache = MemoryMetadataCache();
      final TmdbClient client = _client(transport, cache: cache);

      await client.trending('movie');
      expect(transport.calls.single.queryParameters['language'], 'en-US');
      expect(transport.calls.single.queryParameters['region'], 'IN');

      client.updateLocale(language: 'hi-IN', region: 'fr');
      expect(client.language, 'hi-IN');
      expect(client.region, 'FR');
      await client.trending('movie');
      expect(transport.calls.last.queryParameters['language'], 'hi-IN');
      expect(transport.calls.last.queryParameters['region'], 'FR');
      expect(transport.calls.length, 2);

      await client.trending('movie');
      expect(transport.calls.length, 2, reason: 'same locale reuses the cache');

      client.updateLocale(language: '', region: 'USA');
      await client.trending('movie');
      expect(client.language, 'hi-IN');
      expect(client.region, 'FR');
      expect(transport.calls.length, 2);
    });

    test('provider maps Content language for TMDB requests', () async {
      final _FakeTransport transport = _FakeTransport();
      final TmdbProvider provider = TmdbProvider(_client(transport));

      provider.updateLocale(language: 'Hindi', region: 'US');
      await provider.search('matrix', type: ContentType.movieTv);

      final Uri search = transport.calls.lastWhere(
        (Uri uri) => uri.path == '/3/search/multi',
      );
      expect(search.queryParameters['language'], 'hi-IN');
      expect(search.queryParameters['region'], 'US');
    });

    test('MetadataService routes locale updates to the provider', () async {
      final _FakeTransport transport = _FakeTransport();
      final AppSettingsController settings = await testSettings();
      final MetadataProvider? previousProvider =
          MetadataService.instance.provider;
      final MetadataProvider? previousAnime =
          MetadataService.instance.animeProvider;
      final MetadataCacheStore? previousCache = MetadataService.instance.cache;
      final AppSettingsController? previousSettings =
          MetadataService.instance.settings;
      final bool Function() previousGate = NetworkImageGate.allowed;
      addTearDown(() {
        MetadataService.instance.provider = previousProvider;
        MetadataService.instance.animeProvider = previousAnime;
        MetadataService.instance.cache = previousCache;
        MetadataService.instance.settings = previousSettings;
        NetworkImageGate.isAllowed = previousGate;
      });

      MetadataService.instance.configure(
        provider: TmdbProvider(_client(transport)),
        cache: MemoryMetadataCache(),
        settings: settings,
      );
      MetadataService.instance.updateMetadataLocale(
        language: 'Japanese',
        region: 'JP',
      );
      await MetadataService.instance.search(
        'matrix',
        type: ContentType.movieTv,
      );

      expect(transport.calls.last.queryParameters['language'], 'ja-JP');
      expect(transport.calls.last.queryParameters['region'], 'JP');
    });

    test('Online metadata off blocks TMDB requests and images', () async {
      final _FakeTransport transport = _FakeTransport();
      final AppSettingsController settings = await testSettings(
        <String, Object>{'metadata_prefs.online': false},
      );
      final MetadataProvider? previousProvider =
          MetadataService.instance.provider;
      final MetadataProvider? previousAnime =
          MetadataService.instance.animeProvider;
      final MetadataCacheStore? previousCache = MetadataService.instance.cache;
      final AppSettingsController? previousSettings =
          MetadataService.instance.settings;
      final bool Function() previousGate = NetworkImageGate.allowed;
      addTearDown(() {
        MetadataService.instance.provider = previousProvider;
        MetadataService.instance.animeProvider = previousAnime;
        MetadataService.instance.cache = previousCache;
        MetadataService.instance.settings = previousSettings;
        NetworkImageGate.isAllowed = previousGate;
      });

      MetadataService.instance.configure(
        provider: TmdbProvider(_client(transport)),
        cache: MemoryMetadataCache(),
        settings: settings,
      );

      expect(MetadataService.instance.online, isFalse);
      expect(MetadataService.instance.imagesAllowed, isFalse);
      expect(
        await MetadataService.instance.search(
          'matrix',
          type: ContentType.movieTv,
        ),
        isEmpty,
      );
      expect(transport.calls, isEmpty);
    });
  });

  group('CR-76 Privacy Centre', () {
    testWidgets('exposes TMDB controls and the exact attribution notice',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const PrivacyCentreScreen(), settings));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('come from TMDB'),
        findsOneWidget,
      );

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-metadata-language')),
      );
      expect(find.text('Metadata language'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-metadata-language')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hindi').first);
      await tester.pumpAndSettle();
      expect(settings.metadataLanguage, 'Hindi');

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-metadata-region')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-metadata-region')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('United States (US)').last);
      await tester.pumpAndSettle();
      expect(settings.metadataRegion, 'US');

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-tmdb-notice')),
      );
      expect(find.text(tmdbNotice), findsOneWidget);
      expect(find.textContaining('AniList'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Clear metadata cache shows size and empties the store',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final MetadataCacheStore? previousCache = MetadataService.instance.cache;
      addTearDown(() {
        MetadataService.instance.cache = previousCache;
      });

      final MemoryMetadataCache cache = MemoryMetadataCache();
      await cache.write(
        'fixture',
        CacheEntry(
          savedAt: DateTime.now(),
          ttl: const Duration(hours: 12),
          payload: <String, dynamic>{'ok': true},
        ),
      );
      MetadataService.instance.cache = cache;

      await tester.pumpWidget(testApp(const PrivacyCentreScreen(), settings));
      await tester.pumpAndSettle();
      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-clear-metadata-cache')),
      );
      expect(find.text('1 KB saved'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-clear-metadata-cache')),
      );
      await tester.pumpAndSettle();

      expect(cache.entries, isEmpty);
      expect(find.text('No saved metadata'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('CR-76 attribution', () {
    testWidgets('About shows the exact TMDB notice and opens licences',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await scrollUntilFound(
        tester,
        find.text('About'),
        const ValueKey<String>('settings-scroll'),
      );
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('about-scroll')),
        findsOneWidget,
      );
      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('about-tmdb-notice')),
      );
      expect(find.text(tmdbNotice), findsOneWidget);
      expect(find.text('Metadata provided by TMDB'), findsOneWidget);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('about-licences')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('about-licences')));
      await tester.pumpAndSettle();
      expect(find.text('Licenses'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Contributors shows the exact TMDB notice',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const ContributorsScreen(), settings),
      );
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('contributors-tmdb-notice')),
      );
      expect(find.text(tmdbNotice), findsOneWidget);
      expect(
        find.textContaining('AniList, MyAnimeList, Simkl and TMDB'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
