import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/fullscreen_landscape.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/trailer_screen.dart';
import 'package:movexa/features/reader/manga_reader_screen.dart';
import 'package:movexa/features/reader/novel_reader_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('CR-12 player enters landscape and restores portrait on exit',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<MethodCall> calls = _recordSystemChrome(tester);
    final CatalogueEntry entry = MockCatalogue.entryFor('last-cartographer')!;

    await tester.pumpWidget(testApp(_PlayerHost(entry: entry), settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-player'));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('trailer-screen')), findsOneWidget);
    expect(find.byType(FullscreenLandscape), findsOneWidget);
    expect(_hasOrientations(calls, 'landscape'), isTrue);
    expect(
      calls.any(
        (MethodCall call) =>
            call.method == 'SystemChrome.setEnabledSystemUIMode' &&
            call.arguments == 'SystemUiMode.immersiveSticky',
      ),
      isTrue,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('trailer-screen')), findsNothing);
    expect(_hasOrientations(calls, 'portrait'), isTrue);
    expect(
      calls.any(
        (MethodCall call) =>
            call.method == 'SystemChrome.setEnabledSystemUIMode' &&
            call.arguments == 'SystemUiMode.edgeToEdge',
      ),
      isTrue,
    );
  });

  testWidgets('CR-12 both readers open portrait and restore portrait on exit',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<MethodCall> calls = _recordSystemChrome(tester);

    final CatalogueEntry manga = MockCatalogue.entryFor('ink-and-iron')!;
    await tester.pumpWidget(testApp(MangaReaderScreen(entry: manga), settings));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('manga-reader')), findsOneWidget);
    expect(find.byType(FullscreenLandscape), findsOneWidget);
    expect(_hasOrientations(calls, 'portrait'), isTrue);
    expect(_hasOrientations(calls, 'landscape'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(_hasOrientations(calls, 'portrait'), isTrue);

    calls.clear();
    final CatalogueEntry novel = MockCatalogue.entryFor('ashes-of-aether')!;
    await tester.pumpWidget(testApp(NovelReaderScreen(entry: novel), settings));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('novel-reader')), findsOneWidget);
    expect(find.byType(FullscreenLandscape), findsOneWidget);
    expect(_hasOrientations(calls, 'portrait'), isTrue);
    expect(_hasOrientations(calls, 'landscape'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(_hasOrientations(calls, 'portrait'), isTrue);
  });

  testWidgets('CR-12 reader rotation modes switch the device axis',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<MethodCall> calls = _recordSystemChrome(tester);
    settings.setPrefString('reader.manga.orientation', 'Landscape');
    settings.setPrefString('reader.novel.orientation', 'Landscape');

    final CatalogueEntry manga = MockCatalogue.entryFor('ink-and-iron')!;
    await tester.pumpWidget(testApp(MangaReaderScreen(entry: manga), settings));
    await tester.pumpAndSettle();
    expect(_hasOrientations(calls, 'landscape'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    calls.clear();

    final CatalogueEntry novel = MockCatalogue.entryFor('ashes-of-aether')!;
    await tester.pumpWidget(testApp(NovelReaderScreen(entry: novel), settings));
    await tester.pumpAndSettle();
    expect(_hasOrientations(calls, 'landscape'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(_hasOrientations(calls, 'portrait'), isTrue);
  });

  testWidgets('CR-12 readers keep safe areas in landscape without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(2532, 1170);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(left: 132, right: 132);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final AppSettingsController settings = await testSettings();
    _recordSystemChrome(tester);

    final CatalogueEntry manga = MockCatalogue.entryFor('ink-and-iron')!;
    await tester.pumpWidget(testApp(MangaReaderScreen(entry: manga), settings));
    await tester.pumpAndSettle();
    expect(find.byType(SafeArea), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    final CatalogueEntry novel = MockCatalogue.entryFor('ashes-of-aether')!;
    await tester.pumpWidget(testApp(NovelReaderScreen(entry: novel), settings));
    await tester.pumpAndSettle();
    expect(find.byType(SafeArea), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

List<MethodCall> _recordSystemChrome(WidgetTester tester) {
  final List<MethodCall> calls = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      calls.add(call);
      return null;
    },
  );
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });
  return calls;
}

bool _hasOrientations(List<MethodCall> calls, String direction) {
  return calls.any((MethodCall call) {
    if (call.method != 'SystemChrome.setPreferredOrientations') return false;
    final Object? arguments = call.arguments;
    if (arguments is! List) return false;
    final bool hasDirection = arguments.any(
      (Object? value) => '$value'.contains(direction),
    );
    if (!hasDirection) return false;
    if (direction == 'landscape') {
      return arguments.any(
            (Object? value) => '$value'.contains('landscapeLeft'),
          ) &&
          arguments.any(
            (Object? value) => '$value'.contains('landscapeRight'),
          );
    }
    return arguments.any(
      (Object? value) => '$value'.contains('portraitUp'),
    );
  });
}

class _PlayerHost extends StatelessWidget {
  const _PlayerHost({required this.entry});

  final CatalogueEntry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TrailerScreen(entry: entry),
              ),
            );
          },
          child: const Text('open-player'),
        ),
      ),
    );
  }
}
