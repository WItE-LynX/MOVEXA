import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/settings/app_face_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:movexa/features/settings/backup_screen.dart';
import 'package:movexa/features/settings/contributors_screen.dart';
import 'package:movexa/features/settings/customise_home_screen.dart';
import 'package:movexa/features/settings/discord_settings_screen.dart';
import 'package:movexa/features/settings/donate_screen.dart';
import 'package:movexa/features/settings/download_location_screen.dart';
import 'package:movexa/features/settings/navigation_bar_screen.dart';
import 'package:movexa/features/settings/pair_tv_screen.dart';
import 'package:movexa/features/settings/player_controls_screen.dart';
import 'package:movexa/features/settings/poster_cards_screen.dart';
import 'package:movexa/features/settings/reader_settings_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/settings/streaming_services_screen.dart';
import 'package:movexa/features/settings/tap_zones_screen.dart';
import 'package:movexa/features/settings/torrent_settings_screen.dart';
import 'package:movexa/features/settings/tracker_settings_screen.dart';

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

    await scrollUntilFound(tester, find.text('Player controls'), settingsScroll);
    expect(find.text('Player controls'), findsOneWidget);
    await scrollUntilFound(tester, find.text('Tracker settings'), settingsScroll);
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

  testWidgets('app face confirmation changes the stored face',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppFaceScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.text('Use the Classic icon?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(settings.appFace, AppFace.defaultFace);

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use Classic'));
    await tester.pumpAndSettle();
    expect(settings.appFace, AppFace.classic);
    expect(
      find.textContaining('Native icon switching arrives in a later phase'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('every Phase 1 settings destination renders without errors',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final List<(Widget, String)> screens = <(Widget, String)>[
      (const AppearanceScreen(), 'Appearance'),
      (const AppFaceScreen(), 'App face'),
      (const NavigationBarScreen(), 'Navigation bar'),
      (const CustomiseHomeScreen(), 'Customise Home'),
      (const PosterCardsScreen(), 'Poster cards'),
      (const PlayerControlsScreen(), 'Player controls'),
      (const ReaderSettingsScreen(), 'Reader settings'),
      (const TapZonesScreen(), 'Tap zones'),
      (const DownloadLocationScreen(), 'Download location'),
      (const TorrentSettingsScreen(), 'Torrent settings'),
      (const TrackerSettingsScreen(), 'Tracker settings'),
      (const StreamingServicesScreen(), 'Streaming services'),
      (const DiscordSettingsScreen(), 'Discord'),
      (const BackupScreen(), 'Backup & Restore'),
      (const ContributorsScreen(), 'Contributors'),
      (const DonateScreen(), 'Donate'),
      (const PairTvScreen(), 'Pair a TV'),
    ];

    for (final (Widget screen, String title) in screens) {
      await tester.pumpWidget(testApp(screen, settings));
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
    expect(find.text('Not available in this build'), findsOneWidget);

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

  testWidgets('navigation and home-row editors reject unsafe removals',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();

    await tester.pumpWidget(testApp(const NavigationBarScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('4 visible tabs · Home is shown selected for preview only'),
        findsOneWidget);

    settings.toggleDockHidden('search');
    settings.toggleDockHidden('myList');
    await tester.pumpAndSettle();
    expect(find.text('2 visible tabs · Home is shown selected for preview only'),
        findsOneWidget);

    await tester.pumpWidget(testApp(const CustomiseHomeScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('Top Rated'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
