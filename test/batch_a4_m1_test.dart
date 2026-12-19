import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/dock_visibility.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/shell_dock.dart';
import 'package:movexa/features/settings/appearance_screen.dart';

import 'test_harness.dart';

ScrollUpdateNotification _scroll(double pixels, double delta) {
  return ScrollUpdateNotification(
    metrics: FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 2000,
      pixels: pixels,
      viewportDimension: 800,
      axisDirection: AxisDirection.down,
      devicePixelRatio: 1,
    ),
    context: _FakeBuildContext(),
    scrollDelta: delta,
  );
}

class _FakeBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('CR-55 dock visibility controller', () {
    test('collapses downward, expands upward and returns at the top', () {
      final DockVisibilityController controller = DockVisibilityController();
      addTearDown(controller.dispose);

      expect(controller.collapsed, isFalse);
      controller.onScroll(_scroll(120, 40));
      expect(controller.collapsed, isTrue);
      controller.onScroll(_scroll(80, -40));
      expect(controller.collapsed, isFalse);
      controller.onScroll(_scroll(400, 60));
      controller.onScroll(_scroll(0, -12));
      expect(controller.collapsed, isFalse);
    });

    test('the setting off ignores scroll and restores the pill', () {
      final DockVisibilityController controller = DockVisibilityController();
      addTearDown(controller.dispose);

      controller.onScroll(_scroll(200, 50));
      expect(controller.collapsed, isTrue);
      controller.enabled = false;
      expect(controller.collapsed, isFalse);
      controller.onScroll(_scroll(300, 50));
      expect(controller.collapsed, isFalse);
    });

    test('an unchanged enabled value does not notify', () {
      final DockVisibilityController controller = DockVisibilityController();
      addTearDown(controller.dispose);
      int changes = 0;
      controller.addListener(() => changes++);
      controller.enabled = true;
      expect(changes, 0);
    });
  });

  testWidgets('CR-55 Home dock collapses and the round button stays fixed',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const RootShell(), settings));
    await pumpSettled(tester);

    final Finder scroll = find.byKey(const ValueKey<String>('home-scroll'));
    expect(scroll, findsOneWidget);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);
    final Offset menuBefore = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dock-menu')),
    );
    final Offset pillBefore = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dock-pill')),
    );

    await tester.drag(scroll, const Offset(0, -720));
    await pumpSettled(tester);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isTrue);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey<String>('dock-menu'))),
      menuBefore,
    );

    await tester.drag(scroll, const Offset(0, 320));
    await pumpSettled(tester);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey<String>('dock-pill'))),
      pillBefore,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey<String>('dock-menu'))),
      menuBefore,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CR-72 Sources tab opens and a tab switch keeps the dock',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const RootShell(), settings));
    await pumpSettled(tester);

    await tester.tap(find.byKey(const ValueKey<String>('dock-sources')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('sources-scroll')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-empty-message')),
      findsOneWidget,
    );
    expect(
      find.text('Install an extension from Providers and it will appear here.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-tabs')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-tab-streaming')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-tab-manga')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-tab-novel')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-search')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-installed-header')),
      findsOneWidget,
    );
    expect(find.text('INSTALLED'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('sources-tab-manga')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('sources-empty-message')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('sources-search')),
      'local',
    );
    await pumpSettled(tester);
    expect(find.text('No matching sources'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('sources-search')),
      '',
    );
    await pumpSettled(tester);

    // Tapping the round section-switcher button is always possible and
    // restores the pill before the switcher opens.
    await tester.tap(find.byKey(const ValueKey<String>('dock-menu')));
    await pumpSettled(tester);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);
    await tester.tapAt(const Offset(20, 200));
    await pumpSettled(tester);

    await tester.tap(find.byKey(const ValueKey<String>('dock-myList')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('guest-login-gate-myList')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CR-55 Collapse dock while scrolling off keeps the pill',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setPrefBool('app.dockCollapse', false);
    await tester.pumpWidget(testApp(const RootShell(), settings));
    await pumpSettled(tester);

    final Finder scroll = find.byKey(const ValueKey<String>('home-scroll'));
    await tester.drag(scroll, const Offset(0, -540));
    await pumpSettled(tester);
    expect(tester.widget<ShellDock>(find.byType(ShellDock)).collapsed, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CR-55 Appearance switch exists, defaults on and persists',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await pumpSettled(tester);

    expect(settings.collapseDockOnScroll, isTrue);
    final Finder switchTile =
        find.byKey(const ValueKey<String>('appearance-collapse-dock'));
    await scrollUntilFound(
      tester,
      switchTile,
      const ValueKey<String>('settings-page-Appearance'),
    );
    expect(switchTile, findsOneWidget);

    await tester.tap(switchTile);
    await pumpSettled(tester);
    expect(settings.collapseDockOnScroll, isFalse);

    await tester.tap(switchTile);
    await pumpSettled(tester);
    expect(settings.collapseDockOnScroll, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
