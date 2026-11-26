import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults match the Phase 1 decisions', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.amoled, isFalse);
    expect(settings.accent, AppAccents.options.first.color);
    expect(settings.fontFamily, 'System');
    expect(settings.reduceMotion, isFalse);
    expect(settings.appFace, AppFace.defaultFace);
    expect(settings.dockOrder, <String>['home', 'search', 'myList', 'settings']);
    expect(settings.visibleDockOrder.length, 4);
    expect(settings.homeRowsOrder, <String>[
      'continue',
      'trending',
      'popular',
      'recent',
      'topRated',
    ]);
    expect(settings.posterStyle, PosterStyle.poster);
    expect(settings.showPosterTitle, isTrue);
    expect(settings.showPosterRating, isTrue);
    expect(settings.playerControls.length, 8);
    expect(settings.mangaDirection, MangaDirection.vertical);
    expect(settings.mangaFit, ReaderFit.width);
    expect(settings.mangaTheme, ReaderTheme.dark);
    expect(settings.novelFontSize, 16);
    expect(settings.novelLineHeight, 1.5);
    expect(settings.novelTheme, ReaderTheme.dark);
    expect(settings.tapLeft, TapAction.previousPage);
    expect(settings.tapCenter, TapAction.toggleControls);
    expect(settings.tapRight, TapAction.nextPage);
    expect(settings.downloadLocation, 'Download/MOVEXA');
    expect(settings.keepDownloadsPrivate, isTrue);
    expect(settings.parallelDownloads, 1);
    expect(settings.connectionsPerDownload, 1);
    expect(settings.trackerSyncOnStart, isTrue);
    expect(settings.trackerSyncProgress, isTrue);
    expect(settings.discordPresence, isFalse);
  });

  test('dock keeps two tabs and at least one of Home or Settings', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.toggleDockHidden('search'), isTrue);
    expect(settings.toggleDockHidden('myList'), isTrue);
    expect(settings.visibleDockOrder.length, 2);
    expect(settings.toggleDockHidden('home'), isFalse);
    expect(settings.toggleDockHidden('settings'), isFalse);

    expect(settings.toggleDockHidden('myList'), isTrue);
    expect(settings.toggleDockHidden('settings'), isTrue);
    expect(settings.visibleDockOrder, <String>['home', 'myList']);
    expect(settings.toggleDockHidden('home'), isFalse);

    settings.resetDock();
    expect(settings.dockOrder, <String>['home', 'search', 'myList', 'settings']);
    expect(settings.dockHidden, isEmpty);
  });

  test('dock order moves and stops at the ends', () async {
    final AppSettingsController settings = await testSettings();
    settings.moveDockTab(0, 1);
    expect(settings.dockOrder, <String>['search', 'home', 'myList', 'settings']);
    settings.moveDockTab(0, -1);
    expect(settings.dockOrder.first, 'search');
    settings.moveDockTab(3, 1);
    expect(settings.dockOrder.last, 'settings');
  });

  test('home rows keep at least one visible', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.toggleHomeRowHidden('continue'), isTrue);
    expect(settings.toggleHomeRowHidden('trending'), isTrue);
    expect(settings.toggleHomeRowHidden('popular'), isTrue);
    expect(settings.toggleHomeRowHidden('recent'), isTrue);
    expect(settings.toggleHomeRowHidden('topRated'), isFalse);
    settings.resetHomeRows();
    expect(settings.homeRowsHidden, isEmpty);
  });

  test('player controls keep at least one visible and reset', () async {
    final AppSettingsController settings = await testSettings();
    for (final String id in <String>[
      'playPause',
      'seek',
      'speed',
      'subtitles',
      'audio',
      'quality',
      'episodes',
    ]) {
      expect(settings.togglePlayerControlHidden(id), isTrue);
    }
    expect(settings.togglePlayerControlHidden('sleepTimer'), isFalse);
    settings.resetPlayerControls();
    expect(settings.playerControlsHidden, isEmpty);
    expect(settings.playerControls.length, 8);
  });

  test('numeric settings clamp to safe ranges', () async {
    final AppSettingsController settings = await testSettings();
    settings.setNovelFontSize(99);
    expect(settings.novelFontSize, 24);
    settings.setNovelFontSize(1);
    expect(settings.novelFontSize, 12);
    settings.setNovelLineHeight(9);
    expect(settings.novelLineHeight, 2.2);
    settings.setNovelLineHeight(0);
    expect(settings.novelLineHeight, 1.2);
    settings.setParallelDownloads(99);
    expect(settings.parallelDownloads, 4);
    settings.setParallelDownloads(0);
    expect(settings.parallelDownloads, 1);
    settings.setConnectionsPerDownload(99);
    expect(settings.connectionsPerDownload, 8);
    settings.setConnectionsPerDownload(0);
    expect(settings.connectionsPerDownload, 1);
    settings.setDownloadLocation('   ');
    expect(settings.downloadLocation, 'Download/MOVEXA');
    settings.setAccentIndex(99);
    expect(settings.accentIndex, 0);
  });

  test('values persist through the pref prefixes', () async {
    final AppSettingsController settings = await testSettings();
    settings.setAmoled(true);
    settings.setAccentIndex(2);
    settings.setFontFamily('Nunito');
    settings.setReduceMotion(true);
    settings.setAppFace(AppFace.classic);
    settings.setPosterStyle(PosterStyle.wide);
    settings.setShowPosterTitle(false);
    settings.setShowPosterRating(false);
    settings.setDownloadLocation('Movies/MOVEXA');
    settings.setKeepDownloadsPrivate(false);
    settings.setParallelDownloads(3);
    settings.setConnectionsPerDownload(6);
    settings.setNovelFontSize(18);
    settings.setNovelLineHeight(1.8);
    settings.setTapAction(TapZone.left, TapAction.nextPage);
    settings.setTrackerSyncOnStart(false);
    settings.setDiscordPresence(true);
    await Future<void>.delayed(Duration.zero);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('theme_prefs.amoled'), isTrue);
    expect(prefs.getInt('theme_prefs.accent'), 2);
    expect(prefs.getString('theme_prefs.font'), 'Nunito');
    expect(prefs.getBool('theme_prefs.reduceMotion'), isTrue);
    expect(prefs.getString('app_face_prefs.selected'), 'classic');
    expect(prefs.getString('poster_prefs.style'), 'wide');
    expect(prefs.getBool('poster_prefs.showTitle'), isFalse);
    expect(prefs.getBool('poster_prefs.showRating'), isFalse);
    expect(prefs.getString('download_prefs.location'), 'Movies/MOVEXA');
    expect(prefs.getBool('download_prefs.private'), isFalse);
    expect(prefs.getInt('download_prefs.parallel'), 3);
    expect(prefs.getInt('download_prefs.connections'), 6);
    expect(prefs.getDouble('reader_prefs.novelFontSize'), 18);
    expect(prefs.getDouble('reader_prefs.novelLineHeight'), 1.8);
    expect(prefs.getString('zmode_prefs.left'), 'nextPage');
    expect(prefs.getBool('tracker_prefs.syncOnStart'), isFalse);
    expect(prefs.getBool('discord_prefs.presence'), isTrue);

    final AppSettingsController restored = AppSettingsController(prefs);
    expect(restored.amoled, isTrue);
    expect(restored.accentIndex, 2);
    expect(restored.fontFamily, 'Nunito');
    expect(restored.reduceMotion, isTrue);
    expect(restored.appFace, AppFace.classic);
    expect(restored.posterStyle, PosterStyle.wide);
    expect(restored.showPosterTitle, isFalse);
    expect(restored.showPosterRating, isFalse);
    expect(restored.downloadLocation, 'Movies/MOVEXA');
    expect(restored.keepDownloadsPrivate, isFalse);
    expect(restored.parallelDownloads, 3);
    expect(restored.connectionsPerDownload, 6);
    expect(restored.novelFontSize, 18);
    expect(restored.novelLineHeight, 1.8);
    expect(restored.tapLeft, TapAction.nextPage);
    expect(restored.trackerSyncOnStart, isFalse);
    expect(restored.discordPresence, isTrue);
  });

  test('invalid stored values fall back safely', () async {
    final AppSettingsController settings = await testSettings(
      <String, Object>{
        'theme_prefs.accent': 42,
        'theme_prefs.font': 'Comic Sans',
        'app_face_prefs.selected': 'unknown',
        'poster_prefs.style': 'unknown',
        'nav_prefs.order': <String>['home', 'home', 'unknown'],
        'nav_prefs.hidden': <String>['home', 'settings'],
        'home_rows_prefs.order': <String>['trending', 'unknown'],
        'home_rows_prefs.hidden': <String>[
          'continue',
          'trending',
          'popular',
          'recent',
          'topRated',
        ],
        'playback_prefs.controls': <String>['seek', 'seek', 'unknown'],
        'playback_prefs.hidden': <String>[
          'playPause',
          'seek',
          'speed',
          'subtitles',
          'audio',
          'quality',
          'episodes',
          'sleepTimer',
        ],
        'reader_prefs.mangaDirection': 'diagonal',
        'reader_prefs.novelFontSize': 99.0,
        'reader_prefs.novelLineHeight': 0.1,
        'download_prefs.location': '   ',
      },
    );
    expect(settings.accentIndex, 0);
    expect(settings.fontFamily, 'System');
    expect(settings.appFace, AppFace.defaultFace);
    expect(settings.posterStyle, PosterStyle.poster);
    expect(settings.dockOrder.length, 4);
    expect(settings.dockOrder.toSet().length, 4);
    expect(
      settings.dockHidden.contains('home') &&
          settings.dockHidden.contains('settings'),
      isFalse,
    );
    expect(settings.homeRowsOrder.length, 5);
    expect(settings.homeRowsOrder.toSet().length, 5);
    expect(settings.homeRowsHidden, isEmpty);
    expect(settings.playerControls.length, 8);
    expect(settings.playerControls.toSet().length, 8);
    expect(settings.playerControlsHidden, isEmpty);
    expect(settings.mangaDirection, MangaDirection.vertical);
    expect(settings.novelFontSize, 24);
    expect(settings.novelLineHeight, 1.2);
    expect(settings.downloadLocation, 'Download/MOVEXA');
  });
}
