import 'package:flutter/material.dart';

/// Complete MOVEXA route catalogue (S01–S87 plus S44A).
///
/// Every entry is transcribed from `03_NAVIGATION_MAP.md`. `implemented` is
/// true only for screens that exist as real widgets; every other route opens
/// [RouteStubScreen] so the proven graph stays navigable.
enum AppRoute {
  s01Splash,
  s02Onboarding,
  s03BootError,
  s04Home,
  s05Search,
  s06MyList,
  s07Downloads,
  s08History,
  s09Schedule,
  s10Genres,
  s11SeeAll,
  s12Person,
  s13ListsHub,
  s14Subscriptions,
  s15ProvidersHub,
  s17BuiltInSources,
  s18CloudStreamSources,
  s19AniyomiSources,
  s20MihonSources,
  s21MangayomiSources,
  s22LnReaderSources,
  s23BrowseSources,
  s24BrowseSource,
  s25SourceSettings,
  s26SourcePrefs,
  s27SourcePriority,
  s28SourceHealth,
  s29Detail,
  s30Trailer,
  s31Player,
  s32DrmPlayer,
  s33TvPlayer,
  s34MangaReader,
  s35NovelReader,
  s36ChapterDownloads,
  s37ProfilePicker,
  s38ProfileHome,
  s39ProfileEditor,
  s90EditProfile,
  s40Settings,
  s41Appearance,
  s42AppFace,
  s43NavigationBar,
  s44CustomiseHome,
  s45PosterCards,
  s46PlayerControls,
  s47ReaderSettings,
  s48TapZones,
  s49DownloadLocation,
  s50TorrentSettings,
  s51TrackerSettings,
  s53Discord,
  s54Backup,
  s55Contributors,
  s56Donate,
  s57PairTv,
  s58TvPair,
  s59SendTrackers,
  s60TvTrackerConnect,
  s61TvSearch,
  s62PhonePlayer,
  s63TvPlayerNative,
  s64NativeSettings,
  s65Toast,
  s72ChatList,
  s77Account,
  s80PrivacyCentre,
  s84ImportExport,
  s74Tokens,
  s85CompanionArtwork,
  s86Accessibility,
  s87Notifications,
  s44aLogin,
}

class AppRouteInfo {
  const AppRouteInfo({
    required this.route,
    required this.id,
    required this.title,
    required this.implemented,
    this.edges = const <AppRoute>[],
    this.dialogs = const <String>[],
  });

  final AppRoute route;
  final String id;
  final String title;
  final bool implemented;
  final List<AppRoute> edges;
  final List<String> dialogs;
}

const Map<AppRoute, AppRouteInfo> appRouteCatalog = <AppRoute, AppRouteInfo>{
  AppRoute.s01Splash: AppRouteInfo(
    route: AppRoute.s01Splash,
    id: 'S01',
    title: 'Splash / app launch',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s02Onboarding,
      AppRoute.s03BootError,
      AppRoute.s37ProfilePicker,
      AppRoute.s04Home,
    ],
  ),
  AppRoute.s02Onboarding: AppRouteInfo(
    route: AppRoute.s02Onboarding,
    id: 'S02',
    title: 'Onboarding',
    implemented: true,
    edges: <AppRoute>[AppRoute.s15ProvidersHub, AppRoute.s37ProfilePicker],
  ),
  AppRoute.s03BootError: AppRouteInfo(
    route: AppRoute.s03BootError,
    id: 'S03',
    title: 'Boot error',
    implemented: true,
    edges: <AppRoute>[AppRoute.s01Splash],
  ),
  AppRoute.s04Home: AppRouteInfo(
    route: AppRoute.s04Home,
    id: 'S04',
    title: 'Home',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s05Search,
      AppRoute.s07Downloads,
      AppRoute.s14Subscriptions,
      AppRoute.s29Detail,
      AppRoute.s11SeeAll,
      AppRoute.s10Genres,
      AppRoute.s13ListsHub,
      AppRoute.s08History,
      AppRoute.s72ChatList,
    ],
    dialogs: <String>['D17', 'D18'],
  ),
  AppRoute.s05Search: AppRouteInfo(
    route: AppRoute.s05Search,
    id: 'S05',
    title: 'Search',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s29Detail,
      AppRoute.s17BuiltInSources,
      AppRoute.s15ProvidersHub,
    ],
    dialogs: <String>['D23'],
  ),
  AppRoute.s06MyList: AppRouteInfo(
    route: AppRoute.s06MyList,
    id: 'S06',
    title: 'My List',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s29Detail,
      AppRoute.s05Search,
      AppRoute.s44aLogin,
    ],
    dialogs: <String>['D03'],
  ),
  AppRoute.s07Downloads: AppRouteInfo(
    route: AppRoute.s07Downloads,
    id: 'S07',
    title: 'Downloads',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s31Player,
      AppRoute.s36ChapterDownloads,
      AppRoute.s49DownloadLocation,
    ],
    dialogs: <String>['D02'],
  ),
  AppRoute.s08History: AppRouteInfo(
    route: AppRoute.s08History,
    id: 'S08',
    title: 'History',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s31Player,
      AppRoute.s34MangaReader,
      AppRoute.s35NovelReader,
    ],
    dialogs: <String>['D04'],
  ),
  AppRoute.s09Schedule: AppRouteInfo(
    route: AppRoute.s09Schedule,
    id: 'S09',
    title: 'Schedule',
    implemented: true,
    edges: <AppRoute>[AppRoute.s29Detail, AppRoute.s05Search],
  ),
  AppRoute.s10Genres: AppRouteInfo(
    route: AppRoute.s10Genres,
    id: 'S10',
    title: 'Genres',
    implemented: true,
    edges: <AppRoute>[AppRoute.s05Search],
  ),
  AppRoute.s11SeeAll: AppRouteInfo(
    route: AppRoute.s11SeeAll,
    id: 'S11',
    title: 'See all',
    implemented: true,
  ),
  AppRoute.s12Person: AppRouteInfo(
    route: AppRoute.s12Person,
    id: 'S12',
    title: 'Person page',
    implemented: true,
    edges: <AppRoute>[AppRoute.s12Person, AppRoute.s29Detail],
  ),
  AppRoute.s13ListsHub: AppRouteInfo(
    route: AppRoute.s13ListsHub,
    id: 'S13',
    title: 'Lists hub',
    implemented: true,
    edges: <AppRoute>[AppRoute.s06MyList, AppRoute.s09Schedule],
  ),
  AppRoute.s14Subscriptions: AppRouteInfo(
    route: AppRoute.s14Subscriptions,
    id: 'S14',
    title: 'Notifications',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s07Downloads,
      AppRoute.s40Settings,
      AppRoute.s80PrivacyCentre,
      AppRoute.s87Notifications,
    ],
  ),
  AppRoute.s15ProvidersHub: AppRouteInfo(
    route: AppRoute.s15ProvidersHub,
    id: 'S15',
    title: 'Providers hub',
    implemented: false,
    edges: <AppRoute>[
      AppRoute.s17BuiltInSources,
      AppRoute.s18CloudStreamSources,
      AppRoute.s19AniyomiSources,
      AppRoute.s20MihonSources,
      AppRoute.s21MangayomiSources,
      AppRoute.s22LnReaderSources,
      AppRoute.s28SourceHealth,
    ],
  ),
  AppRoute.s17BuiltInSources: AppRouteInfo(
    route: AppRoute.s17BuiltInSources,
    id: 'S17',
    title: 'Built-in sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D06', 'D13'],
  ),
  AppRoute.s18CloudStreamSources: AppRouteInfo(
    route: AppRoute.s18CloudStreamSources,
    id: 'S18',
    title: 'CloudStream sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D07', 'D13'],
  ),
  AppRoute.s19AniyomiSources: AppRouteInfo(
    route: AppRoute.s19AniyomiSources,
    id: 'S19',
    title: 'Aniyomi sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D08', 'D13'],
  ),
  AppRoute.s20MihonSources: AppRouteInfo(
    route: AppRoute.s20MihonSources,
    id: 'S20',
    title: 'Mihon sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D09', 'D13'],
  ),
  AppRoute.s21MangayomiSources: AppRouteInfo(
    route: AppRoute.s21MangayomiSources,
    id: 'S21',
    title: 'Mangayomi sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D13'],
  ),
  AppRoute.s22LnReaderSources: AppRouteInfo(
    route: AppRoute.s22LnReaderSources,
    id: 'S22',
    title: 'LNReader sources',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s27SourcePriority],
    dialogs: <String>['D10', 'D13'],
  ),
  AppRoute.s23BrowseSources: AppRouteInfo(
    route: AppRoute.s23BrowseSources,
    id: 'S23',
    title: 'Browse sources',
    implemented: false,
    edges: <AppRoute>[
      AppRoute.s24BrowseSource,
      AppRoute.s05Search,
      AppRoute.s15ProvidersHub,
    ],
  ),
  AppRoute.s24BrowseSource: AppRouteInfo(
    route: AppRoute.s24BrowseSource,
    id: 'S24',
    title: 'Browse source',
    implemented: false,
    edges: <AppRoute>[AppRoute.s29Detail, AppRoute.s11SeeAll],
  ),
  AppRoute.s25SourceSettings: AppRouteInfo(
    route: AppRoute.s25SourceSettings,
    id: 'S25',
    title: 'Source settings',
    implemented: false,
    edges: <AppRoute>[
      AppRoute.s26SourcePrefs,
      AppRoute.s27SourcePriority,
      AppRoute.s64NativeSettings,
    ],
  ),
  AppRoute.s26SourcePrefs: AppRouteInfo(
    route: AppRoute.s26SourcePrefs,
    id: 'S26',
    title: 'Source prefs',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings],
  ),
  AppRoute.s27SourcePriority: AppRouteInfo(
    route: AppRoute.s27SourcePriority,
    id: 'S27',
    title: 'Source priority',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s17BuiltInSources],
  ),
  AppRoute.s28SourceHealth: AppRouteInfo(
    route: AppRoute.s28SourceHealth,
    id: 'S28',
    title: 'Source health',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings, AppRoute.s17BuiltInSources],
  ),
  AppRoute.s29Detail: AppRouteInfo(
    route: AppRoute.s29Detail,
    id: 'S29',
    title: 'Title detail',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s31Player,
      AppRoute.s32DrmPlayer,
      AppRoute.s33TvPlayer,
      AppRoute.s30Trailer,
      AppRoute.s29Detail,
      AppRoute.s12Person,
      AppRoute.s34MangaReader,
      AppRoute.s35NovelReader,
    ],
    dialogs: <String>[
      'D16',
      'D18',
      'D19',
      'D20',
      'D21',
      'D22',
      'D24',
      'D25',
      'D26',
      'D27',
      'D30',
    ],
  ),
  AppRoute.s30Trailer: AppRouteInfo(
    route: AppRoute.s30Trailer,
    id: 'S30',
    title: 'Trailer',
    implemented: true,
  ),
  AppRoute.s31Player: AppRouteInfo(
    route: AppRoute.s31Player,
    id: 'S31',
    title: 'Player (Flutter)',
    implemented: false,
    edges: <AppRoute>[AppRoute.s62PhonePlayer],
    dialogs: <String>['D24', 'D28', 'D29'],
  ),
  AppRoute.s32DrmPlayer: AppRouteInfo(
    route: AppRoute.s32DrmPlayer,
    id: 'S32',
    title: 'DRM player',
    implemented: false,
    dialogs: <String>['D27'],
  ),
  AppRoute.s33TvPlayer: AppRouteInfo(
    route: AppRoute.s33TvPlayer,
    id: 'S33',
    title: 'TV EXO player',
    implemented: false,
    edges: <AppRoute>[AppRoute.s63TvPlayerNative],
    dialogs: <String>['D24'],
  ),
  AppRoute.s34MangaReader: AppRouteInfo(
    route: AppRoute.s34MangaReader,
    id: 'S34',
    title: 'Manga reader',
    implemented: true,
    edges: <AppRoute>[AppRoute.s47ReaderSettings],
  ),
  AppRoute.s35NovelReader: AppRouteInfo(
    route: AppRoute.s35NovelReader,
    id: 'S35',
    title: 'Novel reader',
    implemented: true,
    edges: <AppRoute>[AppRoute.s47ReaderSettings],
  ),
  AppRoute.s36ChapterDownloads: AppRouteInfo(
    route: AppRoute.s36ChapterDownloads,
    id: 'S36',
    title: 'Chapter downloads',
    implemented: true,
    edges: <AppRoute>[AppRoute.s35NovelReader],
    dialogs: <String>['D02'],
  ),
  AppRoute.s37ProfilePicker: AppRouteInfo(
    route: AppRoute.s37ProfilePicker,
    id: 'S37',
    title: 'Profile picker',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s39ProfileEditor,
      AppRoute.s38ProfileHome,
      AppRoute.s04Home,
    ],
    dialogs: <String>['D11', 'D12'],
  ),
  AppRoute.s38ProfileHome: AppRouteInfo(
    route: AppRoute.s38ProfileHome,
    id: 'S38',
    title: 'Profile home',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s40Settings,
      AppRoute.s37ProfilePicker,
      AppRoute.s90EditProfile,
      AppRoute.s57PairTv,
      AppRoute.s06MyList,
    ],
  ),
  AppRoute.s39ProfileEditor: AppRouteInfo(
    route: AppRoute.s39ProfileEditor,
    id: 'S39',
    title: 'Profile editor',
    implemented: false,
    edges: <AppRoute>[AppRoute.s37ProfilePicker],
    dialogs: <String>['D11'],
  ),
  AppRoute.s90EditProfile: AppRouteInfo(
    route: AppRoute.s90EditProfile,
    id: 'S90',
    title: 'Edit profile',
    implemented: true,
    edges: <AppRoute>[AppRoute.s38ProfileHome],
    dialogs: <String>['D11'],
  ),
  AppRoute.s40Settings: AppRouteInfo(
    route: AppRoute.s40Settings,
    id: 'S40',
    title: 'Settings',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s41Appearance,
      AppRoute.s42AppFace,
      AppRoute.s43NavigationBar,
      AppRoute.s44CustomiseHome,
      AppRoute.s45PosterCards,
      AppRoute.s46PlayerControls,
      AppRoute.s47ReaderSettings,
      AppRoute.s49DownloadLocation,
      AppRoute.s50TorrentSettings,
      AppRoute.s51TrackerSettings,
      AppRoute.s53Discord,
      AppRoute.s54Backup,
      AppRoute.s55Contributors,
      AppRoute.s15ProvidersHub,
      AppRoute.s08History,
      AppRoute.s07Downloads,
      AppRoute.s27SourcePriority,
      AppRoute.s28SourceHealth,
      AppRoute.s57PairTv,
      AppRoute.s85CompanionArtwork,
      AppRoute.s86Accessibility,
      AppRoute.s87Notifications,
      AppRoute.s77Account,
      AppRoute.s80PrivacyCentre,
      AppRoute.s84ImportExport,
      AppRoute.s74Tokens,
    ],
  ),
  AppRoute.s41Appearance: AppRouteInfo(
    route: AppRoute.s41Appearance,
    id: 'S41',
    title: 'Appearance',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s42AppFace: AppRouteInfo(
    route: AppRoute.s42AppFace,
    id: 'S42',
    title: 'App icon & launch',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
    dialogs: <String>['D05'],
  ),
  AppRoute.s43NavigationBar: AppRouteInfo(
    route: AppRoute.s43NavigationBar,
    id: 'S43',
    title: 'Navigation bar',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s44CustomiseHome: AppRouteInfo(
    route: AppRoute.s44CustomiseHome,
    id: 'S44',
    title: 'Customise Home',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s45PosterCards: AppRouteInfo(
    route: AppRoute.s45PosterCards,
    id: 'S45',
    title: 'Poster cards',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s46PlayerControls: AppRouteInfo(
    route: AppRoute.s46PlayerControls,
    id: 'S46',
    title: 'Player controls editor',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s47ReaderSettings: AppRouteInfo(
    route: AppRoute.s47ReaderSettings,
    id: 'S47',
    title: 'Reader settings',
    implemented: true,
    edges: <AppRoute>[AppRoute.s48TapZones, AppRoute.s40Settings],
  ),
  AppRoute.s48TapZones: AppRouteInfo(
    route: AppRoute.s48TapZones,
    id: 'S48',
    title: 'Tap zones',
    implemented: true,
    edges: <AppRoute>[AppRoute.s47ReaderSettings],
  ),
  AppRoute.s49DownloadLocation: AppRouteInfo(
    route: AppRoute.s49DownloadLocation,
    id: 'S49',
    title: 'Download location',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s50TorrentSettings: AppRouteInfo(
    route: AppRoute.s50TorrentSettings,
    id: 'S50',
    title: 'Torrent settings',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s51TrackerSettings: AppRouteInfo(
    route: AppRoute.s51TrackerSettings,
    id: 'S51',
    title: 'Tracker settings',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
    dialogs: <String>['D14'],
  ),
  AppRoute.s53Discord: AppRouteInfo(
    route: AppRoute.s53Discord,
    id: 'S53',
    title: 'Discord',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
    dialogs: <String>['D14'],
  ),
  AppRoute.s54Backup: AppRouteInfo(
    route: AppRoute.s54Backup,
    id: 'S54',
    title: 'Backup',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s55Contributors: AppRouteInfo(
    route: AppRoute.s55Contributors,
    id: 'S55',
    title: 'Contributors',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s56Donate: AppRouteInfo(
    route: AppRoute.s56Donate,
    id: 'S56',
    title: 'Donate',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings],
  ),
  AppRoute.s57PairTv: AppRouteInfo(
    route: AppRoute.s57PairTv,
    id: 'S57',
    title: 'Pair a TV',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s58TvPair,
      AppRoute.s59SendTrackers,
      AppRoute.s40Settings,
    ],
    dialogs: <String>['D15'],
  ),
  AppRoute.s58TvPair: AppRouteInfo(
    route: AppRoute.s58TvPair,
    id: 'S58',
    title: 'TV pair',
    implemented: false,
    edges: <AppRoute>[AppRoute.s57PairTv],
    dialogs: <String>['D21'],
  ),
  AppRoute.s59SendTrackers: AppRouteInfo(
    route: AppRoute.s59SendTrackers,
    id: 'S59',
    title: 'Send trackers to TV',
    implemented: false,
    edges: <AppRoute>[AppRoute.s58TvPair, AppRoute.s57PairTv],
  ),
  AppRoute.s60TvTrackerConnect: AppRouteInfo(
    route: AppRoute.s60TvTrackerConnect,
    id: 'S60',
    title: 'TV tracker connect',
    implemented: false,
    edges: <AppRoute>[AppRoute.s58TvPair],
  ),
  AppRoute.s61TvSearch: AppRouteInfo(
    route: AppRoute.s61TvSearch,
    id: 'S61',
    title: 'TV search input',
    implemented: false,
    edges: <AppRoute>[AppRoute.s29Detail, AppRoute.s04Home],
  ),
  AppRoute.s62PhonePlayer: AppRouteInfo(
    route: AppRoute.s62PhonePlayer,
    id: 'S62',
    title: 'Phone player',
    implemented: false,
    edges: <AppRoute>[AppRoute.s31Player, AppRoute.s65Toast],
  ),
  AppRoute.s63TvPlayerNative: AppRouteInfo(
    route: AppRoute.s63TvPlayerNative,
    id: 'S63',
    title: 'TV player',
    implemented: false,
    edges: <AppRoute>[AppRoute.s33TvPlayer, AppRoute.s65Toast],
  ),
  AppRoute.s64NativeSettings: AppRouteInfo(
    route: AppRoute.s64NativeSettings,
    id: 'S64',
    title: 'Native settings activities',
    implemented: false,
    edges: <AppRoute>[AppRoute.s25SourceSettings],
  ),
  AppRoute.s65Toast: AppRouteInfo(
    route: AppRoute.s65Toast,
    id: 'S65',
    title: 'Toast',
    implemented: false,
  ),
  AppRoute.s72ChatList: AppRouteInfo(
    route: AppRoute.s72ChatList,
    id: 'S72',
    title: 'Chat list',
    implemented: false,
  ),
  AppRoute.s77Account: AppRouteInfo(
    route: AppRoute.s77Account,
    id: 'S77',
    title: 'Account and sign-in',
    implemented: false,
    edges: <AppRoute>[AppRoute.s37ProfilePicker, AppRoute.s40Settings],
  ),
  AppRoute.s74Tokens: AppRouteInfo(
    route: AppRoute.s74Tokens,
    id: 'S74',
    title: 'Tokens and Premium (DEV)',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings, AppRoute.s77Account],
  ),
  AppRoute.s80PrivacyCentre: AppRouteInfo(
    route: AppRoute.s80PrivacyCentre,
    id: 'S80',
    title: 'Privacy Centre',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s40Settings,
      AppRoute.s84ImportExport,
      AppRoute.s90EditProfile,
    ],
  ),
  AppRoute.s84ImportExport: AppRouteInfo(
    route: AppRoute.s84ImportExport,
    id: 'S84',
    title: 'Library import and export',
    implemented: true,
    edges: <AppRoute>[AppRoute.s40Settings, AppRoute.s54Backup],
  ),
  AppRoute.s85CompanionArtwork: AppRouteInfo(
    route: AppRoute.s85CompanionArtwork,
    id: 'S85',
    title: 'Companion and artwork',
    implemented: true,
    edges: <AppRoute>[AppRoute.s41Appearance],
  ),
  AppRoute.s86Accessibility: AppRouteInfo(
    route: AppRoute.s86Accessibility,
    id: 'S86',
    title: 'Accessibility',
    implemented: true,
    edges: <AppRoute>[
      AppRoute.s40Settings,
      AppRoute.s41Appearance,
      AppRoute.s46PlayerControls,
    ],
  ),
  AppRoute.s87Notifications: AppRouteInfo(
    route: AppRoute.s87Notifications,
    id: 'S87',
    title: 'Notification settings',
    implemented: true,
    edges: <AppRoute>[AppRoute.s14Subscriptions, AppRoute.s40Settings],
  ),
  AppRoute.s44aLogin: AppRouteInfo(
    route: AppRoute.s44aLogin,
    id: 'S44A',
    title: 'Login screen',
    implemented: false,
    edges: <AppRoute>[AppRoute.s06MyList],
  ),
};

extension AppRouteInfoX on AppRoute {
  AppRouteInfo get info => appRouteCatalog[this]!;
  String get id => info.id;
  String get title => info.title;
  bool get implemented => info.implemented;
  List<AppRoute> get edges => info.edges;
  List<String> get dialogs => info.dialogs;
  bool get isRootTab => rootTabRoutes.contains(this);
}

const List<AppRoute> rootTabRoutes = <AppRoute>[
  AppRoute.s04Home,
  AppRoute.s06MyList,
  AppRoute.s74Tokens,
  AppRoute.s38ProfileHome,
];

/// Metadata for the four fixed Phase 2.2 dock tabs.
///
/// Batch A2 CR-36 replaces the old Sources tab with the Tokens tab (S74), so
/// the dock is Home, My List, Tokens, Profile plus the separate round
/// section-switcher. Tabs cannot be hidden or reordered.
class DockTabInfo {
  const DockTabInfo({
    required this.id,
    required this.label,
    required this.route,
    this.asset,
    this.icon,
  }) : assert(asset != null || icon != null);

  final String id;
  final String label;
  final AppRoute route;
  final String? asset;

  /// Bundled Material/Cupertino icons are allowed by U21.
  final IconData? icon;
}

const List<DockTabInfo> dockTabInfos = <DockTabInfo>[
  DockTabInfo(
    id: 'home',
    label: 'Home',
    icon: Icons.home_rounded,
    route: AppRoute.s04Home,
  ),
  DockTabInfo(
    id: 'myList',
    label: 'My List',
    icon: Icons.bookmark_border_rounded,
    route: AppRoute.s06MyList,
  ),
  DockTabInfo(
    id: 'tokens',
    label: 'Tokens',
    icon: Icons.workspace_premium_rounded,
    route: AppRoute.s74Tokens,
  ),
  DockTabInfo(
    id: 'profile',
    label: 'Profile',
    icon: Icons.person_rounded,
    route: AppRoute.s38ProfileHome,
  ),
];

DockTabInfo? dockTabById(String id) {
  for (final DockTabInfo tab in dockTabInfos) {
    if (tab.id == id) return tab;
  }
  return null;
}

DockTabInfo? dockTabByRoute(AppRoute route) {
  for (final DockTabInfo tab in dockTabInfos) {
    if (tab.route == route) return tab;
  }
  return null;
}
