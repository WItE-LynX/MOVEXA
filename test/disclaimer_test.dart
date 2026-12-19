import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/disclaimer.dart';
import 'package:movexa/features/settings/contributors_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/sources/ecosystem_sources_screen.dart';

import 'test_harness.dart';

void main() {
  test('disclaimer states MOVEXA is only a tracking and management tool', () {
    expect(kMovexaDisclaimer, contains('tracking and management tool only'));
    expect(
      kMovexaDisclaimer,
      contains(
        'does not host, provide, distribute, or maintain streaming content '
        'or extensions',
      ),
    );
    expect(kMovexaDisclaimer, contains('responsible for them, not MOVEXA'));
  });

  testWidgets('About shows the disclaimer', (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.text('About'),
      const ValueKey<String>('settings-scroll'),
    );
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('about-scroll')),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('about-disclaimer')),
      240,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey<String>('about-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('about-disclaimer')),
      findsOneWidget,
    );
    expect(find.text(kMovexaDisclaimer), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'First add-repository dialog shows the disclaimer and marks it '
      'seen', (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const EcosystemSourcesScreen(ecosystemId: 'mihon'), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('source-repo-disclaimer')),
      findsOneWidget,
    );
    expect(find.text(kMovexaDisclaimer), findsOneWidget);
    expect(settings.getPref<bool>('sources.repoDisclaimerSeen', false), isTrue);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Reopening in the same session no longer shows the note.
    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('source-repo-disclaimer')),
      findsNothing,
    );
    expect(find.text(kMovexaDisclaimer), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Add-repository dialog hides the disclaimer when it was already '
      'seen', (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings(
      <String, Object>{'settings_prefs.sources.repoDisclaimerSeen': true},
    );
    await tester.pumpWidget(
      testApp(const EcosystemSourcesScreen(ecosystemId: 'mihon'), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('source-repo-url')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('source-repo-disclaimer')),
      findsNothing,
    );
    expect(find.text(kMovexaDisclaimer), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Contributors keeps only the real third-party notices',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ContributorsScreen(), settings));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Open-source packages'),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Open-source packages'), findsOneWidget);
    expect(find.text('Lucide icons'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
