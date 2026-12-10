import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/home/widgets/home_top_bar.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';

import 'test_harness.dart';

Future<void> _bootToProfileGate(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  settings.completeOnboarding();
  await tester.pumpWidget(
    MovexaApp(settings: settings, companionMotion: false),
  );
  await tester.pump();
  expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pumpAndSettle();
}

Future<void> _bootToShell(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  await _bootToProfileGate(tester, settings);
  await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('splash gates into Who’s watching and the four-tab shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToProfileGate(tester, settings);

    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await tester.pumpAndSettle();
    expect(settings.profileSelected, isTrue);

    for (final String id in <String>['home', 'myList', 'sources', 'profile']) {
      expect(
        find.byKey(ValueKey<String>('dock-$id')),
        findsOneWidget,
        reason: id,
      );
    }
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-search')), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-settings')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-menu')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('section-switcher')),
      findsOneWidget,
    );
    for (final String id in <String>[
      'anime',
      'movieTv',
      'manga',
      'novel',
    ]) {
      expect(
        find.byKey(ValueKey<String>('section-$id')),
        findsOneWidget,
        reason: id,
      );
    }
    expect(
      find.byKey(const ValueKey<String>('section-songs')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('section-visuals')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('section-movieTv')));
    await tester.pumpAndSettle();
    expect(find.text('The Last Cartographer'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('dock-myList')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('my-list-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-sources')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('sources-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-profile')));
    await tester.pumpAndSettle();
    // CR-16: the Profile tab is the dashboard, not Who's watching.
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );
    expect(find.text('Who’s watching?'), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    // CR-16: the username pill opens Who's watching; back cancels.
    await tester.tap(find.byKey(const ValueKey<String>('profile-pill')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('profile-back')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );

    // CR-16: choosing from the pill returns to the Profile tab.
    await tester.tap(find.byKey(const ValueKey<String>('profile-pill')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );
    expect(find.byType(ProfilePickerScreen), findsNothing);

    // CR-17: App settings lives in the three-dot menu, not a gear.
    await tester.tap(find.byKey(const ValueKey<String>('profile-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('profile-menu-settings')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('settings-search')),
      findsOneWidget,
    );
    expect(find.text('Appearance'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('hamburger opens the switcher from another tab',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    await tester.tap(find.byKey(const ValueKey<String>('dock-sources')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('sources-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-menu')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('section-switcher')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('section-anime')));
    await tester.pumpAndSettle();
    // The local mock feed resolves after 500 ms; pumpAndSettle does not wait
    // for timers that schedule no frame, so advance the mock delay explicitly.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );
    expect(find.text('Astra Vale'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('top bar actions open Download, Notifications and Search',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    await tester.tap(find.byKey(const ValueKey<String>('top-download')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('downloads-screen')),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('top-notifications')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('notifications-screen')),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('top-search')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('search-screen')),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('returning to the Home tab restores a hidden top bar',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    expect(tester.widget<HomeTopBar>(find.byType(HomeTopBar)).visible, isTrue);
    await tester.drag(
      find.byKey(const ValueKey<String>('home-scroll')),
      const Offset(0, -140),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<HomeTopBar>(find.byType(HomeTopBar)).visible,
      isFalse,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await tester.pumpAndSettle();

    expect(tester.widget<HomeTopBar>(find.byType(HomeTopBar)).visible, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('dock Profile tab shows the picked profile picture',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    // Default profile has no picture, so the person glyph stays.
    expect(
      find.byKey(const ValueKey<String>('dock-profile-avatar')),
      findsNothing,
    );

    final Directory folder =
        Directory.systemTemp.createTempSync('movexa_dock_avatar');
    addTearDown(() => folder.deleteSync(recursive: true));
    final File avatar = File('${folder.path}/avatar.png')
      ..writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
          'YAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
        ),
      );

    settings.setProfileAvatarPath(avatar.path);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey<String>('dock-profile-avatar')),
      findsOneWidget,
    );

    settings.setProfileAvatarPath(null);
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('dock-profile-avatar')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
