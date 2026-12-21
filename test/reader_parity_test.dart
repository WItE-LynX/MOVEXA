import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/fullscreen_landscape.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/reader/manga_reader_screen.dart';
import 'package:movexa/features/reader/novel_reader_screen.dart';
import 'package:movexa/features/settings/reader_settings_screen.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/mihon_host.dart' show SourcePage;
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_host.dart';
import 'package:movexa/features/sources/source_models.dart';

import 'test_harness.dart';

void main() {
  const Key readerScroll = ValueKey<String>('settings-page-Reader settings');

  testWidgets('reader settings expose the manga controls',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const ReaderSettingsScreen(), settings));
    await tester.pumpAndSettle();

    for (final String key in <String>[
      'reader-manga-ai-enhance',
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

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('reader-manga-ai-enhance')),
      readerScroll,
      maxSteps: 40,
    );
    await tester
        .tap(find.byKey(const ValueKey<String>('reader-manga-ai-enhance')));
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('reader.manga.aiEnhance', false), isTrue);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('reader-manga-crop')),
      readerScroll,
      maxSteps: 40,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('reader-manga-crop')),
    );
    await pumpFrames(tester);
    await tester.tap(find.byKey(const ValueKey<String>('reader-manga-crop')));
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('reader.manga.cropBorders', false), isTrue);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('reader-manga-double-page')),
      readerScroll,
      maxSteps: 40,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('reader-manga-double-page')),
    );
    await pumpFrames(tester);
    await tester
        .tap(find.byKey(const ValueKey<String>('reader-manga-double-page')));
    await tester.pumpAndSettle();
    expect(
      settings.getPref<bool>('reader.manga.doublePageLandscape', false),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reader settings expose the novel controls',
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

  test('TachiyomiSY rotation labels map to device orientations', () {
    expect(
      FullscreenLandscape.orientationsFor('Default'),
      FullscreenLandscape.portraitOrientations,
    );
    expect(
      FullscreenLandscape.orientationsFor('Portrait'),
      FullscreenLandscape.sensorPortraitOrientations,
    );
    expect(
      FullscreenLandscape.orientationsFor('Locked portrait'),
      FullscreenLandscape.portraitOrientations,
    );
    expect(
      FullscreenLandscape.orientationsFor('Reverse portrait'),
      const <DeviceOrientation>[DeviceOrientation.portraitDown],
    );
    expect(
      FullscreenLandscape.orientationsFor('Landscape'),
      FullscreenLandscape.landscapeOrientations,
    );
    expect(
      FullscreenLandscape.orientationsFor('Locked landscape'),
      const <DeviceOrientation>[DeviceOrientation.landscapeLeft],
    );
    expect(
      FullscreenLandscape.orientationsFor('Free'),
      FullscreenLandscape.allOrientations,
    );
    expect(FullscreenLandscape.orientationsFor('System'), isEmpty);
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

  testWidgets('manga reader uses the TachiyomiSY chrome and 3-tab sheet',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('manga-top-chrome')),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey<String>('manga-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('manga-bottom-chrome')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('manga-page-slider')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('manga-chapters')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('manga-crop')), findsOneWidget);

    // The chapters toolbar button opens the chapter picker.
    await tester.tap(find.byKey(const ValueKey<String>('manga-chapters')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('reader-chapter-list')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('reader-chapter-3')));
    await tester.pumpAndSettle();
    expect(find.text('Chapter 3 · The lantern hour'), findsOneWidget);

    // The gear opens the three-tab TachiyomiSY sheet.
    await tester.tap(find.byKey(const ValueKey<String>('manga-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('reader-sheet')), findsOneWidget);
    for (final String tab in <String>['reading', 'general', 'filter']) {
      expect(
        find.byKey(ValueKey<String>('reader-sheet-tab-$tab')),
        findsOneWidget,
      );
    }

    await tester.tap(
      find.byKey(const ValueKey<String>('reader-sheet-tab-reading')),
    );
    await tester.pumpAndSettle();
    final Finder longStrip = find.descendant(
      of: find.byKey(const ValueKey<String>('reader-sheet-manga-mode')),
      matching: find.text('Long strip'),
    );
    await tester.ensureVisible(longStrip);
    await tester.tap(longStrip);
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>(
        'reader.manga.series.${entry.id}.mode',
        'Default',
      ),
      'longStrip',
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('reader-sheet-tab-general')),
    );
    await tester.pumpAndSettle();
    final Finder white = find.descendant(
      of: find.byKey(const ValueKey<String>('reader-sheet-manga-background')),
      matching: find.text('White'),
    );
    await tester.ensureVisible(white);
    await tester.tap(white);
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('reader.manga.background', 'Black'),
      'White',
    );

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('manga reader defaults to long strip and turns pages',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(settings.mangaDirection, MangaDirection.longStrip);
    expect(
      find.byKey(const ValueKey<String>('manga-long-strip')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('manga-pages')), findsNothing);

    final Finder scrollable = find.descendant(
      of: find.byKey(const ValueKey<String>('manga-long-strip')),
      matching: find.byType(Scrollable),
    );
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);

    // Next-page tap zone lands on the top of page 2 using its measured height.
    await tester.tapAt(const Offset(370, 420));
    await tester.pumpAndSettle();
    final double contentWidth = 390 * (1 - 0.06);
    final double pageHeight = contentWidth * 1.5;
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(pageHeight, 1.0),
    );
    expect(settings.progressEntries.first.page, 1);

    await tester.tapAt(const Offset(20, 420));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(0, 1.0),
    );
    expect(settings.progressEntries.first.page, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('manga long strip opens at the saved page top',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry, initialPage: 4), settings),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('manga-long-strip')),
      findsOneWidget,
    );
    final Finder scrollable = find.descendant(
      of: find.byKey(const ValueKey<String>('manga-long-strip')),
      matching: find.byType(Scrollable),
    );
    final double contentWidth = 390 * (1 - 0.06);
    final double pageHeight = contentWidth * 1.5;
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(pageHeight * 4, 1.0),
    );
    expect(settings.progressEntries.first.page, 4);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('manga long strip with gaps renders as a continuous list',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setMangaDirection(MangaDirection.longStripGaps);
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('manga-long-strip')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('manga-pages')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('novel reader uses the shared TachiyomiSY chrome and sheet',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ashes-of-aether')!;

    await tester.pumpWidget(
      testApp(NovelReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('novel-top-chrome')),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey<String>('novel-settings')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('novel-bottom-chrome')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('novel-page-slider')),
        findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('novel-chapters')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('reader-chapter-list')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('reader-chapter-4')));
    await tester.pumpAndSettle();
    expect(find.text('Chapter 4 · Novel'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('novel-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('reader-sheet')), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('reader-sheet-tab-reading')),
    );
    await tester.pumpAndSettle();
    final Finder serif = find.descendant(
      of: find.byKey(const ValueKey<String>('reader-sheet-novel-font')),
      matching: find.text('Serif'),
    );
    await tester.ensureVisible(serif);
    await tester.tap(serif);
    await tester.pumpAndSettle();
    expect(settings.getPref<String>('reader.novel.font', 'System'), 'Serif');

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('manga reader sheet exposes the AI 4K enhancer toggle',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('manga-settings')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('reader-sheet-tab-general')),
    );
    await tester.pumpAndSettle();

    final Finder row = find.byKey(
      const ValueKey<String>('reader-sheet-manga-ai-enhance'),
    );
    await scrollUntilFound(
      tester,
      row,
      const ValueKey<String>('reader-sheet-scroll'),
      maxSteps: 30,
    );
    expect(find.text('AI 4K image enhancer'), findsOneWidget);
    expect(settings.getPref<bool>('reader.manga.aiEnhance', false), isFalse);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('reader.manga.aiEnhance', false), isTrue);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('source long strip appends the next chapter while scrolling',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final Map<String, int> calls = <String, int>{};
    SourceHost.debugPagesLoader = ({
      required String provider,
      required String data,
    }) async {
      calls[data] = (calls[data] ?? 0) + 1;
      return <SourcePage>[
        SourcePage(index: 0, url: 'https://example.test/$data-1.jpg'),
        SourcePage(index: 1, url: 'https://example.test/$data-2.jpg'),
      ];
    };
    addTearDown(() => SourceHost.debugPagesLoader = null);

    const SourceEntry source = SourceEntry(
      id: 'fixture-manga',
      name: 'Fixture Manga',
      language: 'en',
      version: '1.0',
      repoId: 'fixture',
      kind: SourceKind.manga,
    );
    const ExtensionMedia media = ExtensionMedia(
      name: 'Fixture Manga',
      url: 'https://example.test/series',
      apiName: 'Fixture Manga',
      episodes: <ExtensionEpisode>[
        ExtensionEpisode(name: 'Chapter 1', data: 'ch1', episode: 1),
        ExtensionEpisode(name: 'Chapter 2', data: 'ch2', episode: 2),
      ],
    );
    const SourceAutoMatch match = SourceAutoMatch(
      source: source,
      provider: 'fixture',
      result: ExtensionSearchResult(
        name: 'Fixture Manga',
        url: 'https://example.test/series',
        apiName: 'Fixture Manga',
      ),
      query: 'Fixture Manga',
      media: media,
    );
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;

    await tester.pumpWidget(
      testApp(
        MangaReaderScreen(entry: entry, sourceMatch: match),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    final Finder list = find.byKey(const ValueKey<String>('manga-long-strip'));
    expect(list, findsOneWidget);
    expect(calls['ch1'], 1);
    expect(calls['ch2'], 1);

    // Scrolling past the end of chapter 1 lands on chapter 2 in the same strip.
    await tester.drag(list, const Offset(0, -1300));
    await tester.pumpAndSettle();
    expect(find.text('Chapter 2'), findsWidgets);
    expect(settings.progressEntries.first.chapter, 2);
    expect(calls['ch2'], 1);

    // The last chapter ends with the latest-chapter card, not another loader.
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      find.text('You have reached the latest chapter.'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilledButton, 'Next chapter'),
      findsNothing,
    );
    expect(calls['ch1'], 1);
    expect(calls['ch2'], 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('novel scroll appends the next chapter without an end button',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ashes-of-aether')!;
    expect(entry.title.episodes, greaterThan(1));

    await tester.pumpWidget(
      testApp(NovelReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('novel-section-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('novel-section-2')),
      findsNothing,
    );

    final Finder scroll = find.byKey(const ValueKey<String>('novel-scroll'));
    await tester.drag(scroll, const Offset(0, -2000));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('novel-section-2')),
      findsOneWidget,
    );
    expect(find.text('CHAPTER 2'), findsOneWidget);
    expect(settings.progressEntries.first.chapter, 2);
    expect(find.textContaining('Next chapter'), findsNothing);
    expect(find.textContaining('Load next'), findsNothing);

    // The scroll keeps appending further chapters inline, one per hit.
    await tester.drag(scroll, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('novel-section-3')),
      findsOneWidget,
    );
    expect(settings.progressEntries.first.chapter, 3);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('novel paged mode advances to the next chapter inline',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setPrefString('reader.novel.scrollMode', 'Paged');
    final CatalogueEntry entry = MockCatalogue.entryFor('ashes-of-aether')!;

    await tester.pumpWidget(
      testApp(NovelReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();
    final Finder paged = find.byKey(const ValueKey<String>('novel-paged'));
    expect(paged, findsOneWidget);
    expect(find.text('CHAPTER 1'), findsOneWidget);

    // Seven paragraphs per chapter, three per page: three swipes reach the
    // trailing page, which loads chapter 2 inline instead of showing a button.
    await tester.drag(paged, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('novel-page-1')), findsOneWidget);
    await tester.drag(paged, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('novel-page-2')), findsOneWidget);
    expect(find.text('CHAPTER 2'), findsNothing);
    expect(find.textContaining('Next chapter'), findsNothing);

    await tester.drag(paged, const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(find.text('CHAPTER 2'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('novel-page-0')), findsOneWidget);
    expect(settings.progressEntries.first.chapter, 2);
    expect(find.textContaining('Next chapter'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('manga sample long strip appends the next chapter while scrolling',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;
    expect(entry.title.episodes, greaterThan(1));

    await tester.pumpWidget(
      testApp(MangaReaderScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();
    final Finder list = find.byKey(const ValueKey<String>('manga-long-strip'));
    expect(list, findsOneWidget);
    expect(settings.progressEntries.first.chapter, 1);

    // Scroll past the first chapter's pages into the inline next chapter.
    for (int i = 0; i < 4; i++) {
      await tester.drag(list, const Offset(0, -2000));
      await tester.pumpAndSettle();
    }
    expect(settings.progressEntries.first.chapter, 2);
    expect(find.textContaining('Next chapter'), findsNothing);
    expect(find.textContaining('Loading Chapter'), findsNothing);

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
