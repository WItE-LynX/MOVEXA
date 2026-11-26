import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/settings/app_settings.dart';

import 'test_harness.dart';

void main() {
  testWidgets('root shell switches between the four default dock tabs',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(MovexaApp(settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('MOVEXA'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-search')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-myList')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-settings')), findsOneWidget);
    expect(find.bySemanticsLabel('Home'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('dock-settings')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('settings-search')),
      findsOneWidget,
    );
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await scrollUntilFound(
      tester,
      find.text('ACCENT COLOUR'),
      const ValueKey<String>('settings-page-Appearance'),
    );
    expect(find.text('ACCENT COLOUR'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('dock-search')));
    await tester.pumpAndSettle();
    expect(find.text('S05'), findsOneWidget);
    expect(find.text('Coming in a later phase'), findsOneWidget);

    await tester.tap(find.text('S29 · Title detail'));
    await tester.pumpAndSettle();
    expect(find.text('S29'), findsOneWidget);
    expect(find.text('Coming in a later phase'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('S05'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await tester.pumpAndSettle();
    expect(find.text('MOVEXA'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('hidden dock tabs are removed and the shell recovers',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(MovexaApp(settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    settings.toggleDockHidden('search');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('dock-search')), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-settings')), findsOneWidget);

    settings.toggleDockHidden('settings');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('dock-settings')), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
