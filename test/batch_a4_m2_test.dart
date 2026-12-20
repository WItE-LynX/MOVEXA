import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/network/artwork_cache.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/services/app_cache.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/artwork.dart';
import 'package:movexa/core/ui/network_artwork.dart';
import 'package:movexa/core/ui/prefetching_list.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/content_row.dart';

import 'test_harness.dart';

const String _animeCover =
    'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx1.jpg';

ScrollUpdateNotification _update(double pixels, double max, double delta) {
  return ScrollUpdateNotification(
    metrics: FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: max,
      pixels: pixels,
      viewportDimension: 400,
      axisDirection: AxisDirection.right,
      devicePixelRatio: 1,
    ),
    context: _FakeContext(),
    scrollDelta: delta,
  );
}

class _FakeContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    NetworkImageGate.isAllowed = () => false;
    ArtworkCache.debugPrecache = null;
  });

  tearDown(() {
    NetworkImageGate.isAllowed = () => false;
    ArtworkCache.debugPrecache = null;
  });

  group('CR-63(c) artwork decode policy', () {
    test('only allowlisted hosts pass the gate', () {
      expect(ArtworkCache.allows(_animeCover), isFalse);
      NetworkImageGate.isAllowed = () => true;
      expect(ArtworkCache.allows(_animeCover), isTrue);
      expect(
        ArtworkCache.allows('https://example.com/cover.jpg'),
        isFalse,
      );
      expect(
        ArtworkCache.allows('http://s4.anilist.co/cover.jpg'),
        isFalse,
      );
    });

    test('provider requests the painted width and height', () {
      NetworkImageGate.isAllowed = () => true;
      final ImageProvider<Object>? provider = ArtworkCache.providerFor(
        _animeCover,
        width: 280,
        height: 430,
      );
      expect(provider, isA<ResizeImage>());
      final ResizeImage resize = provider! as ResizeImage;
      expect(resize.width, 280);
      expect(resize.height, 430);
    });

    test('prefetch threshold is seventy percent, not the first pixel', () {
      expect(
        ArtworkCache.atPrefetchPoint(_update(699, 1000, 20).metrics),
        isFalse,
      );
      expect(
        ArtworkCache.atPrefetchPoint(_update(700, 1000, 20).metrics),
        isTrue,
      );
      expect(ArtworkCache.nextPrefetchIndex(20, 0.7), 14);
      expect(ArtworkCache.nextPrefetchIndex(0, 0.7), 0);
    });

    test('image cache stays bounded by the user setting and a count cap', () {
      AppCache.applyImageLimit('256 MB');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        256 * 1024 * 1024,
      );
      // 400 covers one full nine-rail live feed (216 posters plus heroes and
      // Continue Watching); the byte limit remains the memory bound.
      expect(PaintingBinding.instance.imageCache.maximumSize, 400);
      AppCache.applyImageLimit('512 MB');
    });
  });

  testWidgets('NetworkArtwork decodes at the painted size', (tester) async {
    usePhoneSize(tester);
    NetworkImageGate.isAllowed = () => true;
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 200,
          height: 300,
          child: NetworkArtwork(
            url: _animeCover,
            cacheWidth: 240,
            cacheHeight: 360,
          ),
        ),
      ),
    );
    await tester.pump();

    final Image image = tester.widget<Image>(find.byType(Image));
    final ResizeImage provider = image.image as ResizeImage;
    expect(provider.width, 240);
    expect(provider.height, 360);
    expect(NetworkAllowlist.isAllowed(Uri.parse(_animeCover)), isTrue);
  });

  testWidgets('Home rail Artwork carries the AniList URL and display size',
      (tester) async {
    usePhoneSize(tester);
    NetworkImageGate.isAllowed = () => true;
    final AppSettingsController settings = await testSettings();
    const RailSegment mix = RailSegment(id: 'mix', label: 'Mix');
    final MediaTitle title = MediaTitle(
      id: 'anilist-1',
      title: 'Network title',
      tagline: '',
      synopsis: '',
      type: 'TV',
      year: 2024,
      rating: 8.1,
      genres: const <String>['Drama'],
      artIndex: 0,
      posterUrl: _animeCover,
    );

    await tester.pumpWidget(
      testApp(
        SingleChildScrollView(
          child: ContentRow(
            row: HomeRow(
              id: 'trending',
              title: 'Trending Now',
              items: <HomeRowItem>[HomeRowItem(title)],
            ),
            type: ContentType.anime,
            showTitle: true,
            showRating: true,
            segments: const <RailSegment>[mix],
            segment: mix,
            onSegmentChanged: (RailSegment _) {},
            onOpen: (MediaTitle _) {},
            onSeeAll: () {},
          ),
        ),
        settings,
      ),
    );
    await tester.pump();

    final Artwork artwork = tester.widget<Artwork>(find.byType(Artwork));
    expect(artwork.imageUrl, _animeCover);
    expect(artwork.imageCacheWidth, greaterThan(0));
    expect(artwork.imageCacheHeight, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('PrefetchingList warms the first page and the next page at 70 %',
      (tester) async {
    usePhoneSize(tester);
    final List<String> calls = <String>[];
    ArtworkCache.debugPrecache = (
      BuildContext context,
      String? url, {
      required int width,
      int? height,
    }) async {
      if (url != null) calls.add(url);
    };
    final List<String> urls = <String>[
      for (int index = 0; index < 20; index++)
        'https://s4.anilist.co/file/anilistcdn/$index.jpg',
    ];
    final ScrollController controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 120,
            child: PrefetchingList(
              urls: urls,
              cacheWidth: 280,
              cacheHeight: 430,
              signature: 'test-rail',
              batch: 4,
              child: ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: urls.length,
                itemBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: 120),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(calls, urls.take(4).toList());

    controller.jumpTo(controller.position.maxScrollExtent * 0.7);
    await tester.pump();
    expect(calls, containsAll(urls.sublist(14, 18)));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
