import 'package:flutter/material.dart';

import '../../features/home/home_screen.dart';
import '../../features/profiles/profile_picker_screen.dart';
import '../../features/settings/app_face_screen.dart';
import '../../features/settings/appearance_screen.dart';
import '../../features/settings/backup_screen.dart';
import '../../features/settings/companion_artwork_screen.dart';
import '../../features/settings/contributors_screen.dart';
import '../../features/settings/customise_home_screen.dart';
import '../../features/settings/discord_settings_screen.dart';
import '../../features/settings/donate_screen.dart';
import '../../features/settings/download_location_screen.dart';
import '../../features/settings/navigation_bar_screen.dart';
import '../../features/settings/notification_settings_screen.dart';
import '../../features/settings/pair_tv_screen.dart';
import '../../features/settings/player_controls_screen.dart';
import '../../features/settings/poster_cards_screen.dart';
import '../../features/settings/reader_settings_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/streaming_services_screen.dart';
import '../../features/settings/tap_zones_screen.dart';
import '../../features/settings/torrent_settings_screen.dart';
import '../../features/settings/tracker_settings_screen.dart';
import '../../features/settings/accessibility_screen.dart';
import '../../features/startup/boot_error_screen.dart';
import '../../features/startup/splash_screen.dart';
import 'app_route.dart';
import 'root_shell.dart';
import 'route_stub_screen.dart';

/// Single navigation entry point for Phase 1.
///
/// Root tabs are selected in the shell when visible; every other route is a
/// MaterialPageRoute, matching the handoff’s “no named routes” rule.
class AppNavigator {
  AppNavigator._();

  static void push(BuildContext context, AppRoute route) {
    if (route.isRootTab) {
      final RootShellState? shell = RootShell.rootShellKey.currentState;
      if (shell != null && shell.select(route)) {
        return;
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screenFor(route)),
    );
  }

  static Widget screenFor(AppRoute route) {
    switch (route) {
      case AppRoute.s01Splash:
        return const SplashScreen();
      case AppRoute.s03BootError:
        return const BootErrorScreen();
      case AppRoute.s04Home:
        return const HomeScreen();
      case AppRoute.s37ProfilePicker:
        return const ProfilePickerScreen();
      case AppRoute.s40Settings:
        return const SettingsScreen();
      case AppRoute.s41Appearance:
        return const AppearanceScreen();
      case AppRoute.s42AppFace:
        return const AppFaceScreen();
      case AppRoute.s43NavigationBar:
        return const NavigationBarScreen();
      case AppRoute.s44CustomiseHome:
        return const CustomiseHomeScreen();
      case AppRoute.s45PosterCards:
        return const PosterCardsScreen();
      case AppRoute.s46PlayerControls:
        return const PlayerControlsScreen();
      case AppRoute.s47ReaderSettings:
        return const ReaderSettingsScreen();
      case AppRoute.s48TapZones:
        return const TapZonesScreen();
      case AppRoute.s49DownloadLocation:
        return const DownloadLocationScreen();
      case AppRoute.s50TorrentSettings:
        return const TorrentSettingsScreen();
      case AppRoute.s51TrackerSettings:
        return const TrackerSettingsScreen();
      case AppRoute.s52StreamingServices:
        return const StreamingServicesScreen();
      case AppRoute.s53Discord:
        return const DiscordSettingsScreen();
      case AppRoute.s54Backup:
        return const BackupScreen();
      case AppRoute.s55Contributors:
        return const ContributorsScreen();
      case AppRoute.s56Donate:
        return const DonateScreen();
      case AppRoute.s57PairTv:
        return const PairTvScreen();
      case AppRoute.s85CompanionArtwork:
        return const CompanionArtworkScreen();
      case AppRoute.s86Accessibility:
        return const AccessibilityScreen();
      case AppRoute.s87Notifications:
        return const NotificationSettingsScreen();
      default:
        return RouteStubScreen(route: route);
    }
  }
}
