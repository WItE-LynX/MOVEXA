import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/hero_artwork.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/artwork.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/metadata_provider.dart';
import 'package:movexa/features/metadata/data/metadata_service.dart';
import 'package:movexa/features/metadata/data/title_artwork.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';

import 'test_harness.dart';

const String _backdrop = 'https://image.tmdb.org/t/p/w780/backdrop.jpg';
const String _originalBackdrop =
    'https://image.tmdb.org/t/p/original/backdrop.jpg';
const String _poster = 'https://image.tmdb.org/t/p/w500/poster.jpg';
const String _logo = 'https://image.tmdb.org/t/p/w500/logo.png';

/// Metadata provider that also answers the optional hero-art seam. Only
/// [supportsMoviesAndSeries] and [titleArtwork] are used by this test; the
/// catalogue methods exist to satisfy [MetadataProvider].
class _ArtworkProvider implements MetadataProvider, TitleArtworkProvider {
  _ArtworkProvider(this.artwork);

  final TitleArtwork? artwork;
  int artworkCalls = 0;

  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<TitleArtwork?> titleArtwork(MediaTitle title) async {
    artworkCalls += 1;
    return artwork;
  }

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false, bool adultMode = false}) async =>
      HomeFeed(
          mode: type, heroes: const <MediaTitle>[], rows: const <HomeRow>[]);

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
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async =>
      null;

  @override
  void updateLocale({required String language, required String region}) {}

  @override
  Future<List<String>> genres() async => const <String>[];
}

MediaTitle _title(String id, {String? banner, String? poster}) {
  return MediaTitle(
    id: id,
    title: 'Logo Title',
    tagline: '',
    synopsis: '',
    type: 'Movie',
    year: 2026,
    rating: 8.2,
    genres: const <String>['Action', 'Drama'],
    artIndex: 0,
    posterUrl: poster,
    bannerUrl: banner,
  );
}

Widget _hero(MediaTitle title) {
  return SizedBox(
    height: 600,
    child: HeroCarousel(
      items: <MediaTitle>[title],
      controller: PageController(),
      index: 0,
      onPageChanged: (int _) {},
      onOpen: (MediaTitle _) {},
      onInfo: (MediaTitle _) {},
    ),
  );
}

void main() {
  group('HeroArtwork', () {
    test('upgrades TMDB files to the original size', () {
      expect(HeroArtwork.original(_backdrop), _originalBackdrop);
      expect(HeroArtwork.original(_poster),
          'https://image.tmdb.org/t/p/original/poster.jpg');
    });

    test('keeps non-TMDB URLs and rejects empty ones', () {
      const String anilist = 'https://s4.anilist.co/file/anilistcdn/test.jpg';
      expect(HeroArtwork.original(anilist), anilist);
      expect(HeroArtwork.original(null), isNull);
      expect(HeroArtwork.original('  '), isNull);
    });

    test('prefers the banner and falls back to the poster', () {
      expect(
        HeroArtwork.resolved(banner: _backdrop, poster: _poster),
        _originalBackdrop,
      );
      expect(
        HeroArtwork.resolved(poster: _poster),
        'https://image.tmdb.org/t/p/original/poster.jpg',
      );
      expect(HeroArtwork.resolved(banner: null, poster: null), isNull);
    });

    testWidgets('decodes TMDB-sized hero artwork, not screen-sized',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late int width;
      late int height;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              width = HeroArtwork.decodeWidth(context);
              height = HeroArtwork.decodeHeight(context, 600);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(width, HeroArtwork.decodeMaxWidth);
      expect(height, (600 * 3 * 1.15).round());
    });
  });

  group('TitleArtwork', () {
    test('picks the English logo and the text-free backdrop', () {
      final TitleArtwork artwork = TitleArtwork.fromTmdbImages(
        const TmdbImages(
          logos: <TmdbImage>[
            TmdbImage(path: '/fr.png', language: 'fr'),
            TmdbImage(path: '/en.png', language: 'en'),
          ],
          backdrops: <TmdbImage>[
            TmdbImage(path: '/printed.jpg', language: 'en'),
            TmdbImage(path: '/clean.jpg'),
          ],
        ),
      );

      expect(artwork.logoUrl, 'https://image.tmdb.org/t/p/w500/en.png');
      expect(
        artwork.backdropUrl,
        'https://image.tmdb.org/t/p/original/clean.jpg',
      );
    });

    test('falls back to the first logo and the poster', () {
      final TitleArtwork artwork = TitleArtwork.fromTmdbImages(
        const TmdbImages(
          logos: <TmdbImage>[TmdbImage(path: '/first.png', language: 'ja')],
          posters: <TmdbImage>[TmdbImage(path: '/poster.jpg')],
        ),
      );

      expect(artwork.logoUrl, 'https://image.tmdb.org/t/p/w500/first.png');
      expect(
        artwork.backdropUrl,
        'https://image.tmdb.org/t/p/original/poster.jpg',
      );
    });

    test('empty TMDB images mean no title art', () {
      const TitleArtwork artwork = TitleArtwork();
      expect(artwork.isEmpty, isTrue);
      final TitleArtwork parsed =
          TitleArtwork.fromTmdbImages(const TmdbImages());
      expect(parsed.isEmpty, isTrue);
    });
  });

  group('Home hero title art', () {
    testWidgets('shows the TMDB logo and HD backdrop when available',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final bool Function() previousGate = NetworkImageGate.allowed;
      final MetadataProvider? previousProvider =
          MetadataService.instance.provider;
      final AppSettingsController settings = await testSettings();
      final _ArtworkProvider provider = _ArtworkProvider(
        const TitleArtwork(logoUrl: _logo, backdropUrl: _originalBackdrop),
      );
      MetadataService.instance.provider = provider;
      MetadataService.instance.debugResetTitleArtwork();
      NetworkImageGate.isAllowed = () => true;
      addTearDown(() {
        MetadataService.instance.provider = previousProvider;
        MetadataService.instance.debugResetTitleArtwork();
        NetworkImageGate.isAllowed = previousGate;
      });

      await tester.pumpWidget(
        testApp(_hero(_title('tmdb-movie-77', banner: _backdrop)), settings),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('hero-title-logo')),
        findsOneWidget,
      );
      final Artwork artwork = tester.widget<Artwork>(find.byType(Artwork));
      expect(artwork.imageUrl, _originalBackdrop);
      expect(artwork.imageCacheWidth, HeroArtwork.decodeMaxWidth);
      expect(artwork.imageCacheHeight, greaterThan(0));
      expect(artwork.imageResizePolicy, ResizeImagePolicy.fit);
      expect(artwork.imageAlignment, Alignment.topCenter);
      expect(provider.artworkCalls, 1);
    });

    testWidgets('keeps the text title when there is no TMDB art',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final MetadataProvider? previousProvider =
          MetadataService.instance.provider;
      final AppSettingsController settings = await testSettings();
      MetadataService.instance.provider = null;
      MetadataService.instance.debugResetTitleArtwork();
      addTearDown(() {
        MetadataService.instance.provider = previousProvider;
        MetadataService.instance.debugResetTitleArtwork();
      });

      await tester.pumpWidget(
        testApp(_hero(_title('sample-local', poster: _poster)), settings),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('hero-title-logo')),
        findsNothing,
      );
      expect(find.text('Logo Title'), findsOneWidget);
      final Artwork artwork = tester.widget<Artwork>(find.byType(Artwork));
      expect(
        artwork.imageUrl,
        'https://image.tmdb.org/t/p/original/poster.jpg',
      );
      expect(artwork.imageAlignment, Alignment.topCenter);
      expect(artwork.imageCacheWidth, HeroArtwork.decodeMaxWidth);
    });

    testWidgets('performance mode keeps the slow artwork drift',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final PageController controller = PageController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            height: 600,
            child: HeroCarousel(
              items: <MediaTitle>[_title('artwork-drift')],
              controller: controller,
              index: 0,
              // Performance mode may drop the slide/parallax; the artwork
              // drift is a separate, explicit-motion setting.
              reduceMotion: true,
              artworkMotion: true,
              onPageChanged: (int _) {},
              onOpen: (MediaTitle _) {},
              onInfo: (MediaTitle _) {},
            ),
          ),
        ),
      );
      await tester.pump();

      final Finder zoom = find
          .ancestor(
            of: find.byType(Artwork),
            matching: find.byType(Transform),
          )
          .first;
      expect(
        tester.widget<Transform>(zoom).transform.storage[0],
        AppSizes.heroArtworkZoom,
      );

      await pumpFrames(tester, frames: 60);

      expect(
        tester.widget<Transform>(zoom).transform.storage[0],
        greaterThan(AppSizes.heroArtworkZoom),
      );
    });

    testWidgets('the service resolves each title only once',
        (WidgetTester tester) async {
      final MetadataProvider? previousProvider =
          MetadataService.instance.provider;
      final _ArtworkProvider provider =
          _ArtworkProvider(const TitleArtwork(logoUrl: _logo));
      MetadataService.instance.provider = provider;
      MetadataService.instance.debugResetTitleArtwork();
      addTearDown(() {
        MetadataService.instance.provider = previousProvider;
        MetadataService.instance.debugResetTitleArtwork();
      });

      final MediaTitle title = _title('tmdb-movie-78');
      await MetadataService.instance.titleArtwork(title);
      await MetadataService.instance.titleArtwork(title);

      expect(provider.artworkCalls, 1);
      expect(
        (await MetadataService.instance.titleArtwork(title))?.logoUrl,
        _logo,
      );
      expect(provider.artworkCalls, 1);
    });
  });
}
