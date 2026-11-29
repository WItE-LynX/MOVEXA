import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/shell_dock.dart';
import 'package:movexa/features/library/my_list_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  test('CR-22 performance mode defaults to Auto and persists On', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.performanceMode, PerformanceMode.auto);
    expect(settings.performanceModeOn, isFalse);
    expect(settings.glassBlurScale, 1);

    settings.setPerformanceMode(PerformanceMode.on);
    expect(settings.performanceModeOn, isTrue);
    expect(settings.glassBlurScale, 0.5);
    expect(settings.kenBurnsActive, isFalse);
    expect(settings.ambientMotionEnabled, isFalse);
    expect(settings.shimmerEnabled, isFalse);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_prefs.performanceMode'), 'on');

    settings.setPerformanceMode(PerformanceMode.off);
    expect(settings.performanceModeOn, isFalse);
    expect(settings.glassBlurScale, 1);
    expect(settings.kenBurnsActive, isTrue);
    expect(settings.ambientMotionEnabled, isTrue);
    expect(settings.shimmerEnabled, isTrue);
  });

  testWidgets('CR-22 Appearance offers Auto, On and Off',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await tester.pumpAndSettle();

    final Finder control =
        find.byKey(const ValueKey<String>('appearance-performance-mode'));
    await tester.scrollUntilVisible(
      control,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(control, findsOneWidget);
    expect(find.text('Performance mode'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Off'), findsWidgets);

    await tester.tap(find.text('On').first);
    await tester.pumpAndSettle();
    expect(settings.performanceMode, PerformanceMode.on);
  });

  testWidgets('CR-22 On halves the dock and menu blur sigma',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Center(
            child: ShellDock(
              selectedId: 'home',
              onSelect: (_) {},
              onMenu: () {},
              glassIntensity: 1,
              performanceMode: true,
            ),
          ),
        ),
        settings,
      ),
    );

    final List<BackdropFilter> filters = tester
        .widgetList<BackdropFilter>(find.byType(BackdropFilter))
        .toList(growable: false);
    expect(filters, hasLength(2));
    for (final BackdropFilter filter in filters) {
      expect(filter.filter.toString(), contains('7.0'));
    }
  });

  testWidgets('CR-22 On skips the My List skeleton and entrance',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.movieTv);
    settings.setPerformanceMode(PerformanceMode.on);

    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('my-list-skeleton')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('my-list-grid')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('my-list-last-cartographer')),
      findsOneWidget,
    );
  });
}
