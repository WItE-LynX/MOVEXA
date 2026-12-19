import 'package:flutter/material.dart';

import '../../features/auth/account_screen.dart';
import '../ui/guest_login_gate.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profiles/edit_profile_screen.dart';
import '../../features/profiles/profile_home_screen.dart';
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
import '../../features/settings/streaming_provider_screen.dart';
import '../../features/settings/tap_zones_screen.dart';
import '../../features/settings/torrent_settings_screen.dart';
import '../../features/settings/tracker_settings_screen.dart';
import '../../features/settings/accessibility_screen.dart';
import '../../features/discovery/genres_screen.dart';
import '../../features/discovery/lists_hub_screen.dart';
import '../../features/discovery/schedule_screen.dart';
import '../../features/discovery/search_screen.dart';
import '../../features/library/downloads_screen.dart';
import '../../features/library/history_screen.dart';
import '../../features/library/my_list_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/catalogue/data/mock_providers.dart';
import '../../features/settings/import_export_screen.dart';
import '../../features/sources/ecosystem_sources_screen.dart';
import '../../features/sources/providers_hub_screen.dart';
import '../../features/sources/source_health_screen.dart';
import '../../features/sources/source_priority_screen.dart';
import '../../features/sources/source_settings_screen.dart';
import '../../features/sources/sources_screen.dart';
import '../../features/settings/privacy_centre_screen.dart';
import '../../features/startup/boot_error_screen.dart';
import '../../features/startup/onboarding_screen.dart';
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
      MaterialPageRoute<void>(
        settings: RouteSettings(name: route.name),
        builder: (_) => screenFor(route),
      ),
    );
  }

  /// Pushes a concrete Phase 3 screen that carries a local fixture argument.
  static void pushScreen(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: screen.runtimeType.toString()),
        builder: (_) => screen,
      ),
    );
  }

  static Widget screenFor(AppRoute route) {
    switch (route) {
      case AppRoute.s01Splash:
        return const SplashScreen();
      case AppRoute.s02Onboarding:
        return const OnboardingScreen();
      case AppRoute.s03BootError:
        return const BootErrorScreen();
      case AppRoute.s04Home:
        return const HomeScreen();
      case AppRoute.s05Search:
        return const SearchScreen();
      case AppRoute.s06MyList:
        return const GuestAccountGate(
          title: 'Log in to view My List',
          message: 'Guest mode keeps one local profile on this device. Log in '
              'to open your saved titles, history and custom lists.',
          icon: Icons.bookmark_border_rounded,
          child: MyListScreen(),
        );
      case AppRoute.s07Downloads:
        return const DownloadsScreen();
      case AppRoute.s08History:
        return const HistoryScreen();
      case AppRoute.s09Schedule:
        return const ScheduleScreen();
      case AppRoute.s10Genres:
        return const GenresScreen();
      case AppRoute.s13ListsHub:
        return const ListsHubScreen();
      case AppRoute.s15ProvidersHub:
        return const ProvidersHubScreen();
      case AppRoute.s16Sources:
        return const SourcesScreen();
      case AppRoute.s17BuiltInSources:
        return const EcosystemSourcesScreen(ecosystemId: 'movexa');
      case AppRoute.s18CloudStreamSources:
        return const EcosystemSourcesScreen(ecosystemId: 'cloudstream');
      case AppRoute.s19AniyomiSources:
        return const EcosystemSourcesScreen(ecosystemId: 'aniyomi');
      case AppRoute.s20MihonSources:
        return const EcosystemSourcesScreen(ecosystemId: 'mihon');
      case AppRoute.s21MangayomiSources:
        return const EcosystemSourcesScreen(ecosystemId: 'mangayomi');
      case AppRoute.s22LnReaderSources:
        return const EcosystemSourcesScreen(ecosystemId: 'lnreader');
      case AppRoute.s25SourceSettings:
        return const SourceSettingsScreen();
      case AppRoute.s27SourcePriority:
        return const SourcePriorityScreen();
      case AppRoute.s28SourceHealth:
        return const SourceHealthScreen();
      case AppRoute.s37ProfilePicker:
        return const ProfilePickerScreen();
      case AppRoute.s38ProfileHome:
        return const GuestAccountGate(
          title: 'Log in to view your profile',
          message: 'Guest mode keeps one local profile on this device. Log in '
              'to open your profile dashboard, stats and account details.',
          icon: Icons.person_outline_rounded,
          child: ProfileHomeScreen(),
        );
      case AppRoute.s44aLogin:
        return const LoginScreen();
      case AppRoute.s77Account:
        return const AccountScreen();
      case AppRoute.s90EditProfile:
        return const EditProfileScreen();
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
      case AppRoute.s91StreamingProvider:
        return StreamingProviderScreen(provider: kStreamingProviders.first);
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
      case AppRoute.s14Subscriptions:
        return const NotificationsScreen();
      case AppRoute.s80PrivacyCentre:
        return const PrivacyCentreScreen();
      case AppRoute.s84ImportExport:
        return const ImportExportScreen();
      default:
        return RouteStubScreen(route: route);
    }
  }
}
