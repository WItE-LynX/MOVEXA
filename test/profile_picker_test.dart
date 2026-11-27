import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('S37 selects the local profile and enters the shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Kids Mode'), findsOneWidget);
    expect(find.text('Add profile'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await tester.pumpAndSettle();
    expect(settings.profileSelected, isTrue);
    expect(find.byType(RootShell), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 gates stay informational', (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kids Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Kids Mode is a placeholder'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('profile-add')),
      const ValueKey<String>('profile-picker-scroll'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('profile-add')));
    await tester.pumpAndSettle();
    expect(find.text('Profile limit reached'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(settings.profileSelected, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
