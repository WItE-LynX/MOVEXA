import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/startup/boot_error_screen.dart';
import 'package:movexa/features/startup/splash_screen.dart';

import 'test_harness.dart';

void main() {
  testWidgets('splash shows the placeholder lockup and loader',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(seconds: 30)), settings),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
    expect(find.text('MOVEXA'), findsOneWidget);
    expect(
      find.text('Your Gateway to Endless Fantasies'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('splash-loader')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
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
    await tester.pumpAndSettle();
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
