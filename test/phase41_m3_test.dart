import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/shell_dock.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';
import 'package:movexa/features/settings/appearance_screen.dart';

import 'test_harness.dart';

Future<void> _expectHeroRatio(
  WidgetTester tester,
  Size physical,
  double devicePixelRatio,
) async {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = devicePixelRatio;
  final AppSettingsController settings = await testSettings();
  await tester.pumpWidget(
    testApp(
      const HomeScreen(
        repository: MockHomeRepository(delay: Duration.zero),
      ),
      settings,
    ),
  );
  await tester.pumpAndSettle();

  final Finder hero = find.byType(HeroCarousel);
  expect(hero, findsOneWidget);
  final Size screen = physical / devicePixelRatio;
  expect(tester.getTopLeft(hero).dy, 0);
  expect(
    tester.getSize(hero).height / screen.height,
    closeTo(AppSizes.heroHeightFraction, 0.01),
  );
}

void main() {
  testWidgets(
      'hero reaches the measured 0.70 layout line at both '
      'phone sizes with a natural artwork scale', (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _expectHeroRatio(tester, const Size(1080, 2256), 3);
    await _expectHeroRatio(tester, const Size(720, 1600), 2);
    expect(AppSizes.heroHeightFraction, closeTo(0.70, 0.001));
    expect(AppSizes.heroArtworkZoom, lessThanOrEqualTo(1.02));
  });

  test('CR-20 dock glass sits in the requested tint and blur band', () {
    final double tint = AppColors.dockGlassTint(1).a;
    expect(tint, inInclusiveRange(0.25, 0.35));
    expect(AppColors.dockGlassBorder.a, closeTo(0.16, 0.01));
    expect(AppColors.dockGlassBlur(1), 14);
    expect(AppColors.dockGlassBlur(0), 0);
    expect(AppColors.dockGlassTint(0).a, greaterThan(0));
  });

  testWidgets('CR-20 uses one blur per dock glass and Off removes both',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    Widget dock(double intensity) {
      return testApp(
        Scaffold(
          body: Center(
            child: ShellDock(
              selectedId: 'home',
              onSelect: (_) {},
              onMenu: () {},
              glassIntensity: intensity,
            ),
          ),
        ),
        settings,
      );
    }

    await tester.pumpWidget(dock(1));
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    expect(find.byKey(const ValueKey<String>('dock-pill')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);

    await tester.pumpWidget(dock(0));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-pill')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);
  });

  testWidgets('CR-20 Appearance offers Off and persists it',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('appearance-glass-intensity')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    settings.setGlassIntensity(0);
    await tester.pumpAndSettle();
    expect(settings.glassIntensity, 0);
    expect(find.text('Off'), findsWidgets);

    final Slider slider = tester.widget<Slider>(
      find.byKey(const ValueKey<String>('appearance-glass-intensity')),
    );
    expect(slider.min, 0);
    expect(slider.value, 0);
  });
}
