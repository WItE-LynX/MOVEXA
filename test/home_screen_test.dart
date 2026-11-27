import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/state_views.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';

import 'test_harness.dart';

class _FlakyHomeRepository extends MockHomeRepository {
  _FlakyHomeRepository() : super(delay: Duration.zero);

  int calls = 0;

  @override
  Future<HomeFeed> load(ContentMode mode) async {
    calls++;
    if (calls == 1) {
      throw StateError('first load fails');
    }
    return super.load(mode);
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

void main() {
  const Key homeScroll = ValueKey<String>('home-scroll');

  testWidgets('Home renders hero, quick actions and catalogue rows',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );
    expect(find.text('SECTIONS'), findsNothing);
    expect(find.byKey(const ValueKey<String>('home-watch-list')), findsOneWidget);
    expect(find.text('Astra Vale'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Astra Vale')), findsWidgets);

    await scrollUntilFound(tester, find.text('Streaming services'), homeScroll);
    expect(find.text('Streaming services'), findsOneWidget);

    await scrollUntilFound(tester, find.text('Continue Watching'), homeScroll);
    expect(find.text('Continue Watching'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Trending Now'), homeScroll);
    expect(find.text('Trending Now'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Popular This Week'), homeScroll);
    expect(find.text('Popular This Week'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Recently Released'), homeScroll);
    expect(find.text('Recently Released'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Top Rated'), homeScroll);
    expect(find.text('Top Rated'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('drawer sections switch the local catalogue', (WidgetTester tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const ValueKey<String>('home-logo')));
    await tester.pumpAndSettle();
    expect(find.text('SECTIONS'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey<String>('drawer-movieTv')));
    await tester.pumpAndSettle();
    expect(find.text('The Last Cartographer'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('home-logo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('drawer-manga')));
    await tester.pumpAndSettle();
    expect(find.text('Ink & Iron'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('home-logo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('drawer-songs')));
    await tester.pumpAndSettle();
    expect(find.textContaining('later phase'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('Watch List sits below the hero and See All opens S08',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    final Finder watchList =
        find.byKey(const ValueKey<String>('home-watch-list'));
    expect(watchList, findsOneWidget);
    expect(
      find.descendant(of: watchList, matching: find.text('Watch List')),
      findsOneWidget,
    );
    await tester.ensureVisible(watchList);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: watchList, matching: find.text('See All')),
    );
    await tester.pumpAndSettle();
    expect(find.text('S08'), findsOneWidget);

    await _dispose(tester);
  });

  testWidgets('D17 media info sheet opens from the hero', (WidgetTester tester) async {
    await _pumpHome(tester);

    await tester.tap(find.text('Info'));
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

    await tester.tap(find.byTooltip('Add to My List').first);
    await tester.pumpAndSettle();
    expect(find.text('List status'), findsOneWidget);
    expect(find.text('Watching'), findsOneWidget);

    await tester.tap(find.text('Watching'));
    await tester.pumpAndSettle();
    expect(find.textContaining('My List · Astra Vale · Watching'), findsOneWidget);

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

  testWidgets('Home error state retries and recovers', (WidgetTester tester) async {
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
    settings.toggleHomeRowHidden('popular');
    settings.setShowPosterTitle(false);
    settings.setShowPosterRating(false);
    await _pumpHome(tester, settings: settings);

    expect(find.text('Astra Vale'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Continue Watching'), homeScroll);
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('Popular This Week'), findsNothing);

    await _dispose(tester);
  });
}
