import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/library/library_models.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults match the Phase 2 decisions', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.amoled, isFalse);
    expect(
      settings.accent,
      AppAccents.options[AppAccents.defaultIndex].color,
    );
    expect(settings.fontFamily, 'Inter');
    expect(settings.reduceMotion, isFalse);
    expect(settings.appFace, AppFace.x);
    expect(settings.profileSelected, isFalse);
    expect(settings.homeRowsOrder.length, 11);
    expect(
      settings.homeRowsOrder.take(5),
      <String>[
        'nowPlaying',
        'recentlyReleased',
        'airingNow',
        'trendingNow',
        'trendingMovies',
      ],
    );
    expect(settings.homeRowsOrderFor(ContentType.anime).length, 12);
    expect(settings.homeRowsOrderFor(ContentType.manga).length, 12);
    expect(settings.homeRowsOrderFor(ContentType.novel).length, 11);
    expect(settings.posterStyle, PosterStyle.poster);
    expect(settings.showPosterTitle, isTrue);
    expect(settings.showPosterRating, isTrue);
    expect(settings.showSubtitlesControl, isTrue);
    expect(settings.companionEnabled, isTrue);
    expect(settings.decorativeArtwork, isFalse);
    for (final NotificationCategory category in NotificationCategory.values) {
      expect(
        settings.isNotificationEnabled(category),
        category.defaultValue,
        reason: category.name,
      );
    }
    expect(
      settings.isNotificationEnabled(NotificationCategory.accountSecurity),
      isTrue,
    );
    expect(settings.mangaDirection, MangaDirection.longStrip);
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

  test('theme mode covers system, dark and AMOLED and resets', () async {
    final AppSettingsController settings = await testSettings();
    settings.setThemeMode(AppThemeMode.system);
    expect(settings.themeMode, AppThemeMode.system);
    expect(settings.amoled, isFalse);

    settings.setThemeMode(AppThemeMode.amoled);
    expect(settings.themeMode, AppThemeMode.amoled);
    expect(settings.amoled, isTrue);

    settings.setAccentIndex(2);
    settings.setFontFamily('Nunito');
    settings.setReduceMotion(true);
    settings.resetAppearance();
    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.amoled, isFalse);
    expect(settings.accentIndex, AppAccents.defaultIndex);
    expect(settings.fontFamily, 'Inter');
    expect(settings.reduceMotion, isFalse);
  });

  test('profile selection is local and can be cleared', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.profileSelected, isFalse);
    settings.selectProfile();
    expect(settings.profileSelected, isTrue);
    settings.selectProfile();
    expect(settings.profileSelected, isTrue);
    settings.clearProfile();
    expect(settings.profileSelected, isFalse);
  });

  test('home rows keep at least one visible and reset', () async {
    final AppSettingsController settings = await testSettings();
    final List<String> order = settings.homeRowsOrder;
    for (final String id in order.skip(1)) {
      expect(settings.toggleHomeRowHidden(id), isTrue, reason: id);
    }
    expect(settings.toggleHomeRowHidden(order.first), isFalse);
    expect(settings.homeRowsHidden.length, order.length - 1);
    settings.resetHomeRows();
    expect(settings.homeRowsHidden, isEmpty);
  });

  test('an old nine-row order gains Original rows in the middle', () async {
    final AppSettingsController settings = await testSettings(
      <String, Object>{
        'home_rows_prefs.movieTv.order': <String>[
          'nowPlaying',
          'recentlyReleased',
          'airingNow',
          'trendingNow',
          'trendingMovies',
          'trendingSeries',
          'topRated',
          'upcoming',
          'recommended',
        ],
      },
    );
    final List<String> order = settings.homeRowsOrderFor(ContentType.movieTv);
    expect(order.length, 11);
    expect(
      order.sublist(order.indexOf('trendingSeries'), order.indexOf('topRated')),
      <String>[
        'trendingSeries',
        'originalKdrama',
        'originalCdrama',
      ],
    );
  });

  test('a legacy manga image scale migrates to Fit screen once', () async {
    final AppSettingsController migrated = await testSettings(
      <String, Object>{
        'settings_prefs.reader.manga.imageScale': 'Original',
      },
    );
    expect(
      migrated.getPref<String>('reader.manga.imageScale', 'Fit screen'),
      'Fit screen',
    );

    final AppSettingsController restored = await testSettings(
      <String, Object>{
        'settings_prefs.reader.manga.imageScale': 'Fit width',
        'settings_prefs.reader.manga.fitScreenMigrated': true,
      },
    );
    expect(
      restored.getPref<String>('reader.manga.imageScale', 'Fit screen'),
      'Fit width',
    );
  });

  test('manga reading defaults to Long strip and migrates once', () async {
    final AppSettingsController fresh = await testSettings();
    expect(fresh.mangaDirection, MangaDirection.longStrip);

    final AppSettingsController migrated = await testSettings(
      <String, Object>{'reader_prefs.mangaDirection': 'vertical'},
    );
    expect(migrated.mangaDirection, MangaDirection.longStrip);
    expect(
      migrated.getPref<bool>('reader.manga.longStripDefaultMigrated', false),
      isTrue,
    );

    final AppSettingsController explicit = await testSettings(
      <String, Object>{
        'reader_prefs.mangaDirection': 'vertical',
        'settings_prefs.reader.manga.longStripDefaultMigrated': true,
      },
    );
    expect(explicit.mangaDirection, MangaDirection.vertical);

    final AppSettingsController gapped = await testSettings(
      <String, Object>{'reader_prefs.mangaDirection': 'longStripGaps'},
    );
    expect(gapped.mangaDirection, MangaDirection.longStripGaps);

    final AppSettingsController reset = await testSettings();
    reset.setMangaDirection(MangaDirection.leftToRight);
    reset.resetReader();
    expect(reset.mangaDirection, MangaDirection.longStrip);
  });

  test('player subtitle button hides and resets', () async {
    final AppSettingsController settings = await testSettings();
    settings.setShowSubtitlesControl(false);
    expect(settings.showSubtitlesControl, isFalse);
    settings.resetPlayerControls();
    expect(settings.showSubtitlesControl, isTrue);
  });

  test('notification categories are opt-in and account security is locked',
      () async {
    final AppSettingsController settings = await testSettings();
    expect(
      settings.isNotificationEnabled(NotificationCategory.newEpisodes),
      isFalse,
    );
    settings.setNotificationEnabled(NotificationCategory.newEpisodes, true);
    expect(
      settings.isNotificationEnabled(NotificationCategory.newEpisodes),
      isTrue,
    );

    settings.setNotificationEnabled(
        NotificationCategory.accountSecurity, false);
    expect(
      settings.isNotificationEnabled(NotificationCategory.accountSecurity),
      isTrue,
    );

    settings.resetNotifications();
    expect(
      settings.isNotificationEnabled(NotificationCategory.newEpisodes),
      isFalse,
    );
    expect(
      settings.isNotificationEnabled(NotificationCategory.accountSecurity),
      isTrue,
    );
  });

  test('companion and artwork are independent and reset', () async {
    final AppSettingsController settings = await testSettings();
    settings.setCompanionEnabled(false);
    settings.setDecorativeArtwork(true);
    expect(settings.companionEnabled, isFalse);
    expect(settings.decorativeArtwork, isTrue);
    settings.resetCompanionArtwork();
    expect(settings.companionEnabled, isTrue);
    expect(settings.decorativeArtwork, isFalse);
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
    expect(settings.accentIndex, AppAccents.defaultIndex);
  });

  test('values persist through the pref prefixes', () async {
    final AppSettingsController settings = await testSettings();
    settings.setThemeMode(AppThemeMode.amoled);
    settings.selectProfile();
    settings.setAccentIndex(3);
    settings.setFontFamily('Nunito');
    settings.setReduceMotion(true);
    settings.setAppFace(AppFace.m);
    settings.setPosterStyle(PosterStyle.wide);
    settings.setShowPosterTitle(false);
    settings.setShowPosterRating(false);
    settings.setShowSubtitlesControl(false);
    settings.setCompanionEnabled(false);
    settings.setDecorativeArtwork(true);
    settings.setNotificationEnabled(NotificationCategory.newEpisodes, true);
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
    expect(prefs.getString('theme_prefs.mode'), 'amoled');
    expect(prefs.getBool('theme_prefs.amoled'), isTrue);
    expect(prefs.getBool('profile_prefs.selected'), isTrue);
    expect(prefs.getInt('theme_prefs.accent'), 3);
    expect(prefs.getString('theme_prefs.font'), 'Nunito');
    expect(prefs.getBool('theme_prefs.reduceMotion'), isTrue);
    expect(prefs.getString('app_face_prefs.selected'), 'm');
    expect(prefs.getString('poster_prefs.style'), 'wide');
    expect(prefs.getBool('poster_prefs.showTitle'), isFalse);
    expect(prefs.getBool('poster_prefs.showRating'), isFalse);
    expect(prefs.getBool('playback_prefs.subtitles'), isFalse);
    expect(prefs.containsKey('playback_prefs.audio'), isFalse);
    expect(prefs.getBool('home_prefs.companion'), isFalse);
    expect(prefs.getBool('home_prefs.artwork'), isTrue);
    expect(prefs.getBool('notification_prefs.newEpisodes'), isTrue);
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
    expect(restored.themeMode, AppThemeMode.amoled);
    expect(restored.amoled, isTrue);
    expect(restored.profileSelected, isTrue);
    expect(restored.accentIndex, 3);
    expect(restored.fontFamily, 'Nunito');
    expect(restored.reduceMotion, isTrue);
    expect(restored.appFace, AppFace.m);
    expect(restored.posterStyle, PosterStyle.wide);
    expect(restored.showPosterTitle, isFalse);
    expect(restored.showPosterRating, isFalse);
    expect(restored.showSubtitlesControl, isFalse);
    expect(restored.companionEnabled, isFalse);
    expect(restored.decorativeArtwork, isTrue);
    expect(
      restored.isNotificationEnabled(NotificationCategory.newEpisodes),
      isTrue,
    );
    expect(
      restored.isNotificationEnabled(NotificationCategory.accountSecurity),
      isTrue,
    );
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
        'theme_prefs.mode': 'sepia',
        'theme_prefs.accent': 42,
        'theme_prefs.font': 'Comic Sans',
        'app_face_prefs.selected': 'unknown',
        'poster_prefs.style': 'unknown',
        'home_rows_prefs.order': <String>['trending', 'unknown'],
        'home_rows_prefs.hidden': <String>[
          'continue',
          'trending',
          'popular',
          'recent',
          'topRated',
        ],
        'notification_prefs.accountSecurity': false,
        'reader_prefs.mangaDirection': 'diagonal',
        'reader_prefs.novelFontSize': 99.0,
        'reader_prefs.novelLineHeight': 0.1,
        'download_prefs.location': '   ',
      },
    );
    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.accentIndex, AppAccents.defaultIndex);
    expect(settings.fontFamily, 'Inter');
    expect(settings.appFace, AppFace.x);
    expect(settings.posterStyle, PosterStyle.poster);
    expect(settings.homeRowsOrder.length, 11);
    expect(settings.homeRowsOrder.toSet().length, 11);
    expect(settings.homeRowsHidden.length, 3);
    expect(
      settings.homeRowsOrder
          .where((String id) => !settings.homeRowsHidden.contains(id))
          .length,
      8,
    );
    expect(
      settings.isNotificationEnabled(NotificationCategory.accountSecurity),
      isTrue,
    );
    expect(settings.mangaDirection, MangaDirection.longStrip);
    expect(settings.novelFontSize, 24);
    expect(settings.novelLineHeight, 1.2);
    expect(settings.downloadLocation, 'Download/MOVEXA');
  });

  test('content type opens on Movies & Series and persists', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.contentType, ContentType.movieTv);
    settings.setContentType(ContentType.manga);
    expect(settings.contentType, ContentType.manga);

    // Cold launch ignores the last in-session section unless the user picked
    // an explicit default content type.
    final AppSettingsController restored = await testSettings(
      <String, Object>{'content_prefs.type': 'novel'},
    );
    expect(restored.contentType, ContentType.movieTv);

    final AppSettingsController explicit = await testSettings(
      <String, Object>{
        'content_prefs.type': 'manga',
        'app.startupType': 'Novels',
      },
    );
    expect(explicit.contentType, ContentType.novel);
  });

  test('content language never translates metadata titles', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'content_prefs.languageChosen': true,
      'content_prefs.onboardingVersion':
          AppSettingsController.contentOnboardingVersionCurrent,
      'appearance.profileDance': false,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettingsController settings = AppSettingsController(prefs);
    expect(settings.metadataLanguage, 'English');

    settings.setContentLanguage('Hindi');
    expect(settings.contentLanguage, 'Hindi');
    expect(settings.metadataLanguage, 'English');

    final AppSettingsController restored = AppSettingsController(prefs);
    expect(restored.contentLanguage, 'Hindi');
    expect(restored.metadataLanguage, 'English');

    // An explicit Metadata language choice is still separate and persists.
    restored.metadataLanguage = 'Korean';
    final AppSettingsController explicit = AppSettingsController(prefs);
    expect(explicit.contentLanguage, 'Hindi');
    expect(explicit.metadataLanguage, 'Korean');
  });

  test('library status, recycle bin and history survive a restart', () async {
    final AppSettingsController settings = await testSettings();
    settings.setLibraryStatus(
      'anime-1',
      ContentType.anime,
      LibraryStatus.watching,
    );
    expect(settings.isSaved('anime-1'), isTrue);
    expect(settings.statusFor('anime-1'), LibraryStatus.watching);

    settings.removeFromLibrary('anime-1');
    expect(settings.isSaved('anime-1'), isFalse);
    expect(settings.recycleBin.single.entry.titleId, 'anime-1');

    settings.restoreFromRecycleBin('anime-1');
    expect(settings.statusFor('anime-1'), LibraryStatus.watching);
    expect(settings.recycleBin, isEmpty);

    final AppSettingsController restored = await testSettings(
      <String, Object>{
        'library_prefs.entries': <String>[
          '{"titleId":"anime-1","contentType":"anime","status":"watching",'
              '"addedAt":"2026-11-28T10:00:00.000"}',
        ],
      },
    );
    expect(restored.statusFor('anime-1'), LibraryStatus.watching);
  });

  test('local backup restores the library, type and safe settings', () async {
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.novel);
    settings.setLibraryStatus(
      'novel-1',
      ContentType.novel,
      LibraryStatus.completed,
    );
    final String envelope = settings.createLocalBackup();
    expect(settings.hasLocalBackup, isTrue);
    expect(envelope, contains('"schema":2'));

    settings.setContentType(ContentType.anime);
    settings.removeFromLibrary('novel-1');
    expect(settings.isSaved('novel-1'), isFalse);

    expect(settings.restoreLocalBackup(), isTrue);
    expect(settings.contentType, ContentType.novel);
    expect(settings.statusFor('novel-1'), LibraryStatus.completed);
    expect(settings.restoreLocalBackup('{"schema":99}'), isFalse);
  });

  test('Phase 4 appearance toggles default on and persist', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.rotatingBackground, isTrue);
    expect(settings.kenBurns, isTrue);
    expect(settings.launchAnimation, isTrue);
    expect(settings.glassIntensity, 1);
    expect(settings.animationStyle, AppAnimationStyle.normal);

    settings.setRotatingBackground(false);
    settings.setKenBurns(false);
    settings.setLaunchAnimation(false);
    settings.setGlassIntensity(0.8);
    settings.setAnimationStyle(AppAnimationStyle.subtle);

    final AppSettingsController restored = await testSettings(
      <String, Object>{
        'profile_prefs.rotatingBackground': false,
        'profile_prefs.kenBurns': false,
        'startup_prefs.launchAnimation': false,
        'theme_prefs.glassIntensity': 0.8,
        'theme_prefs.animationStyle': 'subtle',
      },
    );
    expect(restored.rotatingBackground, isFalse);
    expect(restored.kenBurns, isFalse);
    expect(restored.launchAnimation, isFalse);
    expect(restored.glassIntensity, 0.8);
    expect(restored.animationStyle, AppAnimationStyle.subtle);
    expect(restored.motionDisabled, isFalse);

    restored.setAnimationStyle(AppAnimationStyle.off);
    expect(restored.motionDisabled, isTrue);

    restored.resetAppearance();
    expect(restored.rotatingBackground, isTrue);
    expect(restored.kenBurns, isTrue);
    expect(restored.launchAnimation, isTrue);
    expect(restored.glassIntensity, 1);
    expect(restored.animationStyle, AppAnimationStyle.normal);
  });

  test('quiet pref writes persist without notifying', () async {
    final AppSettingsController settings = await testSettings();
    int notifications = 0;
    void listener() => notifications++;
    settings.addListener(listener);
    addTearDown(() => settings.removeListener(listener));

    settings.setPrefInt('player.resume.spec', 12000);
    expect(settings.getPref<int>('player.resume.spec', 0), 12000);
    expect(notifications, 1);

    settings.setPrefIntQuiet('player.resume.spec', 24000);
    expect(settings.getPref<int>('player.resume.spec', 0), 24000);
    expect(notifications, 1);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('settings_prefs.player.resume.spec'), 24000);

    settings.setPrefBool('player.flag', true);
    expect(settings.getPref<bool>('player.flag', false), isTrue);
    expect(notifications, 2);
    settings.setPrefBoolQuiet('player.flag', false);
    expect(settings.getPref<bool>('player.flag', true), isFalse);
    expect(notifications, 2);
    expect(prefs.getBool('settings_prefs.player.flag'), isFalse);

    settings.setPrefDouble('player.speed', 1.5);
    expect(settings.getPref<double>('player.speed', 0), 1.5);
    expect(notifications, 3);
    settings.setPrefDoubleQuiet('player.speed', 2.25);
    expect(settings.getPref<double>('player.speed', 0), 2.25);
    expect(notifications, 3);
    expect(prefs.getDouble('settings_prefs.player.speed'), 2.25);

    settings.setPrefString('player.track', 'a');
    expect(settings.getPref<String>('player.track', ''), 'a');
    expect(notifications, 4);
    settings.setPrefStringQuiet('player.track', 'b');
    expect(settings.getPref<String>('player.track', ''), 'b');
    expect(notifications, 4);
    expect(prefs.getString('settings_prefs.player.track'), 'b');

    // Same-value writes take the early return path for every setter.
    settings.setPrefBoolQuiet('player.flag', false);
    settings.setPrefDoubleQuiet('player.speed', 2.25);
    settings.setPrefStringQuiet('player.track', 'b');
    expect(notifications, 4);
  });
}
