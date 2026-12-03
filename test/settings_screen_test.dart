import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/settings/accessibility_screen.dart';
import 'package:movexa/features/settings/app_face_screen.dart';
import 'package:movexa/features/settings/app_preferences_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:movexa/features/settings/backup_screen.dart';
import 'package:movexa/features/settings/companion_artwork_screen.dart';
import 'package:movexa/features/settings/contributors_screen.dart';
import 'package:movexa/features/settings/customise_home_screen.dart';
import 'package:movexa/features/settings/discord_settings_screen.dart';
import 'package:movexa/features/settings/donate_screen.dart';
import 'package:movexa/features/settings/download_location_screen.dart';
import 'package:movexa/features/settings/import_export_screen.dart';
import 'package:movexa/features/settings/navigation_bar_screen.dart';
import 'package:movexa/features/settings/notification_settings_screen.dart';
import 'package:movexa/features/settings/pair_tv_screen.dart';
import 'package:movexa/features/settings/player_controls_screen.dart';
import 'package:movexa/features/settings/player_settings_screen.dart';
import 'package:movexa/features/settings/poster_cards_screen.dart';
import 'package:movexa/features/settings/privacy_centre_screen.dart';
import 'package:movexa/features/settings/reader_settings_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/settings/streaming_services_screen.dart';
import 'package:movexa/features/settings/tap_zones_screen.dart';
import 'package:movexa/features/settings/torrent_settings_screen.dart';
import 'package:movexa/features/settings/tracker_settings_screen.dart';
import 'package:movexa/features/notifications/notifications_screen.dart';
import 'package:movexa/features/premium/tokens_premium_screen.dart';

import 'test_harness.dart';

void main() {
  const Key settingsScroll = ValueKey<String>('settings-scroll');
  const Key appearanceScroll = ValueKey<String>('settings-page-Appearance');

  testWidgets('Settings search filters grouped destinations',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Search settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'poster',
    );
    await tester.pumpAndSettle();
    expect(find.text('Poster cards'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'no-such-setting',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No settings match'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    await scrollUntilFound(
        tester, find.text('Player controls'), settingsScroll);
    expect(find.text('Player controls'), findsOneWidget);
    await scrollUntilFound(
        tester, find.text('Tracker settings'), settingsScroll);
    expect(find.text('Tracker settings'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Settings opens a real appearance page and persists a choice',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AMOLED'));
    await tester.pumpAndSettle();
    expect(settings.amoled, isTrue);

    await scrollUntilFound(
      tester,
      find.text('ACCENT COLOUR'),
      appearanceScroll,
    );
    await tester.tap(find.bySemanticsLabel('Blue accent'));
    await tester.pumpAndSettle();
    expect(settings.accentIndex, 1);

    await scrollUntilFound(tester, find.text('Nunito'), appearanceScroll);
    await tester.tap(find.text('Nunito'));
    await tester.pumpAndSettle();
    expect(settings.fontFamily, 'Nunito');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Appearance exposes the rotation and motion controls',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('appearance-launch-animation')),
      appearanceScroll,
    );
    expect(settings.launchAnimationMode, LaunchAnimationMode.full);
    await tester.tap(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('appearance-launch-animation'),
        ),
        matching: find.text('Off'),
      ),
    );
    await tester.pumpAndSettle();
    expect(settings.launchAnimationMode, LaunchAnimationMode.off);
    await tester.tap(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('appearance-launch-animation'),
        ),
        matching: find.text('Short'),
      ),
    );
    await tester.pumpAndSettle();
    expect(settings.launchAnimationMode, LaunchAnimationMode.short);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('appearance-animation-style')),
      appearanceScroll,
    );
    await tester.tap(find.text('Subtle'));
    await tester.pumpAndSettle();
    expect(settings.animationStyle, AppAnimationStyle.subtle);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('appearance-rotating-background')),
      appearanceScroll,
    );
    expect(settings.rotatingBackground, isTrue);
    await tester.tap(
      find.byKey(const ValueKey<String>('appearance-rotating-background')),
    );
    await tester.pumpAndSettle();
    expect(settings.rotatingBackground, isFalse);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('appearance-ken-burns')),
      appearanceScroll,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('appearance-ken-burns')),
    );
    await tester.pumpAndSettle();
    expect(settings.kenBurns, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('app icon card changes the stored design and live preview',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppFaceScreen(), settings));
    await tester.pumpAndSettle();

    expect(settings.appFace, AppFace.x);
    expect(find.text('X · Full'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('app-face-m')));
    await tester.pumpAndSettle();
    expect(settings.appFace, AppFace.m);
    expect(find.text('M · Full'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('app-face-replay')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('app-face-replay')));
    await tester.pumpAndSettle();
    expect(settings.appFace, AppFace.m);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('every Phase 2 settings destination renders without errors',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<(Widget, String)> screens = <(Widget, String)>[
      (const AppearanceScreen(), 'Appearance'),
      (const AppFaceScreen(), 'App icon & launch'),
      (const NavigationBarScreen(), 'Navigation bar'),
      (const CustomiseHomeScreen(), 'Customise Home'),
      (const PosterCardsScreen(), 'Poster cards'),
      (const PlayerControlsScreen(), 'Player controls'),
      (const PlayerSettingsScreen(), 'Video player'),
      (const ReaderSettingsScreen(), 'Reader settings'),
      (const AppPreferencesScreen(), 'App preferences'),
      (const TapZonesScreen(), 'Tap zones'),
      (const DownloadLocationScreen(), 'Download location'),
      (const CompanionArtworkScreen(), 'Companion and artwork'),
      (const AccessibilityScreen(), 'Accessibility'),
      (const NotificationSettingsScreen(), 'Notification settings'),
      (const TorrentSettingsScreen(), 'Torrent settings'),
      (const TrackerSettingsScreen(), 'Tracker settings'),
      (const StreamingServicesScreen(), 'Streaming services'),
      (const DiscordSettingsScreen(), 'Discord'),
      (const BackupScreen(), 'Backup & Restore'),
      (const ContributorsScreen(), 'Contributors'),
      (const DonateScreen(), 'Donate'),
      (const PairTvScreen(), 'Pair a TV'),
      (const NotificationsScreen(), 'Notifications'),
      (const PrivacyCentreScreen(), 'Privacy Centre'),
      (const ImportExportScreen(), 'Import / export'),
      (const TokensPremiumScreen(), 'Tokens & Premium'),
    ];

    for (final (Widget screen, String title) in screens) {
      await tester.pumpWidget(testApp(screen, settings));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: title);
      expect(tester.takeException(), isNull, reason: title);
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('gated settings explain the missing service',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const TrackerSettingsScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Not configured'), findsOneWidget);
    expect(find.text('ANILIST_CLIENT_ID'), findsOneWidget);

    await tester.pumpWidget(testApp(const DiscordSettingsScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Not configured'), findsOneWidget);
    expect(find.text('DISCORD_CLIENT_ID'), findsOneWidget);

    await tester.pumpWidget(testApp(const PairTvScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Not configured'), findsOneWidget);
    expect(find.text('SUPABASE_URL'), findsOneWidget);

    await tester.pumpWidget(testApp(const StreamingServicesScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Streaming services'), findsOneWidget);
    expect(find.textContaining('Browsing only'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);

    await tester.pumpWidget(testApp(const TorrentSettingsScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Unavailable'), findsWidgets);

    await tester.pumpWidget(testApp(const DonateScreen(), settings));
    await tester.pumpAndSettle();
    expect(
      find.text('Donations are not available in this build'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('navigation preview is fixed and Home rows stay editable',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const NavigationBarScreen(), settings));
    await tester.pumpAndSettle();
    expect(
        find.text('Home is shown selected for preview only.'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-preview')), findsOneWidget);
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('nav-tab-profile')),
      const ValueKey<String>('settings-page-Navigation bar'),
    );
    for (final String id in <String>[
      'home',
      'myList',
      'tokens',
      'profile',
    ]) {
      expect(
        find.byKey(ValueKey<String>('nav-tab-$id')),
        findsOneWidget,
        reason: id,
      );
    }

    await tester.pumpWidget(testApp(const CustomiseHomeScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Hero carousel'), findsOneWidget);
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('customise-home-type')),
      findsOneWidget,
    );
    await scrollUntilFound(
      tester,
      find.text('Trending Now'),
      const ValueKey<String>('settings-page-Customise Home'),
    );
    expect(find.text('Trending Now'), findsOneWidget);
    await scrollUntilFound(
      tester,
      find.text('Top Rated'),
      const ValueKey<String>('settings-page-Customise Home'),
    );
    expect(find.text('Top Rated'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('player editor fixes transport controls and optional tracks',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const PlayerControlsScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Play / pause'), findsOneWidget);
    expect(find.text('Seek bar'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('control-subtitles')),
      const ValueKey<String>('settings-page-Player controls'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('control-subtitles')));
    await tester.pumpAndSettle();
    expect(settings.showSubtitlesControl, isFalse);
    await tester.tap(find.byKey(const ValueKey<String>('control-audio')));
    await tester.pumpAndSettle();
    expect(settings.showAudioControl, isFalse);

    await scrollUntilFound(
      tester,
      find.text('Quality'),
      const ValueKey<String>('settings-page-Player controls'),
    );
    expect(find.text('Quality'), findsOneWidget);
    expect(find.text('Cast'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('companion, accessibility and notifications stay local',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(
      testApp(const CompanionArtworkScreen(), settings),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('companion-toggle')));
    await tester.pumpAndSettle();
    expect(settings.companionEnabled, isFalse);
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('artwork-toggle')),
      const ValueKey<String>('settings-page-Companion and artwork'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('artwork-toggle')));
    await tester.pumpAndSettle();
    expect(settings.decorativeArtwork, isTrue);

    await tester.pumpWidget(testApp(const AccessibilityScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Platform scale'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('accessibility-reduced-motion')),
    );
    await tester.pumpAndSettle();
    expect(settings.reduceMotion, isTrue);

    await tester.pumpWidget(
      testApp(const NotificationSettingsScreen(), settings),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not configured'), findsOneWidget);
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('notification-accountSecurity')),
      const ValueKey<String>('settings-page-Notification settings'),
    );
    final SwitchListTile locked = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey<String>('notification-accountSecurity')),
    );
    expect(locked.value, isTrue);
    expect(locked.onChanged, isNull);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('notification-newEpisodes')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('notification-newEpisodes')),
    );
    await tester.pumpAndSettle();
    expect(
      settings.isNotificationEnabled(NotificationCategory.newEpisodes),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
