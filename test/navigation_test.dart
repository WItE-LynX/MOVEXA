import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/settings/app_settings.dart';

import 'test_harness.dart';

Future<void> _bootToProfileGate(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  await tester.pumpWidget(MovexaApp(settings: settings));
  await tester.pump();
  expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pumpAndSettle();
}

Future<void> _bootToShell(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  settings.selectProfile();
  await _bootToProfileGate(tester, settings);
}

void main() {
  testWidgets('splash gates into the local profile and the five-tab shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToProfileGate(tester, settings);

    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await tester.pumpAndSettle();
    expect(settings.profileSelected, isTrue);

    for (final String id in <String>[
      'home',
      'search',
      'myList',
      'profile',
      'settings',
    ]) {
      expect(
        find.byKey(ValueKey<String>('dock-$id')),
        findsOneWidget,
        reason: id,
      );
    }
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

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
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('S05'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('all five dock tabs stay fixed and Profile hosts S37',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    for (final String id in <String>[
      'home',
      'search',
      'myList',
      'profile',
      'settings',
    ]) {
      expect(
        find.byKey(ValueKey<String>('dock-$id')),
        findsOneWidget,
        reason: id,
      );
    }

    await tester.tap(find.byKey(const ValueKey<String>('dock-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('dock-settings')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('settings-search')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('dock-settings')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
