import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_library.dart';
import 'package:movexa/features/library/my_list_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('CR-21 My List keeps its data and adds the designed card chrome',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileAdultMode(true);
    settings.setContentType(ContentType.movieTv);

    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    expect(
      find.byKey(const ValueKey<String>('my-list-skeleton')),
      findsOneWidget,
    );
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('my-list-header')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('my-list-grid')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('my-list-saved-last-cartographer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('my-list-progress-midnight-transit')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-last-cartographer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsOneWidget,
    );
    expect(find.text('Watching'), findsWidgets);
  });

  testWidgets('CR-21 type and status chips slide their indicator',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    final Finder typeIndicator =
        find.byKey(const ValueKey<String>('my-list-type-indicator'));
    final Finder statusIndicator =
        find.byKey(const ValueKey<String>('my-list-status-indicator'));
    expect(typeIndicator, findsOneWidget);
    expect(statusIndicator, findsOneWidget);

    final double typeBefore = tester.getTopLeft(typeIndicator).dx;
    await tester.tap(find.byKey(const ValueKey<String>('type-chip-all')));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(typeIndicator).dx, lessThan(typeBefore));

    final double statusBefore = tester.getTopLeft(statusIndicator).dx;
    final Finder completed =
        find.byKey(const ValueKey<String>('my-list-status-completed'));
    await tester.ensureVisible(completed);
    await tester.pumpAndSettle();
    await tester.tap(completed);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(statusIndicator).dx, greaterThan(statusBefore));
    expect(
      find.byKey(const ValueKey<String>('my-list-last-cartographer')),
      findsOneWidget,
    );
  });

  testWidgets('CR-21 sort sheet is glass and still applies the sort',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('my-list-more')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('my-list-sort-sheet')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('glass-sheet')), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('my-list-sort-rating')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('my-list-sort-sheet')),
      findsNothing,
    );
  });

  testWidgets('CR-21 empty state is designed and still explains the filter',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    final Finder dropped =
        find.byKey(const ValueKey<String>('my-list-status-dropped'));
    await tester.ensureVisible(dropped);
    await tester.pumpAndSettle();
    await tester.tap(dropped);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('my-list-empty')), findsOneWidget);
    expect(find.text('Nothing dropped yet'), findsOneWidget);
    expect(
      find.text('Change the status chip or save another title.'),
      findsOneWidget,
    );
  });

  testWidgets('CR-21 reduce motion skips the skeleton and card entrance',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setContentType(ContentType.movieTv);
    settings.setReduceMotion(true);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('my-list-skeleton')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('my-list-grid')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('my-list-last-cartographer')),
      findsOneWidget,
    );
  });
}
