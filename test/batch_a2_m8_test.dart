import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/poster_badges.dart';
import 'package:movexa/core/ui/settings_widgets.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/settings/app_preferences_screen.dart';
import 'package:movexa/features/settings/privacy_centre_screen.dart';
import 'package:movexa/features/settings/streaming_services_screen.dart';

import 'test_harness.dart';

/// CR-46 look pass: controls that do not fit, destructive actions that must
/// confirm, cross-links that must work, and tap feedback that must be visible.
void main() {
  const Key prefsScroll = ValueKey<String>('app-preferences-scroll');

  testWidgets('startup choices use the shared picker, not a five-way segment',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppPreferencesScreen(), settings));
    await tester.pumpAndSettle();

    final Finder typeTile =
        find.byKey(const ValueKey<String>('app-startup-type'));
    expect(typeTile, findsOneWidget);
    expect(
      find.descendant(of: typeTile, matching: find.byType(SettingsSegmented)),
      findsNothing,
    );

    await tester.tap(typeTile);
    await tester.pumpAndSettle();
    expect(find.text('Default content type'), findsWidgets);
    await tester.tap(find.text('Anime').last);
    await tester.pumpAndSettle();
    expect(settings.getPref<String>('app.startupType', ''), 'Anime');
    expect(find.textContaining('Anime'), findsOneWidget);

    final Finder tabTile = find.byKey(const ValueKey<String>('app-start-tab'));
    await tester.tap(tabTile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sources').last);
    await tester.pumpAndSettle();
    expect(settings.getPref<String>('app.startTab', ''), 'Sources');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('startup picker fits a 360 dp phone without shrinking labels',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppPreferencesScreen(), settings));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('app-startup-type')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('app-start-tab')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('app-startup-type')),
        matching: find.byType(FittedBox),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('clear search history asks before deleting', (tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.addRecentSearch('dune');
    settings.addRecentSearch('solo');
    expect(settings.recentSearches.length, 2);

    await tester.pumpWidget(testApp(const AppPreferencesScreen(), settings));
    await tester.pumpAndSettle();
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('app-clear-searches')),
      prefsScroll,
    );

    await tester.tap(find.byKey(const ValueKey<String>('app-clear-searches')));
    await tester.pumpAndSettle();
    expect(find.text('Clear recent searches?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(settings.recentSearches.length, 2);

    await tester.tap(find.byKey(const ValueKey<String>('app-clear-searches')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(settings.recentSearches, isEmpty);
    expect(find.text('0 recent searches'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Privacy Centre links the local export screen', (tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const PrivacyCentreScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('privacy-local-export')),
      const ValueKey<String>('privacy-centre-screen'),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('privacy-local-export')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('import-export-screen')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('hero rotation never collapses the dock as vertical scroll',
      (tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<bool> collapsed = <bool>[];
    await tester.pumpWidget(
      testApp(
        HomeScreen(
          repository: const MockHomeRepository(delay: Duration.zero),
          onDockCollapsedChanged: collapsed.add,
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    final Finder hero = find.byType(PageView);
    expect(hero, findsOneWidget);
    await tester.drag(hero, const Offset(-320, 0));
    await tester.pumpAndSettle();
    await tester.drag(hero, const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(collapsed.where((bool value) => value), isEmpty);

    await tester.drag(
      find.byKey(const ValueKey<String>('home-scroll')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(collapsed.contains(true), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('language suffix stays on the title last line in a narrow card',
      (tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    MediaTitle title(String name) => MediaTitle(
          id: 'probe',
          title: name,
          tagline: '',
          synopsis: '',
          type: 'Movie',
          year: 2026,
          rating: 7.0,
          genres: const <String>['Drama'],
          artIndex: 0,
          dubLanguages: const <String>['English'],
        );

    Future<void> pump(String name) async {
      await tester.pumpWidget(
        testApp(
          Center(
            child: SizedBox(
              width: 175,
              child: PosterTitleText(
                mediaTitle: title(name),
                type: ContentType.movieTv,
                style: AppText.posterTitle,
                chosenLanguage: 'English',
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump('Midnight Signal');
    final Finder combined = find.textContaining('[English]');
    expect(combined, findsOneWidget);
    final String shortTitle = tester.widget<Text>(combined).data!;
    expect(shortTitle, startsWith('Midnight'));
    expect(shortTitle, endsWith('[English]'));
    expect(find.text(' [English]'), findsNothing);

    await pump('The Last Cartographer and the Very Long Journey');
    final Text trimmed = tester.widget<Text>(find.textContaining('[English]'));
    expect(trimmed.data, endsWith('[English]'));
    expect(trimmed.data, contains('…'));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('S52 provider cards paint their ink on a Material surface',
      (tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(testApp(const StreamingServicesScreen(), settings));
    await tester.pumpAndSettle();

    final Finder card = find.byKey(
      const ValueKey<String>('streaming-provider-netflix'),
    );
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(InkWell)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.byType(Material)),
      findsWidgets,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
