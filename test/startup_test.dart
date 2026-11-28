import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';
import 'package:movexa/features/startup/boot_error_screen.dart';
import 'package:movexa/features/startup/splash_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('launch shows the supplied X mark and the kit loader',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(seconds: 30)), settings),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('splash-logo')), findsOneWidget);
    expect(find.text('MOVEXA'), findsOneWidget);
    expect(
      find.text('Your Gateway to Endless Fantasies'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('splash-loader')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      find.textContaining('Placeholder lockup'),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-01 zooms the logo and routes to Who’s watching',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 1600)), settings),
    );
    await tester.pump();
    final Transform transform = tester.widget<Transform>(
      find.ancestor(
        of: find.byKey(const ValueKey<String>('splash-logo')),
        matching: find.byType(Transform),
      ).first,
    );
    expect(transform.transform.getMaxScaleOnAxis(), 1.0);

    await tester.pump(const Duration(milliseconds: 1000));
    final Transform zoomed = tester.widget<Transform>(
      find.ancestor(
        of: find.byKey(const ValueKey<String>('splash-logo')),
        matching: find.byType(Transform),
      ).first,
    );
    expect(zoomed.transform.getMaxScaleOnAxis(), greaterThan(1.05));

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
  });

  testWidgets('a selected profile skips Who’s watching',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.selectProfile();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 20)), settings),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(RootShell), findsOneWidget);
  });

  testWidgets('reduce motion keeps a plain fade',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setReduceMotion(true);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 600)), settings),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final Transform transform = tester.widget<Transform>(
      find.ancestor(
        of: find.byKey(const ValueKey<String>('splash-logo')),
        matching: find.byType(Transform),
      ).first,
    );
    expect(transform.transform.getMaxScaleOnAxis(), 1.0);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
  });

  testWidgets('the launch animation toggle turns the zoom off',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setLaunchAnimation(false);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 600)), settings),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final Transform transform = tester.widget<Transform>(
      find.ancestor(
        of: find.byKey(const ValueKey<String>('splash-logo')),
        matching: find.byType(Transform),
      ).first,
    );
    expect(transform.transform.getMaxScaleOnAxis(), 1.0);
  });

  testWidgets('boot failure shows the generic recovery screen without details',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        SplashScreen(
          hold: const Duration(milliseconds: 20),
          bootGate: () async => throw StateError('internal-host-secret'),
        ),
        settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('boot-error-screen')),
        findsOneWidget);
    expect(find.text('MOVEXA couldn’t start'), findsOneWidget);
    expect(find.textContaining('StateError'), findsNothing);
    expect(find.textContaining('internal-host-secret'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('boot-error-retry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('boot error keeps the optional reference non-PII',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const BootErrorScreen(reference: 'BOOT-42'), settings),
    );
    await tester.pumpAndSettle();
    expect(find.text('Reference BOOT-42'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
