import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/build_info.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/update/update_center.dart';
import 'package:movexa/features/auth/login_screen.dart';
import 'package:movexa/features/auth/signup_screen.dart';
import 'package:movexa/features/settings/about_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:movexa/features/settings/contributors_screen.dart';
import 'package:movexa/features/settings/donate_screen.dart';
import 'package:movexa/features/settings/how_it_works_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/settings/torrent_settings_screen.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';
import 'package:movexa/features/startup/onboarding_screen.dart';

import 'test_harness.dart';

const Key _settingsScroll = ValueKey<String>('settings-scroll');
const Key _aboutScroll = ValueKey<String>('about-scroll');

void main() {
  group('Settings redesign', () {
    testWidgets('root shows profile card, groups and reset only',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.text('Search settings'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('settings-profiles-card')),
        findsOneWidget,
      );
      expect(find.text('Watching as You · Guest profile'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('settings-group-account-sync')),
        findsOneWidget,
      );
      // Individual settings live in their sub-page, not on the root.
      expect(find.text('Appearance'), findsNothing);
      expect(find.text('Tracker settings'), findsNothing);

      const List<String> slugs = <String>[
        'sources',
        'playback',
        'reading',
        'history',
        'downloads',
        'interface',
        'notifications',
        'advanced',
        'about',
      ];
      for (final String slug in slugs) {
        await scrollUntilFound(
          tester,
          find.byKey(ValueKey<String>('settings-group-$slug')),
          _settingsScroll,
          maxSteps: 30,
        );
        expect(
          find.byKey(ValueKey<String>('settings-group-$slug')),
          findsOneWidget,
          reason: slug,
        );
      }
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('settings-reset-all')),
        _settingsScroll,
        maxSteps: 10,
      );
      expect(
        find.byKey(const ValueKey<String>('settings-reset-all')),
        findsOneWidget,
      );
      expect(find.text('Reset all settings'), findsOneWidget);
    });

    testWidgets('profile card opens the profile picker',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings-profiles-card')),
      );
      await pumpSettled(tester);
      expect(find.byType(ProfilePickerScreen), findsOneWidget);
    });

    testWidgets('group sub-page lists every related setting',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('settings-group-interface')),
        _settingsScroll,
        maxSteps: 30,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('settings-group-interface')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('settings-page-interface')),
        findsOneWidget,
      );
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Content language'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('setting-Appearance')));
      await tester.pumpAndSettle();
      expect(find.byType(AppearanceScreen), findsOneWidget);
    });

    testWidgets('search scans groups and opens matching rows',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'playback',
      );
      await tester.pumpAndSettle();
      expect(find.text('PLAYBACK'), findsOneWidget);
      expect(find.text('Video player'), findsOneWidget);
      expect(find.text('Player controls'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'torrent',
      );
      await tester.pumpAndSettle();
      expect(find.text('DOWNLOADS'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('setting-Torrent settings')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TorrentSettingsScreen), findsOneWidget);
      expect(find.text('Unavailable'), findsWidgets);
    });

    testWidgets('group cards do not show later-phase placeholders',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const SettingsScreen(), settings));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'later',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Later phases'), findsNothing);
      expect(find.text('Later'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'phase',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Phase 2'), findsNothing);
      expect(find.text('Phase'), findsNothing);
    });
  });

  group('About and guide', () {
    testWidgets('About shows the reference layout and beta switch',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const AboutScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.byKey(_aboutScroll), findsOneWidget);
      expect(find.text('About'), findsWidgets);
      expect(find.text('MOVEXA'), findsOneWidget);
      expect(
        find.text('v${BuildInfo.version.split(' ').first}'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('about-lead-developer')),
        findsOneWidget,
      );
      expect(find.text('WitE-LynX'), findsOneWidget);
      expect(find.text('Lead Developer'), findsOneWidget);
      expect(find.text('< >'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('about-contributors')),
        findsOneWidget,
      );
      expect(find.text('SOCIAL'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);
      expect(find.text('Soon'), findsOneWidget);
      expect(find.text('Telegram'), findsNothing);
      expect(find.text('Discord'), findsNothing);
      expect(find.text('APP'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('about-how-it-works')),
        findsOneWidget,
      );

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-beta-updates')),
        _aboutScroll,
        maxSteps: 30,
      );
      expect(UpdateCenter.betaEnabled(settings), isFalse);
      await tester.tap(
        find.byKey(const ValueKey<String>('about-beta-updates')),
      );
      await tester.pumpAndSettle();
      expect(UpdateCenter.betaEnabled(settings), isTrue);
      expect(settings.getPref<bool>('app.betaUpdates', false), isTrue);
      await tester.tap(
        find.byKey(const ValueKey<String>('about-beta-updates')),
      );
      await tester.pumpAndSettle();
      expect(UpdateCenter.betaEnabled(settings), isFalse);

      expect(
        find.byKey(const ValueKey<String>('about-check-for-updates')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('about-check-updates')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('about-support')),
        findsOneWidget,
      );

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-disclaimer')),
        _aboutScroll,
        maxSteps: 40,
      );
      expect(
        find.byKey(const ValueKey<String>('about-disclaimer')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-tmdb-notice')),
        _aboutScroll,
        maxSteps: 20,
      );
      expect(
        find.byKey(const ValueKey<String>('about-tmdb-notice')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-licences')),
        _aboutScroll,
        maxSteps: 20,
      );
      expect(
        find.byKey(const ValueKey<String>('about-licences')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-source-code')),
        _aboutScroll,
        maxSteps: 20,
      );
      expect(
        find.byKey(const ValueKey<String>('about-source-code')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-release-signing')),
        _aboutScroll,
        maxSteps: 30,
      );
      expect(
        find.byKey(const ValueKey<String>('about-release-signing')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.text('© 2026 MOVEXA'),
        _aboutScroll,
        maxSteps: 20,
      );
      expect(find.text('© 2026 MOVEXA'), findsOneWidget);
    });

    testWidgets('About opens How it works and Support',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const AboutScreen(), settings));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('about-how-it-works')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HowItWorksScreen), findsOneWidget);
      expect(find.text('How to use the app'), findsOneWidget);
      expect(find.text('A few taps to anything.'), findsOneWidget);
      expect(find.text('Find something'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('app-page-back')));
      await tester.pumpAndSettle();

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('about-support')),
        _aboutScroll,
        maxSteps: 30,
      );
      await tester.tap(find.byKey(const ValueKey<String>('about-support')));
      await tester.pumpAndSettle();
      expect(find.byType(DonateScreen), findsOneWidget);
      expect(find.text('Support MOVEXA'), findsOneWidget);
      expect(find.text('Planned'), findsNothing);
    });

    testWidgets('How it works lists all steps and common questions',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const HowItWorksScreen(), settings));
      await tester.pumpAndSettle();

      const List<String> copy = <String>[
        'How to use the app',
        'A few taps to anything.',
        'Find something',
        'Scroll the rows on Home, or tap Search at the bottom.',
        'Watch it',
        'Open a title and tap Play. For a series, pick an episode first.',
        "If it won't load",
        'Tap the source name at the top and switch to another source.',
        'Save for offline',
        'On a title, tap Download — watch it later under Downloads.',
        'Common questions',
        "A source isn't working?",
        'Sources come and go. Switch source from the top, or check '
            'Settings → Source health.',
        'Sub or Dub?',
        'Use the Sub / Dub toggle on an anime title.',
        'Where are my downloads?',
        'Settings → Downloads — watch them offline anytime.',
      ];
      for (final String line in copy) {
        await scrollUntilFound(
          tester,
          find.text(line),
          const ValueKey<String>('how-it-works-scroll'),
          maxSteps: 20,
        );
        expect(find.text(line), findsOneWidget, reason: line);
      }
    });
  });

  group('Contributors, Donate and onboarding', () {
    testWidgets('Contributors shows Team and Community sections',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const ContributorsScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.text('TEAM'), findsOneWidget);
      expect(find.text('No team members are listed here.'), findsOneWidget);
      expect(find.text('COMMUNITY CONTRIBUTORS'), findsOneWidget);
      expect(
        find.text('No community contributors are listed here.'),
        findsOneWidget,
      );
      expect(find.textContaining('Phase 2'), findsNothing);
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('contributors-tmdb-notice')),
        const ValueKey<String>('contributors-scroll'),
        maxSteps: 30,
      );
      expect(
        find.byKey(const ValueKey<String>('contributors-tmdb-notice')),
        findsOneWidget,
      );
    });

    testWidgets('Contributors opens from About', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const AboutScreen(), settings));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('about-contributors')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ContributorsScreen), findsOneWidget);
    });

    testWidgets('Donate shows one clean support card',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const DonateScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('donate-scroll')), findsOneWidget);
      expect(find.text('Support MOVEXA'), findsOneWidget);
      expect(
        find.text(
          'MOVEXA is free and open source. Donation options are not set up '
          'yet — sharing the app with other anime and manga fans helps a lot '
          'in the meantime.',
        ),
        findsOneWidget,
      );
      expect(find.text('Planned'), findsNothing);
      expect(find.text('Not available yet'), findsNothing);
    });

    testWidgets('Onboarding dropped the Google placeholder and later-phase copy',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const OnboardingScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('onboarding-google')), findsNothing);
      expect(find.text('Sign in with Google'), findsNothing);
      expect(find.textContaining('in later phases'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding-continue')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding-continue')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start as a guest'), findsOneWidget);
      expect(
        find.text(
          'Guests can browse, read and keep a local library. You can sign in '
          'when you are ready; nothing is uploaded now.',
        ),
        findsOneWidget,
      );
      expect(find.text('Get started'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('onboarding-google')), findsNothing);
    });

    testWidgets('Auth screens keep the reference keys',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      for (final String key in <String>[
        'login-screen',
        'login-email',
        'login-password',
        'login-forgot',
        'login-submit',
        'login-google',
        'login-signup-link',
      ]) {
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget, reason: key);
      }

      await tester.pumpWidget(
        testApp(SignupScreen(imagePicker: (_) async => null), settings),
      );
      await tester.pumpAndSettle();
      for (final String key in <String>[
        'signup-screen',
        'signup-photo',
        'signup-name',
        'signup-email',
        'signup-password',
        'signup-submit',
        'signup-login-link',
      ]) {
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget, reason: key);
      }
    });
  });
}
