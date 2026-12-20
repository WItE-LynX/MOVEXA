import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/diagnostics/frame_timing_recorder.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/reader/manga_reader_screen.dart';
import 'package:movexa/features/reader/novel_reader_screen.dart';

import 'test_harness.dart';

void main() {
  group('F4 frame timing', () {
    test('summary reports p50/p90/p99 and jank against the budget', () {
      final FrameTimingSamples samples = FrameTimingSamples();
      for (int index = 1; index <= 100; index++) {
        samples.add(
          buildMs: index.toDouble(),
          rasterMs: index / 2,
          totalMs: index.toDouble(),
        );
      }

      final FrameTimingSummary summary = samples.summary(16);
      expect(summary.frames, 100);
      expect(summary.buildP50, 51);
      expect(summary.buildP90, 90);
      expect(summary.buildP99, 99);
      expect(summary.rasterP50, 25.5);
      expect(summary.jankyPercent, 84);
      expect(summary.worstMs, 100);

      samples.clear();
      expect(samples.length, 0);
      expect(samples.summary(16).frames, 0);
    });

    test('recorder is inactive outside a profile build', () {
      expect(FrameTimingRecorder.instance.isRunning, isFalse);
      FrameTimingRecorder.instance.start();
      expect(FrameTimingRecorder.instance.isRunning, isFalse);
    });
  });

  group('F2/F3 reader chrome', () {
    testWidgets('manga page view fills the immersive reader surface',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final AppSettingsController settings = await testSettings();
      settings.setMangaDirection(MangaDirection.vertical);
      final CatalogueEntry manga = MockCatalogue.entryFor('ink-and-iron')!;
      await tester.pumpWidget(
        testApp(MangaReaderScreen(entry: manga), settings),
      );
      await tester.pumpAndSettle();

      final Finder topBar =
          find.byKey(const ValueKey<String>('manga-top-chrome'));
      final Finder pages = find.byKey(const ValueKey<String>('manga-pages'));
      expect(topBar, findsOneWidget);
      expect(pages, findsOneWidget);
      expect(tester.getSize(topBar).height, AppSizes.readerTopBarHeight);
      expect(tester.getTopLeft(pages).dy, 0);
      expect(tester.getSize(pages), const Size(1600, 720));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('novel scroll reserves the fixed bottom control bar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final AppSettingsController settings = await testSettings();
      final CatalogueEntry novel = MockCatalogue.entryFor('ashes-of-aether')!;
      await tester.pumpWidget(
        testApp(NovelReaderScreen(entry: novel), settings),
      );
      await tester.pumpAndSettle();

      final Finder bottom =
          find.byKey(const ValueKey<String>('novel-bottom-chrome'));
      final Finder scroll = find.byKey(const ValueKey<String>('novel-scroll'));
      expect(bottom, findsOneWidget);
      expect(scroll, findsOneWidget);
      expect(tester.getSize(bottom).height, AppSizes.readerBottomBarHeight);
      final SingleChildScrollView view =
          tester.widget<SingleChildScrollView>(scroll);
      final EdgeInsets padding = view.padding! as EdgeInsets;
      expect(
        padding.bottom,
        greaterThanOrEqualTo(AppSizes.readerBottomBarHeight),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  });
}
