import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

/// App-face choices. The native launcher-alias switch is a later phase.
enum AppFace {
  defaultFace('Default', 'assets/icons/app_faces/preview_default.png'),
  classic('Classic', 'assets/icons/app_faces/preview_classic.png'),
  crescent('Crescent', 'assets/icons/app_faces/preview_crescent.png');

  const AppFace(this.label, this.asset);

  final String label;
  final String asset;

  static AppFace fromStorage(String? value) {
    return AppFace.values.firstWhere(
      (AppFace face) => face.name == value,
      orElse: () => AppFace.defaultFace,
    );
  }
}

enum PosterStyle { poster, compact, wide }

enum MangaDirection { vertical, leftToRight, rightToLeft }

enum ReaderFit { width, height, original }

enum ReaderTheme { dark, sepia, light }

enum TapAction { previousPage, nextPage, toggleControls }

/// The nine local notification categories from S87.
///
/// Account and security is locked on. Every other category is off by default
/// until the user opts in. No notification permission is requested in Phase 2.
enum NotificationCategory {
  newEpisodes(
    'New episodes',
    'Releases from series you follow',
    false,
  ),
  recommendations(
    'Recommendations',
    'Suggestions picked for you',
    false,
  ),
  downloads(
    'Downloads',
    'Download and storage updates',
    false,
  ),
  comments(
    'Comments',
    'Replies and mentions',
    false,
  ),
  chat(
    'Chat',
    'New messages and message requests',
    false,
  ),
  songReleases(
    'Song releases',
    'New songs from artists you follow',
    false,
  ),
  visualsRecommendations(
    'Visuals recommendations',
    'New visual collections picked for you',
    false,
  ),
  marketing(
    'Marketing',
    'Offers and MOVEXA announcements',
    false,
  ),
  accountSecurity(
    'Account & security',
    'Sign-in and security alerts',
    true,
    locked: true,
  );

  const NotificationCategory(
    this.label,
    this.description,
    this.defaultValue, {
    this.locked = false,
  });

  final String label;
  final String description;
  final bool defaultValue;
  final bool locked;
}

/// Local, persisted Phase 1 settings.
///
/// Keys use the pref-box-style prefixes from the handoff. No value leaves the
/// device and no service is contacted.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController(this._prefs) {
    _read();
  }

  final SharedPreferences _prefs;

  bool _amoled = false;
  int _accentIndex = 0;
  String _fontFamily = 'System';
  bool _reduceMotion = false;
  AppFace _appFace = AppFace.defaultFace;

  List<String> _dockOrder = <String>['home', 'search', 'myList', 'settings'];
  final Set<String> _dockHidden = <String>{};

  List<String> _homeRowsOrder = <String>[
    'continue',
    'trending',
    'popular',
    'recent',
    'topRated',
  ];
  final Set<String> _homeRowsHidden = <String>{};

  PosterStyle _posterStyle = PosterStyle.poster;
  bool _showPosterTitle = true;
  bool _showPosterRating = true;

  List<String> _playerControls = <String>[
    'playPause',
    'seek',
    'speed',
    'subtitles',
    'audio',
    'quality',
    'episodes',
    'sleepTimer',
  ];
  final Set<String> _playerControlsHidden = <String>{};

  MangaDirection _mangaDirection = MangaDirection.vertical;
  ReaderFit _mangaFit = ReaderFit.width;
  ReaderTheme _mangaTheme = ReaderTheme.dark;
  double _novelFontSize = 16;
  double _novelLineHeight = 1.5;
  ReaderTheme _novelTheme = ReaderTheme.dark;

  TapAction _tapLeft = TapAction.previousPage;
  TapAction _tapCenter = TapAction.toggleControls;
  TapAction _tapRight = TapAction.nextPage;

  String _downloadLocation = 'Download/MOVEXA';
  bool _keepDownloadsPrivate = true;
  int _parallelDownloads = 1;
  int _connectionsPerDownload = 1;

  bool _trackerSyncOnStart = true;
  bool _trackerSyncProgress = true;
  bool _discordPresence = false;

  void _read() {
    _amoled = _prefs.getBool('theme_prefs.amoled') ?? _amoled;
    _accentIndex = _prefs.getInt('theme_prefs.accent') ?? _accentIndex;
    if (_accentIndex < 0 || _accentIndex >= AppAccents.options.length) {
      _accentIndex = 0;
    }
    _fontFamily = _prefs.getString('theme_prefs.font') ?? _fontFamily;
    if (!const <String>{'System', 'Inter', 'Nunito', 'Noto Sans'}
        .contains(_fontFamily)) {
      _fontFamily = 'System';
    }
    _reduceMotion = _prefs.getBool('theme_prefs.reduceMotion') ?? _reduceMotion;

    _appFace = AppFace.fromStorage(
      _prefs.getString('app_face_prefs.selected'),
    );

    final List<String>? dockOrder = _prefs.getStringList('nav_prefs.order');
    if (dockOrder != null && dockOrder.length == 4) {
      _dockOrder = List<String>.of(dockOrder);
    }
    _dockHidden.addAll(_prefs.getStringList('nav_prefs.hidden') ?? const <String>[]);
    _normalizeDock();

    final List<String>? rowOrder = _prefs.getStringList('home_rows_prefs.order');
    if (rowOrder != null && rowOrder.length == 5) {
      _homeRowsOrder = List<String>.of(rowOrder);
    }
    _homeRowsHidden
        .addAll(_prefs.getStringList('home_rows_prefs.hidden') ?? const <String>[]);
    _normalizeHomeRows();

    _posterStyle = _enumByName(
      PosterStyle.values,
      _prefs.getString('poster_prefs.style'),
      PosterStyle.poster,
    );
    _showPosterTitle =
        _prefs.getBool('poster_prefs.showTitle') ?? _showPosterTitle;
    _showPosterRating =
        _prefs.getBool('poster_prefs.showRating') ?? _showPosterRating;

    final List<String>? controls =
        _prefs.getStringList('playback_prefs.controls');
    if (controls != null && controls.length == 8) {
      _playerControls = List<String>.of(controls);
    }
    _playerControlsHidden.addAll(
      _prefs.getStringList('playback_prefs.hidden') ?? const <String>[],
    );
    _normalizePlayerControls();

    _mangaDirection = _enumByName(
      MangaDirection.values,
      _prefs.getString('reader_prefs.mangaDirection'),
      _mangaDirection,
    );
    _mangaFit = _enumByName(
      ReaderFit.values,
      _prefs.getString('reader_prefs.mangaFit'),
      _mangaFit,
    );
    _mangaTheme = _enumByName(
      ReaderTheme.values,
      _prefs.getString('reader_prefs.mangaTheme'),
      _mangaTheme,
    );
    _novelFontSize =
        (_prefs.getDouble('reader_prefs.novelFontSize') ?? _novelFontSize)
            .clamp(12, 24)
            .toDouble();
    _novelLineHeight =
        (_prefs.getDouble('reader_prefs.novelLineHeight') ?? _novelLineHeight)
            .clamp(1.2, 2.2)
            .toDouble();
    _novelTheme = _enumByName(
      ReaderTheme.values,
      _prefs.getString('reader_prefs.novelTheme'),
      _novelTheme,
    );

    _tapLeft = _enumByName(
      TapAction.values,
      _prefs.getString('zmode_prefs.left'),
      _tapLeft,
    );
    _tapCenter = _enumByName(
      TapAction.values,
      _prefs.getString('zmode_prefs.center'),
      _tapCenter,
    );
    _tapRight = _enumByName(
      TapAction.values,
      _prefs.getString('zmode_prefs.right'),
      _tapRight,
    );

    _downloadLocation =
        _prefs.getString('download_prefs.location') ?? _downloadLocation;
    if (_downloadLocation.trim().isEmpty) {
      _downloadLocation = 'Download/MOVEXA';
    }
    _keepDownloadsPrivate =
        _prefs.getBool('download_prefs.private') ?? _keepDownloadsPrivate;
    _parallelDownloads =
        _prefs.getInt('download_prefs.parallel') ?? _parallelDownloads;
    _connectionsPerDownload =
        _prefs.getInt('download_prefs.connections') ?? _connectionsPerDownload;

    _trackerSyncOnStart =
        _prefs.getBool('tracker_prefs.syncOnStart') ?? _trackerSyncOnStart;
    _trackerSyncProgress =
        _prefs.getBool('tracker_prefs.syncProgress') ?? _trackerSyncProgress;
    _discordPresence =
        _prefs.getBool('discord_prefs.presence') ?? _discordPresence;
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    String? name,
    T fallback,
  ) {
    for (final T value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return fallback;
  }

  // ---------------------------------------------------------------------------
  // Appearance
  // ---------------------------------------------------------------------------
  bool get amoled => _amoled;
  int get accentIndex => _accentIndex;
  Color get accent => AppAccents.options[_accentIndex].color;
  String get fontFamily => _fontFamily;
  bool get reduceMotion => _reduceMotion;
  AppFace get appFace => _appFace;

  void setAmoled(bool value) {
    if (_amoled == value) return;
    _amoled = value;
    _writeBool('theme_prefs.amoled', value);
    notifyListeners();
  }

  void setAccentIndex(int value) {
    if (value < 0 || value >= AppAccents.options.length || value == _accentIndex) {
      return;
    }
    _accentIndex = value;
    _writeInt('theme_prefs.accent', value);
    notifyListeners();
  }

  void setFontFamily(String value) {
    if (_fontFamily == value) return;
    _fontFamily = value;
    _writeString('theme_prefs.font', value);
    notifyListeners();
  }

  void setReduceMotion(bool value) {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    _writeBool('theme_prefs.reduceMotion', value);
    notifyListeners();
  }

  void setAppFace(AppFace value) {
    if (_appFace == value) return;
    _appFace = value;
    _writeString('app_face_prefs.selected', value.name);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Dock
  // ---------------------------------------------------------------------------
  List<String> get dockOrder => List<String>.unmodifiable(_dockOrder);
  Set<String> get dockHidden => Set<String>.unmodifiable(_dockHidden);
  List<String> get visibleDockOrder => _dockOrder
      .where((String id) => !_dockHidden.contains(id))
      .toList(growable: false);

  /// Returns false when the change would break the two-tab minimum or remove
  /// both Home and Settings.
  bool toggleDockHidden(String id) {
    final List<String> visible = visibleDockOrder;
    if (visible.contains(id)) {
      if (visible.length <= 2) return false;
      if (id == 'home' && !visible.contains('settings')) return false;
      if (id == 'settings' && !visible.contains('home')) return false;
      _dockHidden.add(id);
    } else {
      _dockHidden.remove(id);
    }
    _writeStringList('nav_prefs.hidden', _dockHidden.toList());
    notifyListeners();
    return true;
  }

  void moveDockTab(int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= _dockOrder.length) return;
    final String item = _dockOrder.removeAt(index);
    _dockOrder.insert(target, item);
    _writeStringList('nav_prefs.order', _dockOrder);
    notifyListeners();
  }

  void resetDock() {
    _dockOrder = <String>['home', 'search', 'myList', 'settings'];
    _dockHidden.clear();
    _writeStringList('nav_prefs.order', _dockOrder);
    _writeStringList('nav_prefs.hidden', const <String>[]);
    notifyListeners();
  }

  void _normalizeDock() {
    const List<String> defaults = <String>['home', 'search', 'myList', 'settings'];
    final Set<String> seen = <String>{};
    final List<String> normalized = <String>[];
    for (final String id in <String>[..._dockOrder, ...defaults]) {
      if (defaults.contains(id) && seen.add(id)) {
        normalized.add(id);
      }
    }
    _dockOrder = normalized;
    _dockHidden.removeWhere((String id) => !defaults.contains(id));
    if (visibleDockOrder.length < 2) {
      _dockHidden.clear();
    }
    if (_dockHidden.contains('home') && _dockHidden.contains('settings')) {
      _dockHidden.remove('settings');
    }
  }

  // ---------------------------------------------------------------------------
  // Home rows
  // ---------------------------------------------------------------------------
  List<String> get homeRowsOrder => List<String>.unmodifiable(_homeRowsOrder);
  Set<String> get homeRowsHidden =>
      Set<String>.unmodifiable(_homeRowsHidden);

  bool toggleHomeRowHidden(String id) {
    if (_homeRowsHidden.contains(id)) {
      _homeRowsHidden.remove(id);
    } else {
      final int visible = _homeRowsOrder
          .where((String row) => !_homeRowsHidden.contains(row))
          .length;
      if (visible <= 1) return false;
      _homeRowsHidden.add(id);
    }
    _writeStringList('home_rows_prefs.hidden', _homeRowsHidden.toList());
    notifyListeners();
    return true;
  }

  void moveHomeRow(int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= _homeRowsOrder.length) return;
    final String item = _homeRowsOrder.removeAt(index);
    _homeRowsOrder.insert(target, item);
    _writeStringList('home_rows_prefs.order', _homeRowsOrder);
    notifyListeners();
  }

  void resetHomeRows() {
    _homeRowsOrder = <String>[
      'continue',
      'trending',
      'popular',
      'recent',
      'topRated',
    ];
    _homeRowsHidden.clear();
    _writeStringList('home_rows_prefs.order', _homeRowsOrder);
    _writeStringList('home_rows_prefs.hidden', const <String>[]);
    notifyListeners();
  }

  void _normalizeHomeRows() {
    const List<String> defaults = <String>[
      'continue',
      'trending',
      'popular',
      'recent',
      'topRated',
    ];
    final Set<String> seen = <String>{};
    final List<String> normalized = <String>[];
    for (final String id in <String>[..._homeRowsOrder, ...defaults]) {
      if (defaults.contains(id) && seen.add(id)) {
        normalized.add(id);
      }
    }
    _homeRowsOrder = normalized;
    _homeRowsHidden.removeWhere((String id) => !defaults.contains(id));
    final int visible = _homeRowsOrder
        .where((String id) => !_homeRowsHidden.contains(id))
        .length;
    if (visible == 0) {
      _homeRowsHidden.clear();
    }
  }

  // ---------------------------------------------------------------------------
  // Poster cards
  // ---------------------------------------------------------------------------
  PosterStyle get posterStyle => _posterStyle;
  bool get showPosterTitle => _showPosterTitle;
  bool get showPosterRating => _showPosterRating;

  void setPosterStyle(PosterStyle value) {
    if (_posterStyle == value) return;
    _posterStyle = value;
    _writeString('poster_prefs.style', value.name);
    notifyListeners();
  }

  void setShowPosterTitle(bool value) {
    if (_showPosterTitle == value) return;
    _showPosterTitle = value;
    _writeBool('poster_prefs.showTitle', value);
    notifyListeners();
  }

  void setShowPosterRating(bool value) {
    if (_showPosterRating == value) return;
    _showPosterRating = value;
    _writeBool('poster_prefs.showRating', value);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Player controls
  // ---------------------------------------------------------------------------
  List<String> get playerControls =>
      List<String>.unmodifiable(_playerControls);
  Set<String> get playerControlsHidden =>
      Set<String>.unmodifiable(_playerControlsHidden);

  bool togglePlayerControlHidden(String id) {
    if (_playerControlsHidden.contains(id)) {
      _playerControlsHidden.remove(id);
    } else {
      final int visible = _playerControls
          .where((String control) => !_playerControlsHidden.contains(control))
          .length;
      if (visible <= 1) return false;
      _playerControlsHidden.add(id);
    }
    _writeStringList(
      'playback_prefs.hidden',
      _playerControlsHidden.toList(),
    );
    notifyListeners();
    return true;
  }

  void movePlayerControl(int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= _playerControls.length) return;
    final String item = _playerControls.removeAt(index);
    _playerControls.insert(target, item);
    _writeStringList('playback_prefs.controls', _playerControls);
    notifyListeners();
  }

  void resetPlayerControls() {
    _playerControls = <String>[
      'playPause',
      'seek',
      'speed',
      'subtitles',
      'audio',
      'quality',
      'episodes',
      'sleepTimer',
    ];
    _playerControlsHidden.clear();
    _writeStringList('playback_prefs.controls', _playerControls);
    _writeStringList('playback_prefs.hidden', const <String>[]);
    notifyListeners();
  }

  void _normalizePlayerControls() {
    const List<String> defaults = <String>[
      'playPause',
      'seek',
      'speed',
      'subtitles',
      'audio',
      'quality',
      'episodes',
      'sleepTimer',
    ];
    final Set<String> seen = <String>{};
    final List<String> normalized = <String>[];
    for (final String id in <String>[..._playerControls, ...defaults]) {
      if (defaults.contains(id) && seen.add(id)) {
        normalized.add(id);
      }
    }
    _playerControls = normalized;
    _playerControlsHidden.removeWhere(
      (String id) => !defaults.contains(id),
    );
    final int visible = _playerControls
        .where((String id) => !_playerControlsHidden.contains(id))
        .length;
    if (visible == 0) {
      _playerControlsHidden.clear();
    }
  }

  // ---------------------------------------------------------------------------
  // Reader
  // ---------------------------------------------------------------------------
  MangaDirection get mangaDirection => _mangaDirection;
  ReaderFit get mangaFit => _mangaFit;
  ReaderTheme get mangaTheme => _mangaTheme;
  double get novelFontSize => _novelFontSize;
  double get novelLineHeight => _novelLineHeight;
  ReaderTheme get novelTheme => _novelTheme;

  void setMangaDirection(MangaDirection value) {
    if (_mangaDirection == value) return;
    _mangaDirection = value;
    _writeString('reader_prefs.mangaDirection', value.name);
    notifyListeners();
  }

  void setMangaFit(ReaderFit value) {
    if (_mangaFit == value) return;
    _mangaFit = value;
    _writeString('reader_prefs.mangaFit', value.name);
    notifyListeners();
  }

  void setMangaTheme(ReaderTheme value) {
    if (_mangaTheme == value) return;
    _mangaTheme = value;
    _writeString('reader_prefs.mangaTheme', value.name);
    notifyListeners();
  }

  void setNovelFontSize(double value) {
    final double clamped = value.clamp(12, 24).toDouble();
    if (_novelFontSize == clamped) return;
    _novelFontSize = clamped;
    _writeDouble('reader_prefs.novelFontSize', clamped);
    notifyListeners();
  }

  void setNovelLineHeight(double value) {
    final double clamped = value.clamp(1.2, 2.2).toDouble();
    if (_novelLineHeight == clamped) return;
    _novelLineHeight = clamped;
    _writeDouble('reader_prefs.novelLineHeight', clamped);
    notifyListeners();
  }

  void setNovelTheme(ReaderTheme value) {
    if (_novelTheme == value) return;
    _novelTheme = value;
    _writeString('reader_prefs.novelTheme', value.name);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Tap zones
  // ---------------------------------------------------------------------------
  TapAction get tapLeft => _tapLeft;
  TapAction get tapCenter => _tapCenter;
  TapAction get tapRight => _tapRight;

  void setTapAction(TapZone zone, TapAction value) {
    switch (zone) {
      case TapZone.left:
        if (_tapLeft == value) return;
        _tapLeft = value;
        _writeString('zmode_prefs.left', value.name);
        break;
      case TapZone.center:
        if (_tapCenter == value) return;
        _tapCenter = value;
        _writeString('zmode_prefs.center', value.name);
        break;
      case TapZone.right:
        if (_tapRight == value) return;
        _tapRight = value;
        _writeString('zmode_prefs.right', value.name);
        break;
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Downloads
  // ---------------------------------------------------------------------------
  String get downloadLocation => _downloadLocation;
  bool get keepDownloadsPrivate => _keepDownloadsPrivate;
  int get parallelDownloads => _parallelDownloads;
  int get connectionsPerDownload => _connectionsPerDownload;

  void setDownloadLocation(String value) {
    final String normalized = value.trim();
    if (normalized.isEmpty || _downloadLocation == normalized) return;
    _downloadLocation = normalized;
    _writeString('download_prefs.location', normalized);
    notifyListeners();
  }

  void setKeepDownloadsPrivate(bool value) {
    if (_keepDownloadsPrivate == value) return;
    _keepDownloadsPrivate = value;
    _writeBool('download_prefs.private', value);
    notifyListeners();
  }

  void setParallelDownloads(int value) {
    final int clamped = value.clamp(1, 4).toInt();
    if (_parallelDownloads == clamped) return;
    _parallelDownloads = clamped;
    _writeInt('download_prefs.parallel', clamped);
    notifyListeners();
  }

  void setConnectionsPerDownload(int value) {
    final int clamped = value.clamp(1, 8).toInt();
    if (_connectionsPerDownload == clamped) return;
    _connectionsPerDownload = clamped;
    _writeInt('download_prefs.connections', clamped);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Services
  // ---------------------------------------------------------------------------
  bool get trackerSyncOnStart => _trackerSyncOnStart;
  bool get trackerSyncProgress => _trackerSyncProgress;
  bool get discordPresence => _discordPresence;

  void setTrackerSyncOnStart(bool value) {
    if (_trackerSyncOnStart == value) return;
    _trackerSyncOnStart = value;
    _writeBool('tracker_prefs.syncOnStart', value);
    notifyListeners();
  }

  void setTrackerSyncProgress(bool value) {
    if (_trackerSyncProgress == value) return;
    _trackerSyncProgress = value;
    _writeBool('tracker_prefs.syncProgress', value);
    notifyListeners();
  }

  void setDiscordPresence(bool value) {
    if (_discordPresence == value) return;
    _discordPresence = value;
    _writeBool('discord_prefs.presence', value);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Persistence helpers
  // ---------------------------------------------------------------------------
  void _writeBool(String key, bool value) {
    unawaited(_prefs.setBool(key, value));
  }

  void _writeInt(String key, int value) {
    unawaited(_prefs.setInt(key, value));
  }

  void _writeDouble(String key, double value) {
    unawaited(_prefs.setDouble(key, value));
  }

  void _writeString(String key, String value) {
    unawaited(_prefs.setString(key, value));
  }

  void _writeStringList(String key, List<String> value) {
    unawaited(_prefs.setStringList(key, value));
  }
}

enum TapZone { left, center, right }

extension ReaderThemeColors on ReaderTheme {
  Color get background {
    switch (this) {
      case ReaderTheme.dark:
        return AppColors.readerDarkBg;
      case ReaderTheme.sepia:
        return AppColors.readerSepiaBg;
      case ReaderTheme.light:
        return AppColors.readerLightBg;
    }
  }

  Color get foreground {
    switch (this) {
      case ReaderTheme.dark:
        return AppColors.textPrimary;
      case ReaderTheme.sepia:
        return AppColors.readerSepiaText;
      case ReaderTheme.light:
        return AppColors.readerLightText;
    }
  }
}

class AppSettingsScope extends InheritedNotifier<AppSettingsController> {
  const AppSettingsScope({
    super.key,
    required AppSettingsController settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettingsController of(BuildContext context) {
    final AppSettingsScope? scope =
        context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope is missing above this widget.');
    return scope!.notifier!;
  }
}
