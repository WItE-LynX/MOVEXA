import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/network/artwork_cache.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/ui/artwork.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 180, height: 260, child: child),
        ),
      ),
    );

void main() {
  testWidgets('gradient fallback stays visible until a network frame decodes',
      (WidgetTester tester) async {
    final bool Function() previousGate = NetworkImageGate.isAllowed;
    NetworkImageGate.isAllowed = () => true;
    addTearDown(() {
      NetworkImageGate.isAllowed = previousGate;
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });
    const String url =
        'https://image.tmdb.org/t/p/w500/artwork-fallback-test.jpg';
    expect(ArtworkCache.allows(url), isTrue);

    await tester.pumpWidget(
      _host(
        const Artwork(
          artIndex: 0,
          seed: 'Alpha',
          imageUrl: url,
          child: SizedBox(key: ValueKey<String>('artwork-child')),
        ),
      ),
    );

    // First paint: the network image has no decoded frame yet, so the
    // gradient and initial are visible and no RawImage is painted.
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
    expect(find.byKey(const ValueKey<String>('artwork-child')), findsOneWidget);

    final Image image = tester.widget<Image>(find.byType(Image));
    final BuildContext context = tester.element(find.byType(Image));
    expect(image.loadingBuilder, isNull);
    expect(
      image.frameBuilder!(context, const Text('frame'), null, false),
      isA<SizedBox>(),
    );
    expect(
      image.frameBuilder!(context, const Text('frame'), 0, false),
      isA<Text>(),
    );

    // The test HTTP client rejects the request; the errorBuilder removes the
    // image while the gradient fallback remains in place.
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
    expect(find.byKey(const ValueKey<String>('artwork-child')), findsOneWidget);
  });

  testWidgets('blocked image hosts keep the gradient with no Image widget',
      (WidgetTester tester) async {
    final bool Function() previousGate = NetworkImageGate.isAllowed;
    NetworkImageGate.isAllowed = () => false;
    addTearDown(() => NetworkImageGate.isAllowed = previousGate);

    await tester.pumpWidget(
      _host(
        const Artwork(
          artIndex: 2,
          seed: 'Blocked',
          imageUrl: 'https://image.tmdb.org/t/p/w500/blocked.jpg',
        ),
      ),
    );

    expect(find.text('B'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a missing bundled asset falls back to the gradient',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(
        const Artwork(
          artIndex: 1,
          seed: 'Beta',
          asset: 'assets/artwork_that_does_not_exist_test.png',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('B'), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
  });

  testWidgets('missing artwork renders the deterministic gradient and seed',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(
        const Artwork(
          artIndex: 3,
          seed: 'gamma',
          child: Text('overlay'),
        ),
      ),
    );

    expect(find.text('G'), findsOneWidget);
    expect(find.text('overlay'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
