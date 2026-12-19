import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/app_strings.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/profiles/profile_backgrounds.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';
import 'package:movexa/features/startup/launch_mark.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  group('CR-25 launch sequence', () {
    test('Full walks handoff, arrival, fuse, impact, hold and zoom in order',
        () {
      const List<LaunchPhase> expected = <LaunchPhase>[
        LaunchPhase.handoff,
        LaunchPhase.arrival,
        LaunchPhase.fuse,
        LaunchPhase.impact,
        LaunchPhase.hold,
        LaunchPhase.zoom,
      ];
      final List<LaunchPhase> actual = <LaunchPhase>[
        for (final double t in <double>[0, 0.15, 0.35, 0.42, 0.55, 0.85])
          LaunchSequence.phaseAt(t, LaunchAnimationMode.full),
      ];
      expect(actual, expected);
    });

    test('Full total stays inside the 2.2-2.8 s requirement', () {
      final int ms = AppDurations.launchFull.inMilliseconds;
      expect(ms, greaterThanOrEqualTo(2200));
      expect(ms, lessThanOrEqualTo(2800));
    });

    test('Short total stays inside the 1.2-1.6 s requirement', () {
      final int ms = AppDurations.launchShort.inMilliseconds;
      expect(ms, greaterThanOrEqualTo(1200));
      expect(ms, lessThanOrEqualTo(1600));
    });

    test('Off and reduce motion never run the split sequence', () {
      expect(
        LaunchSequence.phaseAt(0.5, LaunchAnimationMode.off),
        LaunchPhase.staticMark,
      );
      expect(
        LaunchSequence.phaseAt(
          0.5,
          LaunchAnimationMode.full,
          reduceMotion: true,
        ),
        LaunchPhase.reducedMotion,
      );
    });

    test('impact shake is a 2.5 dp window that returns to zero', () {
      expect(LaunchSequence.shakeAt(0.30, LaunchAnimationMode.full), 0);
      expect(LaunchSequence.shakeAt(0.42, LaunchAnimationMode.full), isNot(0));
      expect(LaunchSequence.shakeAt(0.50, LaunchAnimationMode.full), 0);
    });
  });

  group('CR-25 launch setting', () {
    test('defaults to Full', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.launchAnimationMode, LaunchAnimationMode.full);
      expect(settings.launchAnimation, isTrue);
    });

    test('migrates the Phase 4.1 boolean', () async {
      final AppSettingsController off = await testSettings(<String, Object>{
        'startup_prefs.launchAnimation': false,
      });
      expect(off.launchAnimationMode, LaunchAnimationMode.off);

      final AppSettingsController on = await testSettings(<String, Object>{
        'startup_prefs.launchAnimation': true,
      });
      expect(on.launchAnimationMode, LaunchAnimationMode.full);
    });

    test('an explicit mode wins over the legacy boolean', () async {
      final AppSettingsController settings =
          await testSettings(<String, Object>{
        'startup_prefs.launchAnimation': true,
        'startup_prefs.launchAnimationMode': 'short',
      });
      expect(settings.launchAnimationMode, LaunchAnimationMode.short);
    });

    test('persists Full, Short and Off across a controller restart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController first = AppSettingsController(prefs);
      first.setLaunchAnimationMode(LaunchAnimationMode.short);
      final AppSettingsController second = AppSettingsController(prefs);
      expect(second.launchAnimationMode, LaunchAnimationMode.short);
      second.setLaunchAnimationMode(LaunchAnimationMode.off);
      final AppSettingsController third = AppSettingsController(prefs);
      expect(third.launchAnimationMode, LaunchAnimationMode.off);
      expect(third.launchAnimation, isFalse);
    });
  });

  group('CR-26 Who’s watching', () {
    testWidgets('shows the shared tagline and a glass Login pill',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text(AppStrings.tagline), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Not configured'), findsNothing);
      expect(find.byIcon(Icons.login_rounded), findsOneWidget);
    });

    testWidgets('uses the saved name and initials on a cold start',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'profile_prefs.name': 'Ava Stone'},
      );
      await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(settings.profileName, 'Ava Stone');
      expect(settings.profileInitials, 'AS');
      expect(find.text('Ava Stone'), findsOneWidget);
      expect(find.text('AS'), findsOneWidget);
      expect(
        find.image(const AssetImage('assets/branding/guest_avatar.png')),
        findsNothing,
      );
      expect(find.text('You'), findsNothing);
    });

    testWidgets('a missing avatar file falls back to initials',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{
          'profile_prefs.name': 'Ava Stone',
          'profile_prefs.avatarPath': 'D:/MOVEXA/does-not-exist.png',
        },
      );
      await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('AS'), findsOneWidget);
      expect(
        find.image(const AssetImage('assets/branding/guest_avatar.png')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    test('the You/Add gap grew by roughly a third', () {
      expect(AppSizes.profileTileGap, 42);
      expect(AppSizes.profileTileGap / 32, greaterThan(1.25));
      expect(AppSizes.profileTileGap / 32, lessThan(1.35));
      expect(AppSizes.profileTitleSize, lessThan(40));
    });
  });

  group('CR-26 bundled backgrounds', () {
    test('the generated list matches the manifest and every WebP exists', () {
      final File manifestFile = File('docs/PROFILE_BACKGROUND_MANIFEST.json');
      expect(manifestFile.existsSync(), isTrue);
      final Map<String, Object?> manifest =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, Object?>;
      final List<Object?> entries = manifest['entries']! as List<Object?>;

      expect(profileBackgroundAssets.length, entries.length);
      expect(profileBackgroundAssets.length, greaterThanOrEqualTo(60));
      expect(manifest['targetWidth'], 1080);
      expect(manifest['quality'], 80);
      expect(manifest['warnAboveBytes'], 40 * 1024 * 1024);
      expect(manifest['count'], profileBackgroundAssets.length);

      for (int index = 0; index < entries.length; index++) {
        final Map<String, Object?> entry =
            entries[index]! as Map<String, Object?>;
        final String asset = entry['asset']! as String;
        expect(asset, profileBackgroundAssets[index]);
        expect(asset, endsWith('.webp'));
        final File file = File(asset);
        expect(file.existsSync(), isTrue, reason: '$asset is missing');
        expect(file.lengthSync(), greaterThan(0));
      }

      final int total = manifest['totalBytes']! as int;
      expect(total, lessThanOrEqualTo(40 * 1024 * 1024));
    });

    test('the optimiser keeps its re-runnable source and manifest contract',
        () {
      final File tool = File('tools/optimize_backgrounds.py');
      expect(tool.existsSync(), isTrue);
      final String source = tool.readAsStringSync();
      expect(source, contains('TARGET_WIDTH = 1080'));
      expect(source, contains('QUALITY = 80'));
      expect(source, contains('WARN_BYTES = 40 * 1024 * 1024'));
      expect(source, contains('rglob'));
      expect(source, isNot(contains('http://')));
      expect(source, isNot(contains('https://')));
    });
  });
}
