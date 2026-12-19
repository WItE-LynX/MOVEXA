import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/app_route.dart';

void main() {
  test('catalogue covers every enum value exactly once', () {
    expect(appRouteCatalog.length, AppRoute.values.length);
    expect(appRouteCatalog.length, 59);
    for (final AppRoute route in AppRoute.values) {
      expect(appRouteCatalog.containsKey(route), isTrue, reason: route.name);
    }
  });

  test('screen ids are unique and match the S-number format', () {
    final Set<String> ids = <String>{};
    final RegExp pattern = RegExp(r'^S\d{2}A?$');
    for (final AppRouteInfo info in appRouteCatalog.values) {
      expect(pattern.hasMatch(info.id), isTrue, reason: info.id);
      expect(ids.add(info.id), isTrue, reason: 'duplicate ${info.id}');
    }
    expect(ids, contains('S44A'));
    expect(ids, contains('S77'));
    expect(ids, isNot(contains('S65')));
    expect(ids, contains('S85'));
    expect(ids, contains('S87'));
  });

  test('every navigation edge points at a catalogued route', () {
    for (final AppRouteInfo info in appRouteCatalog.values) {
      for (final AppRoute edge in info.edges) {
        expect(
          appRouteCatalog.containsKey(edge),
          isTrue,
          reason: '${info.id} -> ${edge.name}',
        );
      }
    }
  });

  test('root tabs match the four-tab reference dock', () {
    expect(rootTabRoutes, <AppRoute>[
      AppRoute.s04Home,
      AppRoute.s06MyList,
      AppRoute.s16Sources,
      AppRoute.s38ProfileHome,
    ]);
    expect(dockTabInfos.length, 4);
    expect(
      dockTabInfos.map((DockTabInfo tab) => tab.id),
      <String>['home', 'myList', 'sources', 'profile'],
    );
    for (final DockTabInfo tab in dockTabInfos) {
      expect(rootTabRoutes, contains(tab.route));
      expect(dockTabById(tab.id), same(tab));
      expect(dockTabByRoute(tab.route), same(tab));
      expect(tab.asset != null || tab.icon != null, isTrue);
    }
    expect(dockTabById('profile')!.icon, isNotNull);
  });

  test('implemented routes are the Phase 2 and Phase 3 screens', () {
    final Set<AppRoute> implemented = appRouteCatalog.values
        .where((AppRouteInfo info) => info.implemented)
        .map((AppRouteInfo info) => info.route)
        .toSet();
    expect(implemented, <AppRoute>{
      AppRoute.s01Splash,
      AppRoute.s02Onboarding,
      AppRoute.s03BootError,
      AppRoute.s04Home,
      AppRoute.s05Search,
      AppRoute.s06MyList,
      AppRoute.s07Downloads,
      AppRoute.s08History,
      AppRoute.s09Schedule,
      AppRoute.s10Genres,
      AppRoute.s11SeeAll,
      AppRoute.s12Person,
      AppRoute.s13ListsHub,
      AppRoute.s15ProvidersHub,
      AppRoute.s16Sources,
      AppRoute.s17BuiltInSources,
      AppRoute.s18CloudStreamSources,
      AppRoute.s19AniyomiSources,
      AppRoute.s20MihonSources,
      AppRoute.s21MangayomiSources,
      AppRoute.s22LnReaderSources,
      AppRoute.s25SourceSettings,
      AppRoute.s27SourcePriority,
      AppRoute.s28SourceHealth,
      AppRoute.s29Detail,
      AppRoute.s30Trailer,
      AppRoute.s34MangaReader,
      AppRoute.s35NovelReader,
      AppRoute.s36ChapterDownloads,
      AppRoute.s37ProfilePicker,
      AppRoute.s38ProfileHome,
      AppRoute.s90EditProfile,
      AppRoute.s40Settings,
      AppRoute.s41Appearance,
      AppRoute.s42AppFace,
      AppRoute.s43NavigationBar,
      AppRoute.s44CustomiseHome,
      AppRoute.s45PosterCards,
      AppRoute.s46PlayerControls,
      AppRoute.s47ReaderSettings,
      AppRoute.s48TapZones,
      AppRoute.s49DownloadLocation,
      AppRoute.s50TorrentSettings,
      AppRoute.s51TrackerSettings,
      AppRoute.s52StreamingServices,
      AppRoute.s53Discord,
      AppRoute.s54Backup,
      AppRoute.s55Contributors,
      AppRoute.s56Donate,
      AppRoute.s57PairTv,
      AppRoute.s85CompanionArtwork,
      AppRoute.s86Accessibility,
      AppRoute.s87Notifications,
      AppRoute.s14Subscriptions,
      AppRoute.s80PrivacyCentre,
      AppRoute.s84ImportExport,
      AppRoute.s91StreamingProvider,
      AppRoute.s77Account,
      AppRoute.s44aLogin,
    });
    expect(AppRoute.s44aLogin.implemented, isTrue);
    expect(AppRoute.s77Account.implemented, isTrue);
  });

  test('settings root links to every Phase 2 settings destination', () {
    final List<AppRoute> edges = AppRoute.s40Settings.edges;
    for (final AppRoute route in <AppRoute>[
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
      AppRoute.s52StreamingServices,
      AppRoute.s25SourceSettings,
      AppRoute.s53Discord,
      AppRoute.s54Backup,
      AppRoute.s55Contributors,
      AppRoute.s57PairTv,
      AppRoute.s85CompanionArtwork,
      AppRoute.s86Accessibility,
      AppRoute.s87Notifications,
      AppRoute.s77Account,
      AppRoute.s80PrivacyCentre,
      AppRoute.s84ImportExport,
    ]) {
      expect(edges, contains(route), reason: route.name);
    }
  });
}
