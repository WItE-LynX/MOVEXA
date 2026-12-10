import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';

import 'test_harness.dart';

void main() {
  testWidgets('back shows the exit popup and a second back dismisses it',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const RootShell(), settings));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('exit-confirm-popup')),
      findsOneWidget,
    );
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('exit-confirm-snack')),
      findsNothing,
    );

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('exit-confirm-popup')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the exit popup clears itself after two seconds',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const RootShell(), settings));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('exit-confirm-popup')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('exit-confirm-popup')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
