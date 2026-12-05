import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/press_scale.dart';
import 'package:movexa/core/ui/shell_dock.dart';
import 'package:movexa/core/ui/state_views.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';
import 'package:movexa/features/settings/appearance_screen.dart';

import 'test_harness.dart';

Future<void> _bootToShell(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  settings.selectProfile();
  await tester.pumpWidget(
    MovexaApp(settings: settings, companionMotion: false),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pumpAndSettle();
  // CR-15: every cold start shows Who's watching, even for a returning
  // profile. Select the local profile to reach the shell.
  await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('CR-07 dock collapses past the hero and expands on scroll up',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    final Finder scroll = find.byKey(const ValueKey<String>('home-scroll'));
    expect(scroll, findsOneWidget);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);

    await tester.drag(scroll, const Offset(0, -540));
    await tester.pumpAndSettle();

    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isTrue);
    expect(find.byKey(const ValueKey<String>('dock-pill')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);

    await tester.drag(scroll, const Offset(0, 320));
    await tester.pumpAndSettle();

    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('CR-07 dock values sit inside the 12–15% growth band', () {
    expect(AppSizes.dockHeight / 54.9, inInclusiveRange(1.12, 1.15));
    expect(AppSizes.dockMenu / 45, inInclusiveRange(1.12, 1.15));
    expect(AppSizes.dockIcon / 24, inInclusiveRange(1.12, 1.15));
  });

  test('CR-13 glass intensity moves the tint alpha around the kit base', () {
    final double low = AppColors.glassTint(0.6).a;
    final double mid = AppColors.glassTint(1).a;
    final double high = AppColors.glassTint(1.4).a;
    expect(low, lessThan(mid));
    expect(mid, lessThan(high));
    expect(mid, closeTo(0xB3 / 255, 0.001));
    // CR-33 keeps the eight kit presets and adds at least sixteen more.
    expect(AppAccents.options.length, greaterThanOrEqualTo(24));
  });

  testWidgets('CR-08 Senpai sits at the bottom of the hamburger popup',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    await tester.tap(find.byKey(const ValueKey<String>('dock-menu')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('section-senpai')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('section-songs')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('section-senpai')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('senpai-screen')),
      findsOneWidget,
    );
    expect(find.text('Companions coming soon.'), findsNothing);
    expect(find.text('143 companions'), findsOneWidget);
    expect(find.text('Hitori Gotou'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('companion-card-hitori')),
      findsOneWidget,
    );
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Included'), findsWidgets);
    expect(find.textContaining('tokens'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('companion-filter-locked')),
      findsNothing,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-13 haptics toggle is exposed and persists',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await tester.pumpAndSettle();

    expect(settings.hapticsEnabled, isTrue);
    final Finder tile = find.byKey(
      const ValueKey<String>('appearance-haptics'),
    );
    await scrollUntilFound(
      tester,
      tile,
      const ValueKey<String>('settings-page-Appearance'),
    );
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.hapticsEnabled, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-13 shimmer runs only when motion is allowed',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SkeletonBox(width: 120, height: 18), settings),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsOneWidget);

    settings.setReduceMotion(true);
    await tester.pumpWidget(
      testApp(const SkeletonBox(width: 120, height: 18), settings),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-13 press scale springs back after a tap',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        Center(
          child: PressScale(
            child: Container(
              width: 120,
              height: 56,
              color: AppColors.surface,
              child: const Text('Press'),
            ),
          ),
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('Press')),
    );
    // The first pump starts the ticker clock; the second advances it.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final ScaleTransition scale = tester.widget<ScaleTransition>(
      find.descendant(
        of: find.byType(PressScale),
        matching: find.byType(ScaleTransition),
      ),
    );
    expect(scale.scale.value, lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(scale.scale.value, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-13 hero parallax and shared element follow motion',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final List<MediaTitle> items =
        MockCatalogue.forType(ContentType.movieTv).take(2).toList();
    final PageController controller = PageController();
    addTearDown(controller.dispose);

    Widget hero({required bool reduceMotion}) {
      return MaterialApp(
        home: Scaffold(
          body: HeroCarousel(
            items: items,
            controller: controller,
            index: 0,
            reduceMotion: reduceMotion,
            onPageChanged: (_) {},
            onOpen: (_) {},
            onInfo: (_) {},
          ),
        ),
      );
    }

    await tester.pumpWidget(hero(reduceMotion: false));
    await tester.pump();
    expect(find.byType(Hero), findsWidgets);

    await tester.pumpWidget(hero(reduceMotion: true));
    await tester.pump();
    expect(find.byType(Hero), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-13 detail accepts the hero shared-element tag',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('astra-vale')!;
    await tester.pumpWidget(
      testApp(
        TitleDetailScreen(entry: entry, heroTag: 'home-hero-astra-vale'),
        settings,
      ),
    );
    await tester.pump();
    expect(find.byType(Hero), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
