/// CR-43 settings registry.
///
/// One row per local preference in the player, reader and app groups. A wired
/// row is read by a real surface; a removed row is not shipped at all. The
/// static audit in `test/settings_registry_test.dart` fails when a Settings
/// screen writes a key that is missing here or when a removed key reappears.
enum SettingStatus { wired, removed }

class SettingSpec {
  const SettingSpec(
    this.key,
    this.label,
    this.status, {
    required this.surface,
    this.note = '',
  });

  final String key;
  final String label;
  final SettingStatus status;
  final String surface;
  final String note;
}

class SettingsRegistry {
  const SettingsRegistry._();

  static const List<SettingSpec> entries = <SettingSpec>[
    // Player -----------------------------------------------------------------
    SettingSpec('player.orientation', 'Orientation', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.lock', 'Lock controls', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.gestures', 'Gesture controls', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.seekStep', 'Double-tap seek', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.defaultSpeed', 'Default speed', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.speedList', 'Speed list', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.resumePrompt', 'Resume prompt', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.subtitleSize', 'Subtitle size', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.subtitleColour', 'Subtitle colour', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.subtitleOutline', 'Subtitle outline', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.subtitleBackground', 'Subtitle background', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.subtitlePosition', 'Subtitle position', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.subtitleDelay', 'Subtitle delay', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.opensubtitles.apiKey', 'OpenSubtitles API key',
        SettingStatus.wired,
        surface: 'OpenSubtitles sheet',
        note: 'Stored on device; overrides the build-time key.'),
    SettingSpec('player.opensubtitles.username', 'OpenSubtitles username',
        SettingStatus.wired,
        surface: 'OpenSubtitles sheet',
        note: 'Optional free account for higher download limits.'),
    SettingSpec('player.opensubtitles.password', 'OpenSubtitles password',
        SettingStatus.wired,
        surface: 'OpenSubtitles sheet',
        note: 'Optional free account for higher download limits.'),
    SettingSpec('player.aspect', 'Aspect mode', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.controlsHide', 'Controls auto-hide', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.showClock', 'Show clock', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.showBattery', 'Show battery', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.showRemaining', 'Show remaining time', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.keepScreenOn', 'Keep screen on', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.brightnessSensitivity', 'Brightness sensitivity',
        SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec(
        'player.volumeSensitivity', 'Volume sensitivity', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.swipeSeek', 'Swipe to seek', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.hold2x', 'Hold for 2× speed', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.quality', 'Default quality', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.audioLanguage', 'Default audio', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.autoplayNext', 'Autoplay next', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec(
        'player.closeConfirmation', 'Close confirmation', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.megaSkip', 'MegaSkip duration', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec(
        'player.showQualityLabel', 'Show quality label', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.aiUpscale', 'AI 4K Enhancer', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.decoder', 'Video decoder', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec(
        'player.infoOverlay', 'Player info overlay', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.renderProfile', 'Picture profile', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.info.source', 'Overlay source', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.info.format', 'Overlay format', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.info.speed', 'Overlay speed', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.info.sleep', 'Overlay sleep', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec(
        'player.nextEpisodePopup', 'Up Next countdown', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec(
        'player.nextEpisodeCountdown', 'Up Next wait', SettingStatus.wired,
        surface: 'Extension player'),
    SettingSpec('player.seekButtons', 'Skip buttons', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.controlsTop', 'Top bar controls', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.controlsLeft', 'Left controls', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.controlsRight', 'Right controls', SettingStatus.wired,
        surface: 'Local player'),
    SettingSpec('player.skipIntro', 'Skip intro', SettingStatus.removed,
        surface: 'Not shipped', note: 'A local file has no intro markers.'),
    SettingSpec(
        'player.skipIntroSeconds', 'Intro length', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('player.skipOutro', 'Skip outro', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec(
        'player.skipOutroSeconds', 'Outro length', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec(
        'player.subtitleLanguage', 'Default subtitles', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec(
        'player.pictureInPicture', 'Picture-in-picture', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec(
        'player.backgroundPlay', 'Background play', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('player.dataSaver', 'Data saver', SettingStatus.removed,
        surface: 'Not shipped', note: 'Local playback never uses mobile data.'),

    // Manga reader -----------------------------------------------------------
    SettingSpec(
        'reader.manga.orientation', 'Manga orientation', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.imageScale', 'Image scale', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.aiEnhance', 'AI 4K image enhancer', SettingStatus.wired,
        surface: 'Manga reader',
        note: 'Runs the bundled XLSR model on-device and caches pages locally.'),
    SettingSpec(
        'reader.manga.background', 'Background colour', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.invertTapZones', 'Invert tap zones', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.volumeKeys', 'Volume-key navigation', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.pageNumberOverlay', 'Page number overlay',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.keepScreenOn', 'Keep screen on', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.brightness', 'Brightness override', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.grayscale', 'Grayscale', SettingStatus.removed,
        surface: 'Not shipped', note: 'Replaced by the Colour filter preset.'),
    SettingSpec('reader.manga.invert', 'Invert colours', SettingStatus.removed,
        surface: 'Not shipped', note: 'Replaced by the Colour filter preset.'),
    SettingSpec(
        'reader.manga.doubleTapZoom', 'Double-tap zoom', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.webtoonPadding', 'Webtoon side padding',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.pageTransition', 'Page transition', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'PageView supplies one slide transition.'),
    SettingSpec('reader.manga.layout', 'Page layout', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'Replaced by the Double-page landscape switch.'),
    SettingSpec('reader.manga.zoomStart', 'Zoom start', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('reader.manga.cropBorders', 'Crop borders', SettingStatus.wired,
        surface: 'Manga reader', note: 'Zooms in to trim narrow page margins.'),
    SettingSpec(
        'reader.manga.colourFilter', 'Colour filter', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.doublePageLandscape', 'Double-page landscape',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.fullscreen', 'Manga fullscreen', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.tapZones', 'Tap zones', SettingStatus.wired,
        surface: 'In-reader sheet'),
    SettingSpec('reader.manga.invertTapZonesMode', 'Invert tap zones',
        SettingStatus.wired,
        surface: 'In-reader sheet'),
    SettingSpec('reader.manga.sidePadding', 'Side padding', SettingStatus.wired,
        surface: 'In-reader sheet'),
    SettingSpec('reader.manga.smoothAutoScroll', 'Smooth auto scroll',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.animatePageTransitions', 'Animate pages',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.splitWidePages', 'Split wide pages', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.rotateWidePages', 'Rotate wide pages',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.disableZoomOut', 'Disable zoom out', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.longStripGapCropBorders', 'Long strip crop',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.verticalNavigator', 'Vertical chapter navigator',
        SettingStatus.wired,
        surface: 'In-reader sheet'),
    SettingSpec('reader.manga.cutoutArea', 'Show content in cutout',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.actionsOnLongTap', 'Long-tap actions',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.alwaysShowChapterTransition',
        'Chapter transition', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.flashOnPageChange', 'Flash on page change',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.autoWebtoon', 'Auto webtoon mode', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.customBrightness', 'Custom brightness',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.customColorFilter', 'Custom colour filter',
        SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.customGrayscale', 'Grayscale layer', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec(
        'reader.manga.customInverted', 'Inverted layer', SettingStatus.wired,
        surface: 'Manga reader'),
    SettingSpec('reader.manga.systemBars', 'System bars', SettingStatus.removed,
        surface: 'Not shipped', note: 'Replaced by the Fullscreen switch.'),
    SettingSpec(
        'reader.manga.preloadCount', 'Preload pages', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'Pages are generated local samples; there is no network '
            'pipeline to warm.'),
    SettingSpec('reader.manga.dataSaver', 'Data saver', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('reader.manga.autoScrollSpeed', 'Manga auto-scroll',
        SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('reader.manga.chapterTransition', 'Chapter transition',
        SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('reader.manga.rememberPerTitle', 'Remember mode per title',
        SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec(
        'reader.manga.skipRead', 'Skip read chapters', SettingStatus.removed,
        surface: 'Not shipped'),

    // Novel reader -----------------------------------------------------------
    SettingSpec('reader.novel.font', 'Font family', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.paragraphSpacing', 'Paragraph spacing',
        SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.margins', 'Margins', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.alignment', 'Alignment', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.firstLineIndent', 'First-line indent',
        SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.bold', 'Bold text', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.brightness', 'Brightness override', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.scrollMode', 'Reading mode', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.volumeKeys', 'Volume-key navigation', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.keepScreenOn', 'Keep screen on', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.orientation', 'Novel orientation', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.cutoutArea', 'Show content in cutout',
        SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.customBrightness', 'Custom brightness',
        SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.customGrayscale', 'Grayscale layer', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.customInverted', 'Inverted layer', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec('reader.novel.autoScrollSpeed', 'Novel auto-scroll',
        SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.textDirection', 'Text direction', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.fullscreen', 'Novel fullscreen', SettingStatus.wired,
        surface: 'Novel reader'),
    SettingSpec(
        'reader.novel.pageTurn', 'Page-turn animation', SettingStatus.wired,
        surface: 'Novel reader',
        note: 'Folds the incoming page in paged mode.'),

    // Sources ----------------------------------------------------------------
    SettingSpec('sources.autoResolveOnOpen', 'Auto Resolve on open',
        SettingStatus.wired,
        surface: 'Title detail'),
    SettingSpec(
        'sources.smartPriority', 'Smart source priority', SettingStatus.wired,
        surface: 'Source Priority'),

    // App --------------------------------------------------------------------
    SettingSpec('app.startupType', 'Default content type', SettingStatus.wired,
        surface: 'Profile picker'),
    SettingSpec('app.startTab', 'Default tab', SettingStatus.wired,
        surface: 'Root shell'),
    SettingSpec('app.startTab.last', 'Last dock tab', SettingStatus.wired,
        surface: 'Root shell', note: 'Internal memory used by Remember last.'),
    SettingSpec(
        'app.largeTapTargets', 'Larger tap targets', SettingStatus.wired,
        surface: 'Theme'),
    SettingSpec('app.highContrast', 'High contrast', SettingStatus.wired,
        surface: 'Theme'),
    SettingSpec('app.boldText', 'Bold text', SettingStatus.wired,
        surface: 'Theme'),
    SettingSpec('app.dockCollapse', 'Collapse dock while scrolling',
        SettingStatus.wired,
        surface: 'Root shell'),
    SettingSpec('app.betaUpdates', 'Beta updates', SettingStatus.wired,
        surface: 'About / startup updater',
        note: 'Checks pre-release builds as well as stable releases.'),
    SettingSpec('app.cacheSize', 'Cache limit', SettingStatus.wired,
        surface: 'Image cache'),
    SettingSpec('app.kidsDefault', 'Kids Mode default', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'The local build cannot create a second profile.'),
    SettingSpec('app.sounds', 'Interface sounds', SettingStatus.removed,
        surface: 'Not shipped'),
    SettingSpec('app.uiLanguage', 'App UI language', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'English is the only bundled UI language.'),
    SettingSpec('app.appLock', 'App lock', SettingStatus.removed,
        surface: 'Not shipped',
        note: 'No biometric platform hook is included.'),
  ];

  static SettingSpec? byKey(String key) {
    for (final SettingSpec spec in entries) {
      if (spec.key == key) return spec;
    }
    return null;
  }

  static List<SettingSpec> get wired => entries
      .where((SettingSpec spec) => spec.status == SettingStatus.wired)
      .toList(growable: false);

  static List<SettingSpec> get removed => entries
      .where((SettingSpec spec) => spec.status == SettingStatus.removed)
      .toList(growable: false);
}
