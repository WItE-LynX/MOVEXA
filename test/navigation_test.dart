import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/auth/auth_service.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';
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
  await pumpSettled(tester);
}

Future<void> _bootToShell(
  WidgetTester tester,
  AppSettingsController settings,
) async {
  await _bootToProfileGate(tester, settings);
  await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
  await pumpSettled(tester);
}

void main() {
  testWidgets('splash gates into Who’s watching and the four-tab shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    MovexaAuth.instance.account.value = const MovexaAccount(
      uid: 'uid-nav',
      displayName: 'Rin',
      email: 'rin@example.com',
    );
    addTearDown(() => MovexaAuth.instance.account.value = null);
    final AppSettingsController settings = await testSettings();
    await _bootToProfileGate(tester, settings);

    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await pumpSettled(tester);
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
    await pumpSettled(tester);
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
    // The section sheet closes, then the 500 ms mock Home feed resolves. The
    // hero clock may rotate past page 0 while we wait, so assert the feed the
    // carousel was built from instead of whichever page is currently visible.
    await pumpFrames(tester, frames: 30);
    final HeroCarousel hero = tester.widget<HeroCarousel>(
      find.byType(HeroCarousel),
    );
    expect(hero.items.first.title, 'The Last Cartographer');

    await tester.tap(find.byKey(const ValueKey<String>('dock-myList')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('my-list-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-sources')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('sources-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-profile')));
    await pumpSettled(tester);
    // CR-16: the Profile tab is the dashboard, not Who's watching.
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );
    expect(find.text('Who’s watching?'), findsNothing);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    // CR-16: the username pill opens Who's watching; back cancels.
    await tester.tap(find.byKey(const ValueKey<String>('profile-pill')));
    await pumpSettled(tester);
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('profile-back')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );

    // CR-16: choosing from the pill returns to the Profile tab.
    await tester.tap(find.byKey(const ValueKey<String>('profile-pill')));
    await pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );
    expect(find.byType(ProfilePickerScreen), findsNothing);

    // CR-17: App settings lives in the three-dot menu, not a gear.
    await tester.tap(find.byKey(const ValueKey<String>('profile-menu')));
    await pumpSettled(tester);
    await tester.tap(
      find.byKey(const ValueKey<String>('profile-menu-settings')),
    );
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('settings-search')),
      findsOneWidget,
    );
    expect(find.text('Interface'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);

    await tester.pageBack();
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await pumpSettled(tester);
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
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('sources-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-menu')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('section-switcher')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('section-anime')));
    await pumpSettled(tester);
    // The local mock feed resolves after 500 ms; pumpAndSettle does not wait
    // for timers that schedule no frame, so advance the mock delay explicitly.
    await tester.pump(const Duration(milliseconds: 600));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('home-top-bar')),
      findsOneWidget,
    );
    // Home rows rotate their visible window every few days, so any loaded
    // poster card proves the mock feed resolved (not only today's first pick).
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>)
                .value
                .startsWith('poster-title-'),
      ),
      findsWidgets,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('top bar actions open Download, Notifications and Search',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _bootToShell(tester, settings);

    await tester.tap(find.byKey(const ValueKey<String>('top-download')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('downloads-screen')),
      findsOneWidget,
    );
    await tester.pageBack();
    await pumpSettled(tester);

    await tester.tap(
      find.byKey(const ValueKey<String>('top-notifications')),
    );
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('notifications-screen')),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
    await tester.pageBack();
    await pumpSettled(tester);

    await tester.tap(find.byKey(const ValueKey<String>('top-search')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('search-screen')),
      findsOneWidget,
    );
    await tester.pageBack();
    await pumpSettled(tester);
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
    await pumpSettled(tester);
    expect(
      tester.widget<HomeTopBar>(find.byType(HomeTopBar)).visible,
      isFalse,
    );

    await tester.tap(find.byKey(const ValueKey<String>('dock-profile')));
    await pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey<String>('dock-home')));
    await pumpSettled(tester);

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
