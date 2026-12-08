import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/fullscreen_landscape.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/reader/manga_reader_screen.dart';
import 'package:movexa/features/reader/novel_reader_screen.dart';
import 'package:movexa/features/settings/reader_settings_screen.dart';

import 'test_harness.dart';

void main() {
  const Key readerScroll = ValueKey<String>('settings-page-Reader settings');

  testWidgets('reader settings expose the Zangetsu manga controls',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const ReaderSettingsScreen(), settings));
    await tester.pumpAndSettle();

    for (final String key in <String>[
      'reader-manga-filter',
      'reader-manga-double-page',
      'reader-manga-crop',
      'reader-manga-fullscreen',
      'reader-manga-double-tap',
    ]) {
      await scrollUntilFound(
        tester,
        find.byKey(ValueKey<String>(key)),
        readerScroll,
        maxSteps: 40,
      );
    }

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('reader-manga-filter')),
      readerScroll,
      maxSteps: 40,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('reader-manga-filter')),
        matching: find.text('Sepia'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('reader.manga.colourFilter', 'None'),
      'Sepia',
    );

    await tester.tap(find.byKey(const ValueKey<String>('reader-manga-crop')));
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('reader.manga.cropBorders', false), isTrue);

    await tester
        .tap(find.byKey(const ValueKey<String>('reader-manga-double-page')));
    await tester.pumpAndSettle();
    expect(
      settings.getPref<bool>('reader.manga.doublePageLandscape', false),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reader settings expose the Zangetsu novel controls',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const ReaderSettingsScreen(), settings));
    await tester.pumpAndSettle();

    for (final String key in <String>[
      'reader-novel-font',
      'reader-novel-direction',
      'reader-novel-page-turn',
      'reader-novel-fullscreen',
    ]) {
      await scrollUntilFound(
        tester,
        find.byKey(ValueKey<String>(key)),
        readerScroll,
        maxSteps: 60,
      );
    }

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('reader-novel-direction')),
      readerScroll,
      maxSteps: 60,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('reader-novel-direction')),
        matching: find.text('Right to left'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('reader.novel.textDirection', 'Auto'),
      'Right to left',
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('reader-novel-page-turn')),
    );
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('reader.novel.pageTurn', true), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('manga spread, colour filter and theme reach the page view',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(2532, 1170);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppSettingsController settings = await testSettings();
    settings.setMangaDirection(MangaDirection.leftToRight);
    settings.setPrefBool('reader.manga.doublePageLandscape', true);
    settings.setPrefString('reader.manga.colourFilter', 'Sepia');
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('1–2 / 10'), findsWidgets);
    expect(find.byType(ColorFiltered), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('novel text direction applies to body paragraphs',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setPrefString('reader.novel.scrollMode', 'Paged');
    settings.setPrefString('reader.novel.textDirection', 'Right to left');
    final CatalogueEntry entry = MockCatalogue.entryFor('ashes-of-aether')!;

    await tester.pumpWidget(
      testApp(NovelReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    final Finder paragraph =
        find.textContaining('The train left the coast').first;
    expect(paragraph, findsOneWidget);
    expect(tester.widget<Text>(paragraph).textDirection, TextDirection.rtl);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reader fullscreen off keeps edge-to-edge chrome',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<MethodCall> calls = _recordSystemChrome(tester);

    await tester.pumpWidget(
      testApp(
        const FullscreenLandscape(
          mode: 'Portrait',
          fullscreen: false,
          child: SizedBox.shrink(),
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      calls.any(
        (MethodCall call) =>
            call.method == 'SystemChrome.setEnabledSystemUIMode' &&
            call.arguments == 'SystemUiMode.edgeToEdge',
      ),
      isTrue,
    );
    expect(
      calls.any(
        (MethodCall call) =>
            call.method == 'SystemChrome.setEnabledSystemUIMode' &&
            call.arguments == 'SystemUiMode.immersiveSticky',
      ),
      isFalse,
    );

    await tester.pumpWidget(const SizedBox.shrink());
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
