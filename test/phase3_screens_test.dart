import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/catalogue/data/mock_library.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/discovery/search_screen.dart';
import 'package:movexa/features/library/my_list_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('Search is scoped by default and Universal groups four types',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setProfileAdultMode(true);
    await tester.pumpWidget(testApp(const SearchScreen(), settings));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('search-field')),
      'mystery',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsOneWidget,
    );
    expect(find.text('Anime'), findsNothing);
    expect(settings.contentType, ContentType.movieTv);

    await tester.tap(find.byKey(const ValueKey<String>('search-universal')));
    await tester.pumpAndSettle();

    expect(find.text('Anime'), findsOneWidget);
    expect(settings.contentType, ContentType.movieTv);

    // CR-38 gives every type at least 40 titles, so later groups sit below
    // the fold. Scroll each heading into view instead of assuming one drag.
    final Finder scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Movies & Series'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('Movies & Series'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Manga'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('Manga'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Novels'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('Novels'), findsOneWidget);
  });

  testWidgets('My List defaults to the active type and shows status labels',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileAdultMode(true);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('my-list-screen')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('poster-title-last-cartographer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-astra-vale')),
      findsNothing,
    );
    expect(find.text('Watching'), findsWidgets);
    expect(settings.libraryEntries.length, 8);

    await tester.tap(find.byKey(const ValueKey<String>('type-chip-all')));
    await tester.pumpAndSettle();
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('my-list-astra-vale')),
      const ValueKey<String>('my-list-grid'),
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-astra-vale')),
      findsOneWidget,
    );
  });

  testWidgets('Manga detail opens the local reader',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;
    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ink & Iron'), findsWidgets);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Chapters'), findsOneWidget);

    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('manga-long-strip')),
      findsOneWidget,
    );
    expect(settings.history.single.titleId, 'ink-and-iron');
    expect(settings.history.single.unit, 'Chapter 1 · page 1');
    expect(settings.progressEntries.single.titleId, 'ink-and-iron');
  });
}
