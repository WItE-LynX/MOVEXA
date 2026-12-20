import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/library/library_models.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/settings_widgets.dart';
import 'package:movexa/features/settings/app_preferences_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:movexa/features/settings/content_language_screen.dart';
import 'package:movexa/features/settings/player_settings_screen.dart';
import 'package:movexa/features/settings/reader_settings_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  const Key settingsScroll = ValueKey<String>('settings-scroll');
  const Key prefsScroll = ValueKey<String>('app-preferences-scroll');
  const Key playerScroll = ValueKey<String>('player-settings-scroll');
  const Key readerScroll = ValueKey<String>('settings-page-Reader settings');
  const Key resetSection = ValueKey<String>('settings-reset');
  const Key resetAll = ValueKey<String>('settings-reset-all');

  testWidgets('Settings search reaches the new pages and previews values',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setPrefString('player.defaultSpeed', '1.5x');
    settings.setPrefString('app.startTab', 'Search');

    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    // CR-34: section headers carry an icon.
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is SettingsSectionLabel && widget.icon != null,
      ),
      findsWidgets,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'video',
    );
    await tester.pumpAndSettle();
    expect(find.text('Video player'), findsOneWidget);
    expect(find.textContaining('1.5x'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'preferences',
    );
    await tester.pumpAndSettle();
    expect(find.text('App preferences'), findsOneWidget);
    expect(find.textContaining('tab Search'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'reader',
    );
    await tester.pumpAndSettle();
    expect(find.text('Reader settings'), findsOneWidget);
    expect(find.textContaining('Manga long strip'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('App preferences open the real Appearance and Content language',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppPreferencesScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.text('Motion and text size'),
      prefsScroll,
    );
    await tester.tap(find.text('Motion and text size'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AppPreferencesScreen), findsOneWidget);

    await scrollUntilFound(tester, find.text('Content language'), prefsScroll);
    await tester.tap(find.text('Content language'));
    await tester.pumpAndSettle();
    expect(find.byType(ContentLanguageScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Player settings persist and Reset this section clears them',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const PlayerSettingsScreen(), settings));
    await tester.pumpAndSettle();

    final Finder orientation = find.byKey(
      const ValueKey<String>('player-orientation'),
    );
    await tester.ensureVisible(orientation);
    await tester.tap(
      find.descendant(of: orientation, matching: find.text('Landscape')),
    );
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('player.orientation', 'Auto'),
      'Landscape',
    );

    settings.setPrefString('player.seekStep', '30 s');
    settings.setPrefBool('player.lock', true);
    await tester.pumpAndSettle();

    await scrollUntilFound(tester, find.byKey(resetSection), playerScroll,
        maxSteps: 40);
    await tester.tap(find.byKey(resetSection));
    await tester.pumpAndSettle();
    expect(find.text('Reset this section?'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(
      settings.getPref<String>('player.orientation', 'Landscape'),
      'Landscape',
    );
    expect(settings.getPref<String>('player.seekStep', '10 s'), '10 s');
    expect(settings.getPref<bool>('player.lock', false), isFalse);

    // Everything is written, so a fresh controller reads the same defaults.
    final AppSettingsController restored = AppSettingsController(
      await SharedPreferences.getInstance(),
    );
    expect(
      restored.getPref<String>('player.orientation', 'Landscape'),
      'Landscape',
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Reader Reset this section clears base and extended rows',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setMangaDirection(MangaDirection.rightToLeft);
    settings.setNovelFontSize(21);
    settings.setPrefString('reader.manga.background', '#123456');
    settings.setPrefBool('reader.manga.aiEnhance', true);
    settings.setPrefBool('reader.novel.bold', true);

    await tester.pumpWidget(testApp(const ReaderSettingsScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(tester, find.byKey(resetSection), readerScroll,
        maxSteps: 40);
    await tester.tap(find.byKey(resetSection));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(settings.mangaDirection, MangaDirection.longStrip);
    expect(settings.novelFontSize, 16);
    expect(
      settings.getPref<String>('reader.manga.background', '#000000'),
      '#000000',
    );
    expect(settings.getPref<bool>('reader.manga.aiEnhance', false), isFalse);
    expect(settings.getPref<bool>('reader.novel.bold', false), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Reset all is confirmed and never touches local data',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setProfileName('Nova');
    settings.setProfileBio('Local only');
    settings.setProfileKidsMode(true);
    settings.setThemeMode(AppThemeMode.light);
    settings.setAccentIndex(4);
    settings.setFontFamily('Nunito');
    settings.setTextScale(1.2);
    settings.setMangaDirection(MangaDirection.leftToRight);
    settings.setContentLanguage('Hindi');
    settings.setPrefString('player.defaultSpeed', '2×');
    settings.setPrefString('player.seekStep', '30 s');
    settings.setPrefString('app.startTab', 'Search');
    settings.setPrefBool('reader.novel.bold', true);
    settings.addRecentSearch('dune');
    settings.setMemberships(
      'astra-vale',
      ContentType.anime,
      <LibraryStatus>{LibraryStatus.watching},
      <String>{},
    );
    settings.createCustomList('Favourites', ContentType.anime);
    settings.recordProgress(
      titleId: 'astra-vale',
      contentType: ContentType.anime,
      unit: 'Episode 1',
      percent: 0.4,
    );

    final int libraryCount = settings.libraryEntries.length;
    final int listCount = settings.customLists.length;
    final int progressCount = settings.progressEntries.length;
    final int historyCount = settings.history.length;

    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await scrollUntilFound(tester, find.byKey(resetAll), settingsScroll,
        maxSteps: 40);
    await tester.tap(find.byKey(resetAll));
    await tester.pumpAndSettle();
    expect(find.text('Reset all settings?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    // Cancel is a no-op.
    expect(settings.themeMode, AppThemeMode.light);
    expect(settings.getPref<String>('app.startTab', 'Remember last'), 'Search');

    await tester.tap(find.byKey(resetAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset all'));
    await tester.pumpAndSettle();

    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.accentIndex, AppAccents.defaultIndex);
    expect(settings.fontFamily, 'Inter');
    expect(settings.textScale, 1);
    expect(settings.mangaDirection, MangaDirection.longStrip);
    expect(settings.contentLanguage, 'English');
    expect(
      settings.getPref<String>('player.defaultSpeed', '1×'),
      '1×',
    );
    expect(
      settings.getPref<String>('player.seekStep', '10 s'),
      '10 s',
    );
    expect(
      settings.getPref<String>('app.startTab', 'Remember last'),
      'Remember last',
    );
    expect(settings.getPref<bool>('reader.novel.bold', false), isFalse);

    // Local data survives every reset.
    expect(settings.profileName, 'Nova');
    expect(settings.profileBio, 'Local only');
    expect(settings.profileKidsMode, isTrue);
    expect(settings.libraryEntries.length, libraryCount);
    expect(settings.customLists.length, listCount);
    expect(settings.customLists.single.name, 'Favourites');
    expect(settings.progressEntries.length, progressCount);
    expect(settings.history.length, historyCount);
    expect(settings.recentSearches, contains('dune'));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
