import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/app_route.dart';

void main() {
  test('catalogue covers every enum value exactly once', () {
    expect(appRouteCatalog.length, AppRoute.values.length);
    expect(appRouteCatalog.length, 66);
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
    expect(ids, contains('S65'));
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

  test('root tabs match the default dock', () {
    expect(rootTabRoutes, <AppRoute>[
      AppRoute.s04Home,
      AppRoute.s05Search,
      AppRoute.s06MyList,
      AppRoute.s40Settings,
    ]);
    expect(dockTabInfos.length, 4);
    for (final DockTabInfo tab in dockTabInfos) {
      expect(rootTabRoutes, contains(tab.route));
      expect(dockTabById(tab.id), same(tab));
      expect(dockTabByRoute(tab.route), same(tab));
    }
  });

  test('implemented routes are the Phase 1 screens', () {
    final Set<AppRoute> implemented = appRouteCatalog.values
        .where((AppRouteInfo info) => info.implemented)
        .map((AppRouteInfo info) => info.route)
        .toSet();
    expect(implemented, <AppRoute>{
      AppRoute.s04Home,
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
    });
  });

  test('settings root links to every Phase 1 settings destination', () {
    final List<AppRoute> edges = AppRoute.s40Settings.edges;
    expect(edges, contains(AppRoute.s41Appearance));
    expect(edges, contains(AppRoute.s42AppFace));
    expect(edges, contains(AppRoute.s43NavigationBar));
    expect(edges, contains(AppRoute.s44CustomiseHome));
    expect(edges, contains(AppRoute.s45PosterCards));
    expect(edges, contains(AppRoute.s46PlayerControls));
    expect(edges, contains(AppRoute.s47ReaderSettings));
    expect(edges, contains(AppRoute.s49DownloadLocation));
    expect(edges, contains(AppRoute.s50TorrentSettings));
    expect(edges, contains(AppRoute.s51TrackerSettings));
    expect(edges, contains(AppRoute.s52StreamingServices));
    expect(edges, contains(AppRoute.s53Discord));
    expect(edges, contains(AppRoute.s54Backup));
    expect(edges, contains(AppRoute.s55Contributors));
    expect(edges, contains(AppRoute.s57PairTv));
  });
}
