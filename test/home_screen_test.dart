import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/state_views.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';

import 'test_harness.dart';

class _FlakyHomeRepository extends MockHomeRepository {
  _FlakyHomeRepository() : super(delay: Duration.zero);

  int calls = 0;

  @override
  Future<HomeFeed> load(ContentMode mode, {bool kidsMode = false}) async {
    calls++;
    if (calls == 1) {
      throw StateError('first load fails');
    }
    return super.load(mode, kidsMode: kidsMode);
  }
}

Future<AppSettingsController> _pumpHome(
  WidgetTester tester, {
  MockHomeRepository repository = const MockHomeRepository(
    delay: Duration.zero,
  ),
  AppSettingsController? settings,
}) async {
  usePhoneSize(tester);
  final AppSettingsController controller = settings ?? await testSettings();
  await tester.pumpWidget(
    testApp(HomeScreen(repository: repository), controller),
  );
  await tester.pumpAndSettle();
  return controller;
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// CR-28: Continue is built from real local progress, not a fake feed row.
void _seedContinue(AppSettingsController settings) {
  final String id = MockCatalogue.forType(ContentType.movieTv).first.id;
  settings.recordProgress(
    titleId: id,
    contentType: ContentType.movieTv,
    unit: 'Episode 2',
    percent: 0.42,
  );
}

void main() {
  const Key homeScroll = ValueKey<String>('home-scroll');

  testWidgets('Home renders the reference top bar, hero and rails',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings();
    _seedContinue(settings);
    await _pumpHome(tester, settings: settings);

    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('top-download')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('top-notifications')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('top-search')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home-watch-list')), findsNothing);
    expect(find.text('Watch List'), findsNothing);
    expect(find.text('Streaming services'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('see-all-streaming')),
      findsOneWidget,
    );

    expect(find.text('The Last Cartographer'), findsWidgets);
    expect(find.text('View Details'), findsWidgets);
    final Finder heroPill =
        find.byKey(const ValueKey<String>('hero-view-details'));
    expect(heroPill, findsOneWidget);
    // The pill hugs its label instead of stretching across the hero (the old
    // full-width pill was 744 in the 800 px test surface; Ahem glyphs make the
    // hugged label ~214 here, against ~116 with Inter on a real device). The
    // harness emulates a 390 dp phone, so the hero's centre is 195.
    expect(tester.getSize(heroPill).width, lessThan(300));
    expect(tester.getCenter(heroPill).dx, closeTo(195, 1));
    expect(
        find.byKey(const ValueKey<String>('quick-schedule')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('quick-genres')), findsOneWidget);
    expect(find.text('Schedule & lists'), findsOneWidget);
    expect(find.text('Genres'), findsOneWidget);

    await scrollUntilFound(tester, find.text('Continue Watching'), homeScroll);
    expect(find.text('Continue Watching'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Recently Released'), homeScroll);
    expect(find.text('Recently Released'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Airing Now'), homeScroll);
    expect(find.text('Airing Now'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Trending Now'), homeScroll);
    expect(find.text('Trending Now'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Top Rated'), homeScroll);
    expect(find.text('Top Rated'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('section switcher changes the local catalogue',
      (WidgetTester tester) async {
    await _pumpHome(tester);
    final HomeScreenState state =
        tester.state<HomeScreenState>(find.byType(HomeScreen));

    state.openSwitcher();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('section-switcher')),
      findsOneWidget,
    );
    for (final String id in <String>[
      'anime',
      'movieTv',
      'manga',
      'novel',
    ]) {
      expect(
        find.byKey(ValueKey<String>('section-$id')),
        findsOneWidget,
        reason: id,
      );
    }
    expect(
      find.byKey(const ValueKey<String>('section-songs')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('section-visuals')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('section-movieTv')));
    await tester.pumpAndSettle();
    expect(find.text('The Last Cartographer'), findsWidgets);

    state.openSwitcher();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('section-manga')));
    await tester.pumpAndSettle();
    expect(find.text('Ink & Iron'), findsWidgets);

    state.openSwitcher();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('section-novel')));
    await tester.pumpAndSettle();
    expect(find.text('Ashes of Aether'), findsWidgets);

    await _dispose(tester);
  });

  testWidgets('Continue Watching See All opens S08',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings();
    _seedContinue(settings);
    await _pumpHome(tester, settings: settings);
    await scrollUntilFound(tester, find.text('Continue Watching'), homeScroll);

    await tester.tap(find.byKey(const ValueKey<String>('see-all-continue')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('history-screen')),
      findsOneWidget,
    );

    await _dispose(tester);
  });

  testWidgets('poster rail See All opens S11', (WidgetTester tester) async {
    await _pumpHome(tester);
    await scrollUntilFound(tester, find.text('Recently Released'), homeScroll);

    await tester.tap(
      find.byKey(const ValueKey<String>('see-all-recentlyReleased')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('see-all-screen')),
      findsOneWidget,
    );
    expect(find.text('Recently Released'), findsWidgets);

    await _dispose(tester);
  });

  testWidgets('D17 media info sheet opens from the hero',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    await tester.longPress(find.byKey(const ValueKey<String>('hero-page-0')));
    await tester.pumpAndSettle();
    expect(find.text('Media info'), findsOneWidget);
    expect(find.textContaining('Fictional local metadata'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Media info'), findsNothing);

    await _dispose(tester);
  });

  testWidgets('D18 list status sheet updates the local list',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    await tester.longPress(find.byKey(const ValueKey<String>('hero-page-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not in My List'));
    await tester.pumpAndSettle();
    expect(find.text('Save to list'), findsOneWidget);
    expect(find.text('Watching'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('save-list-watching')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('save-list-confirm')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.textContaining('My List updated'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('Home shows loading skeletons before the feed resolves',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        const HomeScreen(
          repository: MockHomeRepository(delay: Duration(seconds: 1)),
        ),
        settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonBox), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await scrollUntilFound(tester, find.text('Trending Now'), homeScroll);
    expect(find.text('Trending Now'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('Home empty state is explicit', (WidgetTester tester) async {
    await _pumpHome(
      tester,
      repository: const MockHomeRepository(
        scenario: HomeScenario.empty,
        delay: Duration.zero,
      ),
    );
    expect(find.text('Nothing to watch yet'), findsOneWidget);
    expect(find.text('Refresh'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('Home error state retries and recovers',
      (WidgetTester tester) async {
    final _FlakyHomeRepository repository = _FlakyHomeRepository();
    await _pumpHome(tester, repository: repository);
    expect(find.text('Home didn’t load'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(repository.calls, 1);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Home didn’t load'), findsNothing);
    await scrollUntilFound(tester, find.text('Trending Now'), homeScroll);
    expect(find.text('Trending Now'), findsOneWidget);
    expect(repository.calls, 2);

    await _dispose(tester);
  });

  testWidgets('Home respects hidden rows and poster label settings',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings();
    _seedContinue(settings);
    settings.toggleHomeRowHidden('popular');
    settings.setShowPosterTitle(false);
    settings.setShowPosterRating(false);
    await _pumpHome(tester, settings: settings);

    expect(find.text('The Last Cartographer'), findsWidgets);
    await scrollUntilFound(tester, find.text('Continue Watching'), homeScroll);
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('Popular This Week'), findsNothing);

    await _dispose(tester);
  });
}
