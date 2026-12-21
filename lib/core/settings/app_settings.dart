import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show ValueListenable, ValueNotifier, kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/local_transfer.dart';
import '../content/content_type.dart';
import '../content/rail_catalogue.dart';
import '../library/library_models.dart';
import '../library/title_snapshot.dart';
import '../progress/progress_models.dart';
import '../theme/app_theme.dart';

/// CR-37 app-icon designs. The X is the default. Each design has its own
/// launch animation; [previewAsset] is the Settings card, [launchAsset] is the
/// full-size artwork the launch and the hold frame use.
enum AppFace {
  x(
    'X',
    'White-and-red X · default',
    'assets/icons/app_faces/preview_x.png',
    'assets/branding/logo.png',
    Color(0xFFFF3B5C),
    'LauncherX',
  ),
  m(
    'M',
    'Orange M on a rose field',
    'assets/icons/app_faces/preview_m.png',
    'assets/icons/launch/m.png',
    Color(0xFFFF8A3D),
    'LauncherM',
  ),
  dragon(
    'Dragon',
    'Violet dragon swirl',
    'assets/icons/app_faces/preview_dragon.png',
    'assets/icons/launch/dragon.png',
    Color(0xFFB36BFF),
    'LauncherDragon',
  );

  const AppFace(
    this.label,
    this.description,
    this.previewAsset,
    this.launchAsset,
    this.impactColor,
    this.launcherAlias,
  );

  final String label;
  final String description;
  final String previewAsset;
  final String launchAsset;
  final Color impactColor;

  /// Android activity-alias for the native launcher switch.
  final String launcherAlias;

  static AppFace fromStorage(String? value) {
    switch (value) {
      case 'm':
      case 'classic':
        return AppFace.m;
      case 'dragon':
        return AppFace.dragon;
      case 'x':
      case 'crescent':
      case 'defaultFace':
      default:
        // X is the CR-37 default. Older 'defaultFace'/'crescent' values also
        // map here so upgraded installs start on the intended mark.
        return AppFace.x;
    }
  }
}

enum PosterStyle { poster, compact, wide }

/// S41 theme mode. Only dark surfaces exist in v1, so `system` follows the
/// platform brightness but still resolves to the dark palette.
enum AppThemeMode {
  system('System'),
  light('Light'),
  dark('Dark'),
  amoled('AMOLED'),
  dim('Dim');

  const AppThemeMode(this.label);

  final String label;
}

enum MangaDirection {
  vertical,
  leftToRight,
  rightToLeft,
  longStrip,
  longStripGaps,
}

enum ReaderFit { width, height, original }

enum ReaderTheme { dark, black, sepia, gray, paper, light }

enum TapAction {
  previousPage,
  nextPage,
  previousChapter,
  nextChapter,
  toggleControls,
  none,
}

/// CR-13 motion presets. The system reduce-motion setting still wins.
enum AppAnimationStyle {
  off('Off'),
  subtle('Subtle'),
  normal('Normal'),
  expressive('Expressive');

  const AppAnimationStyle(this.label);

  final String label;

  /// `standard` was the pre-Batch-A name for [normal]; existing preferences and
  /// backup files keep working.
  static AppAnimationStyle fromStored(String? name) {
    if (name == 'standard') return AppAnimationStyle.normal;
    for (final AppAnimationStyle value in AppAnimationStyle.values) {
      if (value.name == name) return value;
    }
    return AppAnimationStyle.normal;
  }
}

/// CR-25 launch animation choice.
///
/// Full runs the two-stroke fuse, glow, shake, hold and zoom in 2.2-2.8 s.
/// Short keeps the fuse and zoom in 1.2-1.6 s. Off shows the static X for the
/// kit hold. Reduce motion still fades the final X regardless of this value.
enum LaunchAnimationMode {
  full('Full', 'Two-stroke fuse, glow and zoom'),
  short('Short', 'Quick fuse and zoom'),
  off('Off', 'Static mark, no launch motion');

  const LaunchAnimationMode(this.label, this.description);

  final String label;
  final String description;

  static LaunchAnimationMode fromStorage(String? value) {
    for (final LaunchAnimationMode mode in LaunchAnimationMode.values) {
      if (mode.name == value) return mode;
    }
    return LaunchAnimationMode.full;
  }
}

/// CR-22 performance preset.
///
/// Auto keeps the visual defaults and relies on reduce motion. On trims the
/// expensive layers (backdrop blur, parallax, shimmer and Ken Burns) without
/// changing layout or content. Off keeps the full effects unless the user has
/// also enabled reduce motion.
/// CR-48: network image loading policy. Online metadata is the master switch.
enum ImageLoadPolicy {
  always('Always'),
  wifiOnly('Wi-Fi only');

  const ImageLoadPolicy(this.label);
  final String label;
}

/// CR-50: hero trailer autoplay policy, wired to connectivity.
enum TrailerAutoplayPolicy {
  always('Always'),
  wifiOnly('Wi-Fi only'),
  off('Off');

  const TrailerAutoplayPolicy(this.label);
  final String label;
}

enum PerformanceMode {
  auto('Auto'),
  on('On'),
  off('Off');

  const PerformanceMode(this.label);

  final String label;
}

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

/// CR-62: the fine-grained "My likes and comments" group. The master switch
/// gates all three; each row keeps its own persisted value.
enum MyActivityNotification {
  repliesToMyComments(
    'Replies to my comments',
    'When someone replies to a comment you wrote',
  ),
  likesOnMyComments(
    'Likes on my comments',
    'When someone likes a comment you wrote',
  ),
  likesOnMyReplies(
    'Likes on my replies',
    'When someone likes a reply you wrote',
  );

  const MyActivityNotification(this.label, this.description);

  final String label;
  final String description;
}

/// One local profile on this device. Profiles share the library and history
/// but keep their own name, bio, pictures, Kids Mode and Adult Mode flags.
class LocalProfile {
  const LocalProfile({
    required this.id,
    required this.name,
    this.bio = '',
    this.avatarPath,
    this.coverPath,
    this.kidsMode = false,
    this.adultMode = false,
  });

  final String id;
  final String name;
  final String bio;
  final String? avatarPath;
  final String? coverPath;
  final bool kidsMode;
  final bool adultMode;

  LocalProfile copyWith({
    String? name,
    String? bio,
    String? avatarPath,
    String? coverPath,
    bool clearAvatar = false,
    bool clearCover = false,
    bool? kidsMode,
    bool? adultMode,
  }) {
    return LocalProfile(
      id: id,
      name: name ?? this.name,
      bio: bio ?? this.bio,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      coverPath: clearCover ? null : (coverPath ?? this.coverPath),
      kidsMode: kidsMode ?? this.kidsMode,
      adultMode: adultMode ?? this.adultMode,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'bio': bio,
        'avatarPath': avatarPath,
        'coverPath': coverPath,
        'kidsMode': kidsMode,
        'adultMode': adultMode,
      };

  static LocalProfile? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawId = raw['id'];
    final Object? rawName = raw['name'];
    if (rawId is! String || rawId.trim().isEmpty) return null;
    String name = rawName is String ? rawName.trim() : '';
    if (name.isEmpty || name.length > 24) name = 'Profile';
    final String bioRaw = raw['bio'] is String ? raw['bio'] as String : '';
    final String? avatar =
        raw['avatarPath'] is String ? raw['avatarPath'] as String : null;
    final String? cover =
        raw['coverPath'] is String ? raw['coverPath'] as String : null;
    return LocalProfile(
      id: rawId.trim(),
      name: name,
      bio: bioRaw.length > 160 ? bioRaw.substring(0, 160) : bioRaw,
      avatarPath: avatar == null || avatar.isEmpty ? null : avatar,
      coverPath: cover == null || cover.isEmpty ? null : cover,
      kidsMode: raw['kidsMode'] == true,
      adultMode: raw['adultMode'] == true,
    );
  }
}

/// Local, persisted Phase 1 settings.
///
/// Keys use the pref-box-style prefixes from the handoff. No value leaves the
/// device and no service is contacted.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController(this._prefs, {String deviceRegion = 'IN'})
      : _deviceRegion = deviceRegion {
    _read();
    _badgeAccentNotifier.value = _badgeAccent;
  }

  final SharedPreferences _prefs;

  /// CR-76: region used for TMDB requests when the owner has not chosen one.
  /// `main()` supplies the device region; tests default to `IN`.
  final String _deviceRegion;

  AppThemeMode _themeMode = AppThemeMode.dark;
  int _accentIndex = AppAccents.defaultIndex;
  AccentMode _accentMode = AccentMode.preset;
  int _customAccent = 0xFF9B6DFF;
  int _gradientAccent = 0xFFFF5FA2;
  SurfaceStyle _surfaceStyle = SurfaceStyle.glass;
  CardStyle _cardStyle = CardStyle.flat;
  AppCornerStyle _cornerStyle = AppCornerStyle.standard;
  PosterCorner _posterCorner = PosterCorner.standard;
  TextDensity _textDensity = TextDensity.comfortable;
  double _textScale = 1;
  int _glassTint = 0xFF101013;
  bool _badgeAccent = true;
  final ValueNotifier<bool> _badgeAccentNotifier = ValueNotifier<bool>(true);
  String _fontFamily = 'Inter';
  bool _reduceMotion = false;
  bool _profileDanceEnabled = true;
  AppAnimationStyle _animationStyle = AppAnimationStyle.normal;
  PerformanceMode _performanceMode = PerformanceMode.auto;
  bool _autoPerformanceActive = false;
  int _autoJankWindows = 0;
  int _autoCalmWindows = 0;
  double _glassIntensity = 1;
  bool _rotatingBackground = true;
  bool _kenBurns = true;
  LaunchAnimationMode _launchMode = LaunchAnimationMode.full;
  bool _hapticsEnabled = true;
  AppFace _appFace = AppFace.x;
  bool _profileSelected = false;
  bool _onboardingComplete = false;

  /// Local profiles (CR-18). The active profile's fields are mirrored in the
  /// legacy single-profile keys below so existing readers and stored installs
  /// keep working. The full list lives under `profile_prefs.profiles`.
  String _profileName = 'You';
  String _profileBio = '';
  String? _profileAvatarPath;
  String? _profileCoverPath;
  bool _profileKidsMode = false;
  bool _profileAdultMode = false;
  final List<LocalProfile> _profiles = <LocalProfile>[];
  String _activeProfileId = 'you';

  /// The single v1 content-type holder. Persisted; Movies & Series is the
  /// default. Songs and Visuals are not part of this enum.
  ContentType _contentType = ContentType.movieTv;

  final Map<String, LibraryEntry> _library = <String, LibraryEntry>{};
  final Map<String, TitleSnapshot> _titleSnapshots = <String, TitleSnapshot>{};
  final List<HistoryEntry> _history = <HistoryEntry>[];
  final List<ProgressEntry> _progress = <ProgressEntry>[];
  final List<DeletedLibraryEntry> _deleted = <DeletedLibraryEntry>[];
  final List<CustomList> _customLists = <CustomList>[];
  final List<String> _recentSearches = <String>[];
  bool _incognito = false;
  bool _librarySeeded = false;

  /// CR-30: chosen content language and whether the first-launch sheet has
  /// been answered (choice or Skip). `English` is the neutral default.
  String _contentLanguage = 'English';
  bool _contentLanguageChosen = false;

  /// The first-open language step is versioned so installs that already
  /// answered the old one-line flag still see the new picker exactly once.
  static const int contentOnboardingVersionCurrent = 1;
  int _contentOnboardingVersion = 0;

  /// Per-type rail order. CR-04 makes the Home catalogue configurable for
  /// each content type, so a change to Anime never reshuffles Movies.
  final Map<ContentType, List<String>> _homeRowsOrderByType =
      <ContentType, List<String>>{
    for (final ContentType type in ContentType.values)
      type: List<String>.of(defaultRailIdsFor(type)),
  };
  final Map<ContentType, Set<String>> _homeRowsHiddenByType =
      <ContentType, Set<String>>{
    for (final ContentType type in ContentType.values) type: <String>{},
  };

  PosterStyle _posterStyle = PosterStyle.poster;
  bool _showPosterTitle = true;
  bool _showPosterRating = true;

  bool _showSubtitlesControl = true;

  bool _companionEnabled = true;
  bool _decorativeArtwork = false;

  final Map<NotificationCategory, bool> _notifications =
      <NotificationCategory, bool>{
    for (final NotificationCategory category in NotificationCategory.values)
      category: category.defaultValue,
  };

  /// CR-62 social group. The master is off by default like the other optional
  /// categories; the sub-toggles keep an individual value for when it is on.
  bool _myActivityNotifications = false;
  final Map<MyActivityNotification, bool> _myActivity =
      <MyActivityNotification, bool>{
    for (final MyActivityNotification kind in MyActivityNotification.values)
      kind: true,
  };

  /// S14 local fixture inbox state. Read/dismissed ids are content state, not
  /// settings, so "Reset all settings" never clears them.
  final Set<String> _readNotifications = <String>{};
  final Set<String> _dismissedNotifications = <String>{};

  MangaDirection _mangaDirection = MangaDirection.longStrip;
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

  /// Batch A3 CR-48/CR-50 privacy and playback switches.
  bool _onlineMetadata = true;
  ImageLoadPolicy _loadImages = ImageLoadPolicy.always;
  TrailerAutoplayPolicy _autoplayTrailers = TrailerAutoplayPolicy.always;

  /// CR-76: TMDB metadata language and region. The language starts from the
  /// Content language; both are independently editable in Privacy and persist.
  String _metadataLanguage = 'English';
  String _metadataRegion = 'IN';

  void _read() {
    _dropRetiredTokenKeys();
    final String? storedMode = _prefs.getString('theme_prefs.mode');
    if (storedMode != null) {
      _themeMode = AppThemeMode.values.firstWhere(
        (AppThemeMode mode) => mode.name == storedMode,
        orElse: () => AppThemeMode.dark,
      );
    } else if (_prefs.getBool('theme_prefs.amoled') ?? false) {
      _themeMode = AppThemeMode.amoled;
    }
    _accentIndex = _prefs.getInt('theme_prefs.accent') ?? _accentIndex;
    if (_accentIndex < 0 || _accentIndex >= AppAccents.options.length) {
      _accentIndex = AppAccents.defaultIndex;
    }
    _accentMode = _enumByName(
      AccentMode.values,
      _prefs.getString('theme_prefs.accentMode'),
      _accentMode,
    );
    _customAccent = _prefs.getInt('theme_prefs.customAccent') ?? _customAccent;
    _gradientAccent =
        _prefs.getInt('theme_prefs.gradientAccent') ?? _gradientAccent;
    _surfaceStyle = _enumByName(
      SurfaceStyle.values,
      _prefs.getString('theme_prefs.surfaceStyle'),
      _surfaceStyle,
    );
    _cardStyle = _enumByName(
      CardStyle.values,
      _prefs.getString('theme_prefs.cardStyle'),
      _cardStyle,
    );
    _cornerStyle = _enumByName(
      AppCornerStyle.values,
      _prefs.getString('theme_prefs.corners'),
      _cornerStyle,
    );
    _posterCorner = _enumByName(
      PosterCorner.values,
      _prefs.getString('poster_prefs.corner'),
      _posterCorner,
    );
    _textDensity = _enumByName(
      TextDensity.values,
      _prefs.getString('theme_prefs.textDensity'),
      _textDensity,
    );
    _textScale = (_prefs.getDouble('theme_prefs.textScale') ?? _textScale)
        .clamp(0.85, 1.30)
        .toDouble();
    _glassTint = _prefs.getInt('theme_prefs.glassTint') ?? _glassTint;
    _badgeAccent = _prefs.getBool('theme_prefs.badgeAccent') ?? _badgeAccent;
    _fontFamily = _prefs.getString('theme_prefs.font') ?? _fontFamily;
    if (!const <String>{'System', 'Inter', 'Nunito', 'Noto Sans'}
        .contains(_fontFamily)) {
      _fontFamily = 'Inter';
    }
    _reduceMotion = _prefs.getBool('theme_prefs.reduceMotion') ?? _reduceMotion;
    _profileDanceEnabled =
        _prefs.getBool('appearance.profileDance') ?? _profileDanceEnabled;
    _animationStyle = AppAnimationStyle.fromStored(
      _prefs.getString('theme_prefs.animationStyle'),
    );
    _performanceMode = _enumByName(
      PerformanceMode.values,
      _prefs.getString('theme_prefs.performanceMode'),
      _performanceMode,
    );
    _glassIntensity =
        (_prefs.getDouble('theme_prefs.glassIntensity') ?? _glassIntensity)
            .clamp(0.0, 1.4)
            .toDouble();
    _rotatingBackground = _prefs.getBool('profile_prefs.rotatingBackground') ??
        _rotatingBackground;
    _kenBurns = _prefs.getBool('profile_prefs.kenBurns') ?? _kenBurns;
    final String? storedLaunchMode =
        _prefs.getString('startup_prefs.launchAnimationMode');
    if (storedLaunchMode != null) {
      _launchMode = LaunchAnimationMode.fromStorage(storedLaunchMode);
    } else {
      // Migration from the Phase 4.1 boolean: on -> Full, off -> Off.
      final bool? legacyLaunch =
          _prefs.getBool('startup_prefs.launchAnimation');
      if (legacyLaunch != null) {
        _launchMode =
            legacyLaunch ? LaunchAnimationMode.full : LaunchAnimationMode.off;
      }
    }
    _hapticsEnabled = _prefs.getBool('theme_prefs.haptics') ?? _hapticsEnabled;

    _appFace = AppFace.fromStorage(
      _prefs.getString('app_face_prefs.selected'),
    );
    _profileSelected =
        _prefs.getBool('profile_prefs.selected') ?? _profileSelected;
    _profileName = _prefs.getString('profile_prefs.name') ?? _profileName;
    if (_profileName.trim().isEmpty || _profileName.trim().length > 24) {
      _profileName = 'You';
    } else {
      _profileName = _profileName.trim();
    }
    _profileBio = _prefs.getString('profile_prefs.bio') ?? _profileBio;
    if (_profileBio.length > 160) {
      _profileBio = _profileBio.substring(0, 160);
    }
    _profileAvatarPath = _prefs.getString('profile_prefs.avatarPath');
    _profileCoverPath = _prefs.getString('profile_prefs.coverPath');
    _profileKidsMode =
        _prefs.getBool('profile_prefs.kidsMode') ?? _profileKidsMode;
    _profileAdultMode =
        _prefs.getBool('profile_prefs.adultMode') ?? _profileAdultMode;
    _readProfiles();
    _onboardingComplete =
        _prefs.getBool('onboarding_prefs.complete') ?? _onboardingComplete;

    _contentType = ContentTypeInfo.fromStorage(
      _prefs.getString('content_prefs.type'),
    );
    // The app always opens on Movies & Series unless the user explicitly
    // chose another default content type in App preferences. "Remember last"
    // no longer restores whatever section was open at the previous shutdown.
    _contentType = switch (_prefs.getString('app.startupType')) {
      'Anime' => ContentType.anime,
      'Manga' => ContentType.manga,
      'Novels' => ContentType.novel,
      _ => ContentType.movieTv,
    };
    _contentLanguage =
        _prefs.getString('content_prefs.language') ?? _contentLanguage;
    _contentLanguageChosen = _prefs.getBool('content_prefs.languageChosen') ??
        _contentLanguageChosen;
    _contentOnboardingVersion =
        _prefs.getInt('content_prefs.onboardingVersion') ??
            _contentOnboardingVersion;

    _readLibrary();
    _readProgress();
    _recentSearches
      ..clear()
      ..addAll(_prefs.getStringList('search_prefs.recent') ?? <String>[]);
    _incognito = _prefs.getBool('history_prefs.incognito') ?? _incognito;

    // Migration: Phase 3 stored one global five-row order. It belongs to
    // Movies & Series; the other types start from the Phase 4 catalogue.
    final List<String>? legacyOrder =
        _prefs.getStringList('home_rows_prefs.order');
    if (legacyOrder != null && legacyOrder.isNotEmpty) {
      _homeRowsOrderByType[ContentType.movieTv] = List<String>.of(legacyOrder);
    }
    _homeRowsHiddenByType[ContentType.movieTv]!.addAll(
      _prefs.getStringList('home_rows_prefs.hidden') ?? const <String>[],
    );
    for (final ContentType type in ContentType.values) {
      final List<String>? order =
          _prefs.getStringList('home_rows_prefs.${type.name}.order');
      if (order != null && order.isNotEmpty) {
        _homeRowsOrderByType[type] = List<String>.of(order);
      }
      _homeRowsHiddenByType[type]!.addAll(
        _prefs.getStringList('home_rows_prefs.${type.name}.hidden') ??
            const <String>[],
      );
    }
    _normalizeAllHomeRows();

    _posterStyle = _enumByName(
      PosterStyle.values,
      _prefs.getString('poster_prefs.style'),
      PosterStyle.poster,
    );
    _showPosterTitle =
        _prefs.getBool('poster_prefs.showTitle') ?? _showPosterTitle;
    _showPosterRating =
        _prefs.getBool('poster_prefs.showRating') ?? _showPosterRating;

    _showSubtitlesControl =
        _prefs.getBool('playback_prefs.subtitles') ?? _showSubtitlesControl;
    // CR-43: the old audio-track toggle had no consumer and the local player
    // has no track-selection API. Drop its stored value instead of keeping a
    // dead preference behind a hidden row.
    _prefs.remove('playback_prefs.audio');

    _companionEnabled =
        _prefs.getBool('home_prefs.companion') ?? _companionEnabled;
    _decorativeArtwork =
        _prefs.getBool('home_prefs.artwork') ?? _decorativeArtwork;

    // Paged manga used to open at Fit width (and later Original), which clipped
    // the bottom/sides of tall source pages. Move existing installs to the
    // full-page default once. A choice made after this flag still persists.
    if (_prefs.getBool('settings_prefs.reader.manga.fitScreenMigrated') !=
        true) {
      final String? scale =
          _prefs.getString('settings_prefs.reader.manga.imageScale');
      if (scale == 'Fit width' || scale == 'Original') {
        _writeString(
          'settings_prefs.reader.manga.imageScale',
          'Fit screen',
        );
      }
      _writeBool('settings_prefs.reader.manga.fitScreenMigrated', true);
    }

    // Manga reading now defaults to Long strip so pages stack at full height.
    // Move existing installs once; an explicit choice after this flag wins.
    if (_prefs.getBool('settings_prefs.reader.manga.longStripDefaultMigrated') !=
        true) {
      final String? direction =
          _prefs.getString('reader_prefs.mangaDirection');
      if (direction == MangaDirection.vertical.name) {
        _writeString(
          'reader_prefs.mangaDirection',
          MangaDirection.longStrip.name,
        );
      }
      _writeBool(
        'settings_prefs.reader.manga.longStripDefaultMigrated',
        true,
      );
    }

    for (final NotificationCategory category in NotificationCategory.values) {
      _notifications[category] = _prefs.getBool(
            'notification_prefs.${category.name}',
          ) ??
          category.defaultValue;
    }
    _notifications[NotificationCategory.accountSecurity] = true;

    _myActivityNotifications =
        _prefs.getBool('notification_prefs.myActivity') ??
            _myActivityNotifications;
    for (final MyActivityNotification kind in MyActivityNotification.values) {
      _myActivity[kind] =
          _prefs.getBool('notification_prefs.myActivity.${kind.name}') ?? true;
    }

    _readNotifications
      ..clear()
      ..addAll(
        _prefs.getStringList('notification_prefs.read') ?? const <String>[],
      );
    _dismissedNotifications
      ..clear()
      ..addAll(
        _prefs.getStringList('notification_prefs.dismissed') ??
            const <String>[],
      );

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

    _onlineMetadata =
        _prefs.getBool('metadata_prefs.online') ?? _onlineMetadata;
    final String? images = _prefs.getString('metadata_prefs.images');
    if (images != null) {
      _loadImages = ImageLoadPolicy.values.firstWhere(
        (ImageLoadPolicy value) => value.name == images,
        orElse: () => _loadImages,
      );
    }
    final String? autoplay = _prefs.getString('trailer_prefs.autoplay');
    if (autoplay != null) {
      _autoplayTrailers = TrailerAutoplayPolicy.values.firstWhere(
        (TrailerAutoplayPolicy value) => value.name == autoplay,
        orElse: () => _autoplayTrailers,
      );
    }
    final String? metadataLanguage =
        _prefs.getString('metadata_prefs.language');
    if (metadataLanguage != null && metadataLanguage.trim().isNotEmpty) {
      _metadataLanguage = metadataLanguage.trim();
    } else {
      // Choosing an audio language must never translate catalogue titles. Only
      // the explicit Metadata language preference does that; the default stays
      // English so Home names remain as before.
      _metadataLanguage = 'English';
    }
    final String? metadataRegion = _prefs.getString('metadata_prefs.region');
    if (metadataRegion != null &&
        RegExp(r'^[A-Za-z]{2}$').hasMatch(metadataRegion.trim())) {
      _metadataRegion = metadataRegion.trim().toUpperCase();
    } else {
      _metadataRegion = _deviceRegion;
    }
  }

  bool get onlineMetadata => _onlineMetadata;
  ImageLoadPolicy get loadImages => _loadImages;
  TrailerAutoplayPolicy get autoplayTrailers => _autoplayTrailers;
  String get metadataLanguage => _metadataLanguage;
  String get metadataRegion => _metadataRegion;

  set onlineMetadata(bool value) {
    if (_onlineMetadata == value) return;
    _onlineMetadata = value;
    _writeBool('metadata_prefs.online', value);
    notifyListeners();
  }

  set loadImages(ImageLoadPolicy value) {
    if (_loadImages == value) return;
    _loadImages = value;
    _writeString('metadata_prefs.images', value.name);
    notifyListeners();
  }

  set autoplayTrailers(TrailerAutoplayPolicy value) {
    if (_autoplayTrailers == value) return;
    _autoplayTrailers = value;
    _writeString('trailer_prefs.autoplay', value.name);
    notifyListeners();
  }

  set metadataLanguage(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty || _metadataLanguage == trimmed) return;
    _metadataLanguage = trimmed;
    _writeString('metadata_prefs.language', trimmed);
    notifyListeners();
  }

  set metadataRegion(String value) {
    final String region = value.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(region) || _metadataRegion == region) {
      return;
    }
    _metadataRegion = region;
    _writeString('metadata_prefs.region', region);
    notifyListeners();
  }

  void _readLibrary() {
    _library.clear();
    _titleSnapshots.clear();
    _history.clear();
    _deleted.clear();
    _customLists.clear();
    for (final String raw
        in _prefs.getStringList('library_prefs.custom_lists') ??
            const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final CustomList? list = CustomList.fromJson(json);
      if (list != null) _customLists.add(list);
    }
    for (final String raw
        in _prefs.getStringList('library_prefs.entries') ?? const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final LibraryEntry? entry = LibraryEntry.fromJson(json);
      if (entry != null) _library[entry.titleId] = entry;
    }
    for (final String raw
        in _prefs.getStringList('library_prefs.titles') ?? const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final TitleSnapshot? snapshot = TitleSnapshot.fromJson(json);
      if (snapshot != null) _titleSnapshots[snapshot.id] = snapshot;
    }
    for (final String raw
        in _prefs.getStringList('library_prefs.history') ?? const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final HistoryEntry? entry = HistoryEntry.fromJson(json);
      if (entry != null) _history.add(entry);
    }
    for (final String raw
        in _prefs.getStringList('library_prefs.deleted') ?? const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final DeletedLibraryEntry? entry = DeletedLibraryEntry.fromJson(json);
      if (entry != null) _deleted.add(entry);
    }
    _librarySeeded = _prefs.getBool('library_prefs.seeded') ?? _librarySeeded;

    // Drop memberships that point at a deleted list or at a list owned by a
    // different content type. This can only come from hand-edited storage or a
    // partially restored backup; normal deletes clean every entry.
    final Map<String, ContentType> listTypes = <String, ContentType>{
      for (final CustomList list in _customLists) list.id: list.contentType,
    };
    for (final String id in _library.keys.toList()) {
      final LibraryEntry entry = _library[id]!;
      final Set<String> valid = entry.customListIds
          .where((String listId) => listTypes[listId] == entry.contentType)
          .toSet();
      if (valid.length == entry.customListIds.length) continue;
      final LibraryEntry updated = entry.copyWith(customListIds: valid);
      if (!updated.hasAnyMembership) {
        _library.remove(id);
      } else {
        _library[id] = updated;
      }
    }
  }

  void _readProgress() {
    _progress.clear();
    for (final String raw
        in _prefs.getStringList('progress_prefs.entries') ?? const <String>[]) {
      final Map<String, Object?>? json = _decodeJson(raw);
      if (json == null) continue;
      final ProgressEntry? entry = ProgressEntry.fromJson(json);
      if (entry != null) _progress.add(entry);
    }
    _progress.sort(
      (ProgressEntry a, ProgressEntry b) => b.updatedAt.compareTo(a.updatedAt),
    );
  }

  static Map<String, Object?>? _decodeJson(String raw) {
    try {
      final Object? value = jsonDecode(raw);
      if (value is! Map) return null;
      return value.map<String, Object?>(
        (Object? key, Object? value) =>
            MapEntry<String, Object?>('$key', value),
      );
    } catch (_) {
      return null;
    }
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
  AppThemeMode get themeMode => _themeMode;
  bool get amoled => _themeMode == AppThemeMode.amoled;
  bool get dim => _themeMode == AppThemeMode.dim;
  bool get lightMode => _themeMode == AppThemeMode.light;
  int get accentIndex => _accentIndex;
  AccentMode get accentMode => _accentMode;
  int get customAccentValue => _customAccent;
  int get gradientAccentValue => _gradientAccent;

  /// The effective accent. Gradient uses its first stop; Dynamic falls back to
  /// the custom accent because the optional dynamic_color package is not
  /// bundled in this offline build.
  Color get accent {
    switch (_accentMode) {
      case AccentMode.preset:
        return AppAccents.options[_accentIndex].color;
      case AccentMode.custom:
      case AccentMode.gradient:
      case AccentMode.dynamic:
        return Color(_customAccent);
    }
  }

  Color get customAccentColor => Color(_customAccent);
  Color get gradientAccentColor => Color(_gradientAccent);
  Color? get accentSecond =>
      _accentMode == AccentMode.gradient ? Color(_gradientAccent) : null;
  bool get gradientAccent => _accentMode == AccentMode.gradient;
  bool get dynamicAccent => _accentMode == AccentMode.dynamic;
  String get accentLabel {
    switch (_accentMode) {
      case AccentMode.preset:
        return AppAccents.options[_accentIndex].name;
      case AccentMode.custom:
        return 'Custom';
      case AccentMode.gradient:
        return 'Gradient';
      case AccentMode.dynamic:
        return 'Dynamic';
    }
  }

  SurfaceStyle get surfaceStyle => _surfaceStyle;
  CardStyle get cardStyle => _cardStyle;
  AppCornerStyle get cornerStyle => _cornerStyle;
  PosterCorner get posterCorner => _posterCorner;
  TextDensity get textDensity => _textDensity;
  double get textScale => _textScale;
  Color get glassTintColor => Color(_glassTint);
  bool get badgeAccent => _badgeAccent;

  /// Separate notifier for the star/border badge accent. Poster badges listen
  /// to this instead of the whole settings tree, so unrelated settings
  /// notifications do not repaint every visible pill.
  ValueListenable<bool> get badgeAccentListenable => _badgeAccentNotifier;

  String get fontFamily => _fontFamily;
  bool get reduceMotion => _reduceMotion;

  /// CR-53: Settings > Appearance > Profile dance animation.
  bool get profileDanceEnabled => _profileDanceEnabled;
  AppAnimationStyle get animationStyle => _animationStyle;
  PerformanceMode get performanceMode => _performanceMode;
  double get glassIntensity => _glassIntensity;
  bool get rotatingBackground => _rotatingBackground;
  bool get kenBurns => _kenBurns;
  LaunchAnimationMode get launchAnimationMode => _launchMode;

  /// Legacy boolean view kept for older widgets and tests.
  bool get launchAnimation => _launchMode != LaunchAnimationMode.off;
  bool get hapticsEnabled => _hapticsEnabled;
  AppFace get appFace => _appFace;

  /// CR-55: Settings > Appearance > Collapse dock while scrolling.
  bool get collapseDockOnScroll => getPref<bool>('app.dockCollapse', true);

  /// True when decorative motion should be suppressed for any reason.
  bool get motionDisabled =>
      _reduceMotion || _animationStyle == AppAnimationStyle.off;

  /// CR-22/CR-45: Performance mode On trims blur, parallax, shimmer and Ken
  /// Burns. Auto turns On for real when sustained jank or a low-RAM device is
  /// detected; a user choice of Off is never overridden.
  bool get performanceModeOn =>
      _performanceMode == PerformanceMode.on ||
      (_performanceMode == PerformanceMode.auto && _autoPerformanceActive);

  bool get autoPerformanceActive => _autoPerformanceActive;

  /// Zero blur when Performance mode is effective; full sigma otherwise.
  double get glassBlurScale => performanceModeOn ? 0 : 1;

  /// Feeds one frame-recorder window into the Auto governor. Two bad windows
  /// in a row enable the reduced mode; six calm windows restore full effects.
  void noteFrameSummary({
    required double jankyPercent,
    required double totalP90Ms,
    required double budgetMs,
  }) {
    if (_performanceMode != PerformanceMode.auto) return;
    final bool bad = jankyPercent > 15 || totalP90Ms > budgetMs * 1.5;
    if (bad) {
      _autoJankWindows += 1;
      _autoCalmWindows = 0;
      if (_autoJankWindows >= 2 && !_autoPerformanceActive) {
        _autoPerformanceActive = true;
        notifyListeners();
      }
    } else {
      _autoJankWindows = 0;
      _autoCalmWindows += 1;
      if (_autoCalmWindows >= 6 && _autoPerformanceActive) {
        _autoPerformanceActive = false;
        notifyListeners();
      }
    }
  }

  /// Android's ActivityManager.isLowRamDevice() via a local channel. Auto
  /// starts in the reduced mode on such devices; On/Off are left alone.
  void applyLowRamDevice(bool lowRam) {
    if (!lowRam || _performanceMode != PerformanceMode.auto) return;
    if (_autoPerformanceActive) return;
    _autoPerformanceActive = true;
    notifyListeners();
  }

  /// Ken Burns stays off when the user turned it off or asked for performance.
  bool get kenBurnsActive => _kenBurns && !performanceModeOn;

  /// Parallax, hero transitions and ambient timers respect both switches.
  bool get ambientMotionEnabled => !motionDisabled && !performanceModeOn;

  /// Shimmer is decorative; reduce motion and Performance mode both skip it.
  bool get shimmerEnabled => !motionDisabled && !performanceModeOn;

  double get motionScale {
    switch (_animationStyle) {
      case AppAnimationStyle.off:
        return 0;
      case AppAnimationStyle.subtle:
        return 0.55;
      case AppAnimationStyle.normal:
        return 1;
      case AppAnimationStyle.expressive:
        return 1.15;
    }
  }

  void setThemeMode(AppThemeMode value) {
    if (_themeMode == value) return;
    _themeMode = value;
    _writeString('theme_prefs.mode', value.name);
    _writeBool('theme_prefs.amoled', value == AppThemeMode.amoled);
    notifyListeners();
  }

  /// Compatibility setter for the Phase 1 two-state control.
  void setAmoled(bool value) {
    setThemeMode(value ? AppThemeMode.amoled : AppThemeMode.dark);
  }

  void setAccentIndex(int value) {
    if (value < 0 ||
        value >= AppAccents.options.length ||
        value == _accentIndex) {
      return;
    }
    _accentIndex = value;
    _writeInt('theme_prefs.accent', value);
    if (_accentMode != AccentMode.preset) {
      _accentMode = AccentMode.preset;
      _writeString('theme_prefs.accentMode', _accentMode.name);
    }
    notifyListeners();
  }

  void setAccentMode(AccentMode value) {
    if (_accentMode == value) return;
    _accentMode = value;
    _writeString('theme_prefs.accentMode', value.name);
    notifyListeners();
  }

  void setCustomAccent(Color value) {
    final int argb = value.toARGB32();
    if (_customAccent == argb) return;
    _customAccent = argb;
    _writeInt('theme_prefs.customAccent', argb);
    if (_accentMode != AccentMode.custom &&
        _accentMode != AccentMode.gradient &&
        _accentMode != AccentMode.dynamic) {
      _accentMode = AccentMode.custom;
      _writeString('theme_prefs.accentMode', _accentMode.name);
    }
    notifyListeners();
  }

  void setGradientAccent(Color value) {
    final int argb = value.toARGB32();
    if (_gradientAccent == argb) return;
    _gradientAccent = argb;
    _writeInt('theme_prefs.gradientAccent', argb);
    notifyListeners();
  }

  void setSurfaceStyle(SurfaceStyle value) {
    if (_surfaceStyle == value) return;
    _surfaceStyle = value;
    _writeString('theme_prefs.surfaceStyle', value.name);
    notifyListeners();
  }

  void setCardStyle(CardStyle value) {
    if (_cardStyle == value) return;
    _cardStyle = value;
    _writeString('theme_prefs.cardStyle', value.name);
    notifyListeners();
  }

  void setCornerStyle(AppCornerStyle value) {
    if (_cornerStyle == value) return;
    _cornerStyle = value;
    _writeString('theme_prefs.corners', value.name);
    notifyListeners();
  }

  void setPosterCorner(PosterCorner value) {
    if (_posterCorner == value) return;
    _posterCorner = value;
    _writeString('poster_prefs.corner', value.name);
    notifyListeners();
  }

  void setTextDensity(TextDensity value) {
    if (_textDensity == value) return;
    _textDensity = value;
    _writeString('theme_prefs.textDensity', value.name);
    notifyListeners();
  }

  void setTextScale(double value) {
    final double clamped = value.clamp(0.85, 1.30).toDouble();
    if (_textScale == clamped) return;
    _textScale = clamped;
    _writeDouble('theme_prefs.textScale', clamped);
    notifyListeners();
  }

  void setGlassTint(Color value) {
    final int argb = value.toARGB32();
    if (_glassTint == argb) return;
    _glassTint = argb;
    _writeInt('theme_prefs.glassTint', argb);
    notifyListeners();
  }

  void setBadgeAccent(bool value) {
    if (_badgeAccent == value) return;
    _badgeAccent = value;
    _badgeAccentNotifier.value = value;
    _writeBool('theme_prefs.badgeAccent', value);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CR-34 generic preference store
  // ---------------------------------------------------------------------------

  /// CR-71: MOVEXA is free. Tokens, the mock ledger and companion locks are
  /// retired; their local keys are removed once on upgrade so no stale
  /// balance or paid unlock can reappear. Backups never carried these keys.
  void _dropRetiredTokenKeys() {
    for (final String key in _prefs.getKeys().toList()) {
      if (key.startsWith('settings_prefs.tokens.') ||
          key == 'settings_prefs.companion.mockTokens' ||
          key == 'settings_prefs.companion.unlocked') {
        _prefs.remove(key);
      }
    }
  }

  /// Settings that do not need a bespoke controller field (reader, player and
  /// app preferences) are persisted under `settings_prefs.<key>`. Values stay
  /// local and every setter notifies listeners so previews update live.
  T getPref<T>(String key, T fallback) {
    final Object? value = _prefs.get('settings_prefs.$key');
    return value is T ? value : fallback;
  }

  /// Snapshot of stored keys that start with [prefix]. Diagnostics only; this
  /// never mutates storage and the returned list is safe to modify.
  List<String> prefKeys(String prefix) {
    return <String>[
      for (final String key in _prefs.getKeys())
        if (key.startsWith(prefix)) key,
    ];
  }

  void setPrefBool(String key, bool value) {
    if (getPref<bool>(key, !value) == value) return;
    _writeBool('settings_prefs.$key', value);
    notifyListeners();
  }

  /// Writes a bool pref without notifying listeners. Bookkeeping that has its
  /// own explicit revision or is only read on the next build belongs here so
  /// it cannot rebuild every settings-dependent widget in the app.
  void setPrefBoolQuiet(String key, bool value) {
    if (getPref<bool>(key, !value) == value) return;
    _writeBool('settings_prefs.$key', value);
  }

  void setPrefInt(String key, int value) {
    if (getPref<int>(key, value + 1) == value) return;
    _writeInt('settings_prefs.$key', value);
    notifyListeners();
  }

  /// Writes an int pref without notifying listeners.
  ///
  /// Playback position is saved every few seconds. Those writes only need to
  /// survive a restart; they must not rebuild every settings-dependent widget
  /// in the app, which froze the video for a frame each time.
  void setPrefIntQuiet(String key, int value) {
    if (getPref<int>(key, value + 1) == value) return;
    _writeInt('settings_prefs.$key', value);
  }

  void setPrefDouble(String key, double value) {
    if (getPref<double>(key, value + 1) == value) return;
    _writeDouble('settings_prefs.$key', value);
    notifyListeners();
  }

  /// Writes a double pref without notifying listeners.
  void setPrefDoubleQuiet(String key, double value) {
    if (getPref<double>(key, value + 1) == value) return;
    _writeDouble('settings_prefs.$key', value);
  }

  void setPrefString(String key, String value) {
    if (getPref<String>(key, '') == value) return;
    _writeString('settings_prefs.$key', value);
    notifyListeners();
  }

  /// Writes a string pref without notifying listeners.
  void setPrefStringQuiet(String key, String value) {
    if (getPref<String>(key, '') == value) return;
    _writeString('settings_prefs.$key', value);
  }

  void resetPrefs(Iterable<String> keys) {
    for (final String key in keys) {
      _prefs.remove('settings_prefs.$key');
    }
    notifyListeners();
  }

  /// Resets every settings group. Library, lists, history, profiles, progress,
  /// downloads and the recycle bin are never touched.
  void resetAllSettings() {
    resetAppearance();
    resetReader();
    resetPosterCards();
    resetNotifications();
    resetDownloads();
    resetPlayerControls();
    resetTapZones();
    for (final ContentType type in ContentType.values) {
      resetHomeRowsFor(type);
    }
    resetCompanionArtwork();
    resetAppFace();
    _incognito = false;
    _writeBool('history_prefs.incognito', false);
    _contentLanguage = 'English';
    _contentLanguageChosen = true;
    _contentOnboardingVersion = contentOnboardingVersionCurrent;
    _writeString('content_prefs.language', _contentLanguage);
    _writeBool('content_prefs.languageChosen', true);
    _writeInt(
      'content_prefs.onboardingVersion',
      contentOnboardingVersionCurrent,
    );
    _metadataLanguage = 'English';
    _metadataRegion = _deviceRegion;
    _prefs.remove('metadata_prefs.language');
    _prefs.remove('metadata_prefs.region');
    for (final String key in <String>[
      'reader.manga.orientation',
      'reader.manga.imageScale',
      'reader.manga.background',
      'reader.manga.invertTapZones',
      'reader.manga.volumeKeys',
      'reader.manga.pageNumberOverlay',
      'reader.manga.keepScreenOn',
      'reader.manga.brightness',
      'reader.manga.grayscale',
      'reader.manga.invert',
      'reader.manga.doubleTapZoom',
      'reader.manga.webtoonPadding',
      'reader.manga.tapZones',
      'reader.manga.invertTapZonesMode',
      'reader.manga.sidePadding',
      'reader.manga.smoothAutoScroll',
      'reader.manga.animatePageTransitions',
      'reader.manga.aiEnhance',
      'reader.manga.splitWidePages',
      'reader.manga.rotateWidePages',
      'reader.manga.disableZoomOut',
      'reader.manga.longStripGapCropBorders',
      'reader.manga.verticalNavigator',
      'reader.manga.cutoutArea',
      'reader.manga.actionsOnLongTap',
      'reader.manga.alwaysShowChapterTransition',
      'reader.manga.flashOnPageChange',
      'reader.manga.autoWebtoon',
      'reader.manga.customBrightness',
      'reader.manga.customColorFilter',
      'reader.manga.customGrayscale',
      'reader.manga.customInverted',
      'reader.novel.font',
      'reader.novel.paragraphSpacing',
      'reader.novel.margins',
      'reader.novel.alignment',
      'reader.novel.firstLineIndent',
      'reader.novel.bold',
      'reader.novel.brightness',
      'reader.novel.cutoutArea',
      'reader.novel.customBrightness',
      'reader.novel.customGrayscale',
      'reader.novel.customInverted',
      'reader.novel.scrollMode',
      'reader.novel.volumeKeys',
      'reader.novel.keepScreenOn',
      'reader.novel.orientation',
      'reader.novel.autoScrollSpeed',
      'player.orientation',
      'player.lock',
      'player.gestures',
      'player.seekStep',
      'player.defaultSpeed',
      'player.speedList',
      'player.resumePrompt',
      'player.subtitleSize',
      'player.subtitleColour',
      'player.subtitleOutline',
      'player.subtitleBackground',
      'player.subtitlePosition',
      'player.subtitleDelay',
      'player.aspect',
      'player.controlsHide',
      'player.showClock',
      'player.showBattery',
      'player.showRemaining',
      'player.keepScreenOn',
      'player.brightnessSensitivity',
      'player.volumeSensitivity',
      'player.swipeSeek',
      'player.hold2x',
      'player.quality',
      'player.audioLanguage',
      'player.autoplayNext',
      'player.closeConfirmation',
      'player.megaSkip',
      'player.showQualityLabel',
      'player.infoOverlay',
      'player.aiUpscale',
      'player.decoder',
      'player.renderProfile',
      'player.info.source',
      'player.info.format',
      'player.info.speed',
      'player.info.sleep',
      'player.nextEpisodePopup',
      'player.nextEpisodeCountdown',
      'player.seekButtons',
      'player.controlsTop',
      'player.controlsLeft',
      'player.controlsRight',
      'app.startupType',
      'app.startTab',
      'app.startTab.last',
      'app.largeTapTargets',
      'app.highContrast',
      'app.boldText',
      'app.cacheSize',
    ]) {
      _prefs.remove('settings_prefs.$key');
    }
    for (final String key in _prefs.getKeys().toList()) {
      if (key.startsWith('settings_prefs.reader.manga.series.')) {
        _prefs.remove(key);
      }
    }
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

  void setProfileDanceEnabled(bool value) {
    if (_profileDanceEnabled == value) return;
    _profileDanceEnabled = value;
    _writeBool('appearance.profileDance', value);
    notifyListeners();
  }

  void setAnimationStyle(AppAnimationStyle value) {
    if (_animationStyle == value) return;
    _animationStyle = value;
    _writeString('theme_prefs.animationStyle', value.name);
    notifyListeners();
  }

  void setPerformanceMode(PerformanceMode value) {
    if (_performanceMode == value) return;
    _performanceMode = value;
    _autoPerformanceActive = false;
    _autoJankWindows = 0;
    _autoCalmWindows = 0;
    _writeString('theme_prefs.performanceMode', value.name);
    notifyListeners();
  }

  void setGlassIntensity(double value) {
    final double clamped = value.clamp(0.0, 1.4).toDouble();
    if (_glassIntensity == clamped) return;
    _glassIntensity = clamped;
    _writeDouble('theme_prefs.glassIntensity', clamped);
    notifyListeners();
  }

  void setRotatingBackground(bool value) {
    if (_rotatingBackground == value) return;
    _rotatingBackground = value;
    _writeBool('profile_prefs.rotatingBackground', value);
    notifyListeners();
  }

  void setKenBurns(bool value) {
    if (_kenBurns == value) return;
    _kenBurns = value;
    _writeBool('profile_prefs.kenBurns', value);
    notifyListeners();
  }

  void setCollapseDockOnScroll(bool value) =>
      setPrefBool('app.dockCollapse', value);

  void setLaunchAnimationMode(LaunchAnimationMode value) {
    if (_launchMode == value) return;
    _launchMode = value;
    _writeString('startup_prefs.launchAnimationMode', value.name);
    _writeBool(
      'startup_prefs.launchAnimation',
      value != LaunchAnimationMode.off,
    );
    notifyListeners();
  }

  void setLaunchAnimation(bool value) {
    setLaunchAnimationMode(
      value ? LaunchAnimationMode.full : LaunchAnimationMode.off,
    );
  }

  void setHapticsEnabled(bool value) {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    _writeBool('theme_prefs.haptics', value);
    notifyListeners();
  }

  void setAppFace(AppFace value) {
    if (_appFace == value) return;
    _appFace = value;
    _writeString('app_face_prefs.selected', value.name);
    notifyListeners();
  }

  void resetAppearance() {
    _themeMode = AppThemeMode.dark;
    _accentIndex = AppAccents.defaultIndex;
    _accentMode = AccentMode.preset;
    _customAccent = 0xFF9B6DFF;
    _gradientAccent = 0xFFFF5FA2;
    _surfaceStyle = SurfaceStyle.glass;
    _cardStyle = CardStyle.flat;
    _cornerStyle = AppCornerStyle.standard;
    _posterCorner = PosterCorner.standard;
    _textDensity = TextDensity.comfortable;
    _textScale = 1;
    _glassTint = 0xFF101013;
    _badgeAccent = true;
    _badgeAccentNotifier.value = true;
    _fontFamily = 'Inter';
    _reduceMotion = false;
    _profileDanceEnabled = true;
    _animationStyle = AppAnimationStyle.normal;
    _performanceMode = PerformanceMode.auto;
    _autoPerformanceActive = false;
    _autoJankWindows = 0;
    _autoCalmWindows = 0;
    _glassIntensity = 1;
    _rotatingBackground = true;
    _kenBurns = true;
    _launchMode = LaunchAnimationMode.full;
    _hapticsEnabled = true;
    _writeString('theme_prefs.mode', _themeMode.name);
    _writeBool('theme_prefs.amoled', false);
    _writeInt('theme_prefs.accent', _accentIndex);
    _writeString('theme_prefs.accentMode', _accentMode.name);
    _writeInt('theme_prefs.customAccent', _customAccent);
    _writeInt('theme_prefs.gradientAccent', _gradientAccent);
    _writeString('theme_prefs.surfaceStyle', _surfaceStyle.name);
    _writeString('theme_prefs.cardStyle', _cardStyle.name);
    _writeString('theme_prefs.corners', _cornerStyle.name);
    _writeString('poster_prefs.corner', _posterCorner.name);
    _writeString('theme_prefs.textDensity', _textDensity.name);
    _writeDouble('theme_prefs.textScale', _textScale);
    _writeInt('theme_prefs.glassTint', _glassTint);
    _writeBool('theme_prefs.badgeAccent', _badgeAccent);
    _writeString('theme_prefs.font', _fontFamily);
    _writeBool('theme_prefs.reduceMotion', _reduceMotion);
    _writeBool('appearance.profileDance', _profileDanceEnabled);
    _writeString('theme_prefs.animationStyle', _animationStyle.name);
    _writeString('theme_prefs.performanceMode', _performanceMode.name);
    _writeDouble('theme_prefs.glassIntensity', _glassIntensity);
    _writeBool('profile_prefs.rotatingBackground', true);
    _writeBool('profile_prefs.kenBurns', true);
    _writeString('startup_prefs.launchAnimationMode', _launchMode.name);
    _writeBool('startup_prefs.launchAnimation', true);
    _writeBool('theme_prefs.haptics', true);
    _prefs.remove('settings_prefs.app.dockCollapse');
    notifyListeners();
  }

  void resetAppFace() {
    setAppFace(AppFace.x);
    setLaunchAnimationMode(LaunchAnimationMode.full);
  }

  // ---------------------------------------------------------------------------
  // Local profile
  // ---------------------------------------------------------------------------
  bool get profileSelected => _profileSelected;

  void selectProfile() {
    if (_profileSelected) return;
    _profileSelected = true;
    _writeBool('profile_prefs.selected', true);
    notifyListeners();
  }

  void clearProfile() {
    if (!_profileSelected) return;
    _profileSelected = false;
    _writeBool('profile_prefs.selected', false);
    notifyListeners();
  }

  String get profileName => _profileName;
  String get profileBio => _profileBio;
  String? get profileAvatarPath => _profileAvatarPath;
  String? get profileCoverPath => _profileCoverPath;
  bool get profileKidsMode => _profileKidsMode;
  bool get profileAdultMode => _profileAdultMode;
  /// Id of the active row in [profiles].
  String get activeLocalProfileId => _activeProfileId;

  /// All saved local profiles, in creation order. Never empty.
  List<LocalProfile> get profiles => List<LocalProfile>.unmodifiable(_profiles);

  /// Adult-rated titles are visible only when Adult Mode is ON and Kids Mode
  /// is OFF. Both flags default to off, so adult content is hidden by default.
  bool get showsAdultContent => _profileAdultMode && !_profileKidsMode;

  /// Two-letter initials for the avatar fallback. “You” stays “Y”; a full
  /// name uses the first letter of its first two words.
  String get profileInitials => initialsFor(_profileName);

  static String initialsFor(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'Y';
    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }
    return (words[0].substring(0, 1) + words[1].substring(0, 1)).toUpperCase();
  }

  /// Restores the persisted profile list (or migrates the single legacy
  /// profile on first launch after the update) and mirrors the active profile
  /// into the legacy fields.
  void _readProfiles() {
    final List<LocalProfile> loaded = <LocalProfile>[];
    final String? raw = _prefs.getString('profile_prefs.profiles');
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          final Set<String> seen = <String>{};
          for (final Object? item in decoded) {
            final LocalProfile? profile = LocalProfile.fromJson(item);
            if (profile == null || !seen.add(profile.id)) continue;
            loaded.add(profile);
          }
        }
      } catch (_) {
        // Fall back to the legacy single-profile keys below.
      }
    }
    if (loaded.isEmpty) {
      final String name = _profileName.trim().isEmpty ||
              _profileName.trim().length > 24
          ? 'You'
          : _profileName.trim();
      loaded.add(
        LocalProfile(
          id: 'you',
          name: name,
          bio: _profileBio,
          avatarPath: _profileAvatarPath,
          coverPath: _profileCoverPath,
          kidsMode: _profileKidsMode,
          adultMode: _profileAdultMode,
        ),
      );
    }
    _profiles
      ..clear()
      ..addAll(loaded);
    final String? storedActive = _prefs.getString('profile_prefs.activeId');
    _activeProfileId = storedActive != null &&
            _profiles.any((LocalProfile p) => p.id == storedActive)
        ? storedActive
        : _profiles.first.id;
    _applyActiveProfileFields();
  }

  LocalProfile get _activeProfile {
    return _profiles.firstWhere(
      (LocalProfile profile) => profile.id == _activeProfileId,
      orElse: () => _profiles.first,
    );
  }

  void _applyActiveProfileFields() {
    final LocalProfile active = _activeProfile;
    _activeProfileId = active.id;
    _profileName = active.name;
    _profileBio = active.bio;
    _profileAvatarPath = active.avatarPath;
    _profileCoverPath = active.coverPath;
    _profileKidsMode = active.kidsMode;
    _profileAdultMode = active.adultMode;
  }

  void _storeActiveProfileFields() {
    final int index = _profiles.indexWhere(
      (LocalProfile profile) => profile.id == _activeProfileId,
    );
    if (index < 0) return;
    final LocalProfile previous = _profiles[index];
    _profiles[index] = LocalProfile(
      id: previous.id,
      name: _profileName,
      bio: _profileBio,
      avatarPath: _profileAvatarPath,
      coverPath: _profileCoverPath,
      kidsMode: _profileKidsMode,
      adultMode: _profileAdultMode,
    );
  }

  void _persistProfiles() {
    _writeString(
      'profile_prefs.profiles',
      jsonEncode(
        _profiles.map((LocalProfile profile) => profile.toJson()).toList(),
      ),
    );
    _writeString('profile_prefs.activeId', _activeProfileId);
  }

  void _syncLegacyProfileKeys() {
    _writeString('profile_prefs.name', _profileName);
    _writeString('profile_prefs.bio', _profileBio);
    if (_profileAvatarPath == null) {
      _prefs.remove('profile_prefs.avatarPath');
    } else {
      _writeString('profile_prefs.avatarPath', _profileAvatarPath!);
    }
    if (_profileCoverPath == null) {
      _prefs.remove('profile_prefs.coverPath');
    } else {
      _writeString('profile_prefs.coverPath', _profileCoverPath!);
    }
    _writeBool('profile_prefs.kidsMode', _profileKidsMode);
    _writeBool('profile_prefs.adultMode', _profileAdultMode);
  }

  /// Creates another local profile and makes it active. Returns null when the
  /// name is empty or longer than 24 characters.
  LocalProfile? addProfile({
    required String name,
    String bio = '',
    String? avatarPath,
    String? coverPath,
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 24) return null;
    final String trimmedBio =
        bio.trim().length > 160 ? bio.trim().substring(0, 160) : bio.trim();
    int suffix = _profiles.length + 1;
    String id = 'p$suffix';
    while (_profiles.any((LocalProfile profile) => profile.id == id)) {
      suffix += 1;
      id = 'p$suffix';
    }
    final LocalProfile created = LocalProfile(
      id: id,
      name: trimmedName,
      bio: trimmedBio,
      avatarPath: avatarPath,
      coverPath: coverPath,
      kidsMode: kidsMode,
      adultMode: adultMode,
    );
    _profiles.add(created);
    _activeProfileId = created.id;
    _applyActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return created;
  }

  /// Switches the active profile. The picker then enters the app as normal.
  bool selectProfileById(String id) {
    if (!_profiles.any((LocalProfile profile) => profile.id == id)) {
      return false;
    }
    if (_activeProfileId == id) return true;
    _activeProfileId = id;
    _applyActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileName(String value) {
    final String next = value.trim();
    if (next.isEmpty || next.length > 24 || next == _profileName) return false;
    _profileName = next;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileBio(String value) {
    final String next = value.trim();
    if (next.length > 160 || next == _profileBio) return false;
    _profileBio = next;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileAvatarPath(String? value) {
    if (value == _profileAvatarPath) return false;
    _profileAvatarPath = value;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileCoverPath(String? value) {
    if (value == _profileCoverPath) return false;
    _profileCoverPath = value;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileKidsMode(bool value) {
    if (value == _profileKidsMode) return false;
    _profileKidsMode = value;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  bool setProfileAdultMode(bool value) {
    if (value == _profileAdultMode) return false;
    _profileAdultMode = value;
    _storeActiveProfileFields();
    _syncLegacyProfileKeys();
    _persistProfiles();
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Onboarding
  // ---------------------------------------------------------------------------
  bool get onboardingComplete => _onboardingComplete;

  void completeOnboarding() {
    if (_onboardingComplete) return;
    _onboardingComplete = true;
    _writeBool('onboarding_prefs.complete', true);
    notifyListeners();
  }

  void resetOnboarding() {
    if (!_onboardingComplete) return;
    _onboardingComplete = false;
    _writeBool('onboarding_prefs.complete', false);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Content type
  // ---------------------------------------------------------------------------
  ContentType get contentType => _contentType;

  void setContentType(ContentType value) {
    if (_contentType == value) return;
    _contentType = value;
    _writeString('content_prefs.type', value.name);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Content language (CR-30)
  // ---------------------------------------------------------------------------
  String get contentLanguage => _contentLanguage;

  bool get contentLanguageChosen => _contentLanguageChosen;

  /// True until the current first-open language step has been answered. The
  /// old `languageChosen` flag alone would hide the new picker on every
  /// install that had already skipped it once.
  bool get contentLanguagePromptPending =>
      !_contentLanguageChosen ||
      _contentOnboardingVersion < contentOnboardingVersionCurrent;

  /// Marks the first-launch sheet as answered without changing the default.
  void skipContentLanguage() {
    final bool changed = contentLanguagePromptPending;
    _contentLanguageChosen = true;
    _contentOnboardingVersion = contentOnboardingVersionCurrent;
    _writeBool('content_prefs.languageChosen', true);
    _writeInt(
      'content_prefs.onboardingVersion',
      contentOnboardingVersionCurrent,
    );
    if (changed) notifyListeners();
  }

  void setContentLanguage(String language) {
    final String trimmed = language.trim();
    if (trimmed.isEmpty) return;
    final bool changed =
        _contentLanguage != trimmed || contentLanguagePromptPending;
    _contentLanguage = trimmed;
    _contentLanguageChosen = true;
    _contentOnboardingVersion = contentOnboardingVersionCurrent;
    _writeString('content_prefs.language', trimmed);
    _writeBool('content_prefs.languageChosen', true);
    _writeInt(
      'content_prefs.onboardingVersion',
      contentOnboardingVersionCurrent,
    );
    if (changed) notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Local search history
  // ---------------------------------------------------------------------------
  List<String> get recentSearches => List<String>.unmodifiable(_recentSearches);

  void addRecentSearch(String query) {
    final String value = query.trim();
    if (value.isEmpty) return;
    _recentSearches.removeWhere(
      (String existing) => existing.toLowerCase() == value.toLowerCase(),
    );
    _recentSearches.insert(0, value);
    if (_recentSearches.length > 8) {
      _recentSearches.removeRange(8, _recentSearches.length);
    }
    _writeStringList('search_prefs.recent', _recentSearches);
    notifyListeners();
  }

  void clearRecentSearches() {
    if (_recentSearches.isEmpty) return;
    _recentSearches.clear();
    _writeStringList('search_prefs.recent', const <String>[]);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Local library
  // ---------------------------------------------------------------------------
  bool get librarySeeded => _librarySeeded;

  bool get legacyDemoCleanupDone =>
      _prefs.getBool('library_prefs.demoCleanupV1') ?? false;

  void markLegacyDemoCleanupDone() {
    _writeBool('library_prefs.demoCleanupV1', true);
  }

  /// Remembers a provider/source-backed title so saved rows can resolve after
  /// a restart without falling back to seeded demo fixtures.
  void rememberTitle(
    String titleId,
    ContentType contentType,
    Map<String, Object?> title,
  ) {
    final TitleSnapshot snapshot = TitleSnapshot(
      id: titleId,
      contentType: contentType,
      title: title,
    );
    final TitleSnapshot? existing = _titleSnapshots[titleId];
    if (existing != null &&
        jsonEncode(existing.toJson()) == jsonEncode(snapshot.toJson())) {
      return;
    }
    _titleSnapshots[titleId] = snapshot;
    _writeTitleSnapshots();
  }

  TitleSnapshot? titleSnapshot(String titleId) => _titleSnapshots[titleId];

  /// Removes legacy demo-seeded rows from My List, History and the Recycle Bin.
  /// Used once on upgrade; explicit test fixtures seed after load and are kept.
  bool purgeLibraryEntries(Iterable<String> titleIds) {
    final Set<String> ids = titleIds.toSet();
    if (ids.isEmpty) return false;
    bool changed = false;
    for (final String id in ids) {
      if (_library.remove(id) != null) changed = true;
    }
    final int historyBefore = _history.length;
    _history.removeWhere((HistoryEntry entry) => ids.contains(entry.titleId));
    if (_history.length != historyBefore) changed = true;
    final int deletedBefore = _deleted.length;
    _deleted.removeWhere(
      (DeletedLibraryEntry entry) => ids.contains(entry.entry.titleId),
    );
    if (_deleted.length != deletedBefore) changed = true;
    if (!changed) return false;
    _writeLibrary();
    _writeHistory();
    notifyListeners();
    return true;
  }

  List<LibraryEntry> get libraryEntries {
    final List<LibraryEntry> entries = _library.values.toList()
      ..sort(
          (LibraryEntry a, LibraryEntry b) => b.addedAt.compareTo(a.addedAt));
    return List<LibraryEntry>.unmodifiable(entries);
  }

  LibraryEntry? libraryEntry(String titleId) => _library[titleId];

  bool isSaved(String titleId) => _library.containsKey(titleId);

  LibraryStatus? statusFor(String titleId) => _library[titleId]?.status;

  List<LibraryStatus> statusesFor(String titleId) =>
      _library[titleId]?.statuses ?? const <LibraryStatus>[];

  Set<String> customListIdsFor(String titleId) => Set<String>.unmodifiable(
      _library[titleId]?.customListIds ?? const <String>{});

  /// Latest reading/watching progress for the Progress sort. Zero when the
  /// title has never been opened.
  double progressFor(String titleId) {
    double progress = 0;
    DateTime? latest;
    for (final HistoryEntry entry in _history) {
      if (entry.titleId != titleId) continue;
      if (latest == null || entry.viewedAt.isAfter(latest)) {
        latest = entry.viewedAt;
        progress = entry.progress;
      }
    }
    return progress;
  }

  // ---------------------------------------------------------------------------
  // Custom lists (CR-09)
  // ---------------------------------------------------------------------------
  List<CustomList> get customLists {
    final List<CustomList> lists = _customLists.toList()
      ..sort(
          (CustomList a, CustomList b) => a.createdAt.compareTo(b.createdAt));
    return List<CustomList>.unmodifiable(lists);
  }

  List<CustomList> customListsFor(ContentType type) {
    return List<CustomList>.unmodifiable(
      customLists.where((CustomList list) => list.contentType == type),
    );
  }

  CustomList? customList(String id) {
    for (final CustomList list in _customLists) {
      if (list.id == id) return list;
    }
    return null;
  }

  bool hasCustomListName(
    String name,
    ContentType type, {
    String? exceptId,
  }) {
    final String needle = name.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return _customLists.any(
      (CustomList list) =>
          list.id != exceptId &&
          list.contentType == type &&
          list.name.toLowerCase() == needle,
    );
  }

  /// Creates a list for [type]. Returns null for an empty or duplicate name.
  CustomList? createCustomList(String name, ContentType type) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty || hasCustomListName(trimmed, type)) return null;
    final DateTime now = DateTime.now();
    String id = 'cl_${now.microsecondsSinceEpoch}';
    int suffix = 0;
    while (_customLists.any((CustomList list) => list.id == id)) {
      suffix++;
      id = 'cl_${now.microsecondsSinceEpoch}_$suffix';
    }
    final CustomList list = CustomList(
      id: id,
      name: trimmed,
      contentType: type,
      createdAt: now,
    );
    _customLists.add(list);
    _writeLibrary();
    notifyListeners();
    return list;
  }

  bool renameCustomList(String id, String name) {
    final int index = _customLists.indexWhere(
      (CustomList list) => list.id == id,
    );
    if (index < 0) return false;
    final CustomList current = _customLists[index];
    final String trimmed = name.trim();
    if (trimmed.isEmpty ||
        hasCustomListName(trimmed, current.contentType, exceptId: id)) {
      return false;
    }
    _customLists[index] = CustomList(
      id: current.id,
      name: trimmed,
      contentType: current.contentType,
      createdAt: current.createdAt,
    );
    _writeLibrary();
    notifyListeners();
    return true;
  }

  /// Deletes a list and every membership that points at it. Titles that were
  /// only in this list leave My List; they are not put in the Recycle Bin
  /// because the title itself was not deleted.
  void deleteCustomList(String id) {
    final int index = _customLists.indexWhere(
      (CustomList list) => list.id == id,
    );
    if (index < 0) return;
    _customLists.removeAt(index);
    for (final String titleId in _library.keys.toList()) {
      final LibraryEntry entry = _library[titleId]!;
      if (!entry.customListIds.contains(id)) continue;
      final Set<String> remaining = entry.customListIds.toSet()..remove(id);
      final LibraryEntry updated = entry.copyWith(
        customListIds: remaining,
        updatedAt: DateTime.now(),
      );
      if (!updated.hasAnyMembership) {
        _library.remove(titleId);
      } else {
        _library[titleId] = updated;
      }
    }
    _writeLibrary();
    notifyListeners();
  }

  /// Replaces every membership for a title. Empty sets remove the title from
  /// My List (and move it to the Recycle Bin).
  void setMemberships(
    String titleId,
    ContentType type,
    Set<LibraryStatus> statuses,
    Set<String> customListIds,
  ) {
    final List<LibraryStatus> sorted = statuses.toList()
      ..sort((LibraryStatus a, LibraryStatus b) => a.index - b.index);
    final Set<String> validCustom = customListIds.where((String id) {
      final CustomList? list = customList(id);
      return list != null && list.contentType == type;
    }).toSet();
    if (sorted.isEmpty && validCustom.isEmpty) {
      removeFromLibrary(titleId);
      return;
    }
    final LibraryEntry? existing = _library[titleId];
    _library[titleId] = LibraryEntry(
      titleId: titleId,
      contentType: existing?.contentType ?? type,
      status: sorted.isEmpty ? null : sorted.first,
      addedAt: existing?.addedAt ?? DateTime.now(),
      extraStatuses:
          sorted.length <= 1 ? const <LibraryStatus>[] : sorted.sublist(1),
      customListIds: validCustom,
      updatedAt: DateTime.now(),
    );
    _writeLibrary();
    notifyListeners();
  }

  void setLibraryStatus(
    String titleId,
    ContentType type,
    LibraryStatus status,
  ) {
    final LibraryEntry? existing = _library[titleId];
    _library[titleId] = LibraryEntry(
      titleId: titleId,
      contentType: existing?.contentType ?? type,
      status: status,
      addedAt: existing?.addedAt ?? DateTime.now(),
      customListIds: existing?.customListIds ?? const <String>{},
      updatedAt: DateTime.now(),
    );
    _writeLibrary();
    notifyListeners();
  }

  void removeFromLibrary(String titleId) {
    final LibraryEntry? entry = _library.remove(titleId);
    if (entry == null) return;
    _deleted.insert(
      0,
      DeletedLibraryEntry(entry: entry, deletedAt: DateTime.now()),
    );
    _writeLibrary();
    notifyListeners();
  }

  List<DeletedLibraryEntry> get recycleBin =>
      List<DeletedLibraryEntry>.unmodifiable(_deleted);

  void restoreFromRecycleBin(String titleId) {
    final int index = _deleted.indexWhere(
      (DeletedLibraryEntry item) => item.entry.titleId == titleId,
    );
    if (index < 0) return;
    final DeletedLibraryEntry deleted = _deleted.removeAt(index);
    _library[deleted.entry.titleId] = deleted.entry;
    _writeLibrary();
    notifyListeners();
  }

  void permanentlyDelete(String titleId) {
    final int before = _deleted.length;
    _deleted.removeWhere(
      (DeletedLibraryEntry item) => item.entry.titleId == titleId,
    );
    if (_deleted.length == before) return;
    _writeLibrary();
    notifyListeners();
  }

  void emptyRecycleBin() {
    if (_deleted.isEmpty) return;
    _deleted.clear();
    _writeLibrary();
    notifyListeners();
  }

  /// Seeds the fictional demo library once. A user-cleared library stays
  /// cleared because the seeded flag is persisted.
  void seedLibraryIfNeeded({
    required List<LibraryEntry> entries,
    required List<HistoryEntry> history,
  }) {
    if (_librarySeeded) return;
    for (final LibraryEntry entry in entries) {
      _library.putIfAbsent(entry.titleId, () => entry);
    }
    for (final HistoryEntry entry in history) {
      if (!_history.any((HistoryEntry item) => item.titleId == entry.titleId)) {
        _history.add(entry);
      }
    }
    _history.sort(
      (HistoryEntry a, HistoryEntry b) => b.viewedAt.compareTo(a.viewedAt),
    );
    _librarySeeded = true;
    _writeBool('library_prefs.seeded', true);
    _writeLibrary();
    // Seeding happens from didChangeDependencies on first open; notifying
    // synchronously would rebuild listeners during the build phase.
    WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }

  void _writeLibrary() {
    _writeStringList(
      'library_prefs.custom_lists',
      <String>[
        for (final CustomList list in _customLists) jsonEncode(list.toJson()),
      ],
    );
    _writeStringList(
      'library_prefs.entries',
      <String>[
        for (final LibraryEntry entry in _library.values)
          jsonEncode(entry.toJson()),
      ],
    );
    _writeStringList(
      'library_prefs.history',
      <String>[
        for (final HistoryEntry entry in _history) jsonEncode(entry.toJson()),
      ],
    );
    _writeStringList(
      'library_prefs.deleted',
      <String>[
        for (final DeletedLibraryEntry entry in _deleted)
          jsonEncode(entry.toJson()),
      ],
    );
    _writeTitleSnapshots();
  }

  void _writeTitleSnapshots() {
    _writeStringList(
      'library_prefs.titles',
      <String>[
        for (final TitleSnapshot snapshot in _titleSnapshots.values)
          jsonEncode(snapshot.toJson()),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // History and local progress (CR-28)
  // ---------------------------------------------------------------------------
  static const String localProfileId = 'local';

  /// One local profile exists in v1. Progress rows are already namespaced by
  /// profile id so a later profile picker can keep separate rows.
  String get activeProfileId => localProfileId;

  List<HistoryEntry> get history => List<HistoryEntry>.unmodifiable(_history);

  List<ProgressEntry> get progressEntries {
    final List<ProgressEntry> rows = _progress
        .where((ProgressEntry entry) => entry.profileId == activeProfileId)
        .toList()
      ..sort(
        (ProgressEntry a, ProgressEntry b) =>
            b.updatedAt.compareTo(a.updatedAt),
      );
    return List<ProgressEntry>.unmodifiable(rows);
  }

  ProgressEntry? progressForTitle(String titleId) {
    for (final ProgressEntry entry in progressEntries) {
      if (entry.titleId == titleId) return entry;
    }
    return null;
  }

  /// Only 5-95 % entries for [type] belong in Continue Watching/Reading.
  List<ProgressEntry> continueProgressFor(ContentType type) {
    return progressEntries
        .where(
          (ProgressEntry entry) =>
              entry.contentType == type && entry.inContinueRange,
        )
        .toList(growable: false);
  }

  bool get incognito => _incognito;

  void setIncognito(bool value) {
    if (_incognito == value) return;
    _incognito = value;
    _writeBool('history_prefs.incognito', value);
    notifyListeners();
  }

  void recordHistory({
    required String titleId,
    required ContentType contentType,
    required String unit,
    required double progress,
  }) {
    if (_incognito) return;
    _upsertHistory(
      titleId: titleId,
      contentType: contentType,
      unit: unit,
      progress: progress,
      viewedAt: DateTime.now(),
    );
    _writeHistory();
    notifyListeners();
  }

  /// Writes the local position and mirrors it into History in one notify.
  void recordProgress({
    required String titleId,
    required ContentType contentType,
    required String unit,
    required double percent,
    int positionSeconds = 0,
    int? chapter,
    int? page,
  }) {
    if (_incognito) return;
    final DateTime now = DateTime.now();
    final double clamped = percent.clamp(0, 1).toDouble();
    _progress.removeWhere(
      (ProgressEntry entry) =>
          entry.profileId == activeProfileId && entry.titleId == titleId,
    );
    _progress.insert(
      0,
      ProgressEntry(
        profileId: activeProfileId,
        titleId: titleId,
        contentType: contentType,
        unit: unit,
        percent: clamped,
        updatedAt: now,
        positionSeconds: positionSeconds,
        chapter: chapter,
        page: page,
      ),
    );
    if (_progress.length > 100) {
      _progress.removeRange(100, _progress.length);
    }
    _upsertHistory(
      titleId: titleId,
      contentType: contentType,
      unit: unit,
      progress: clamped,
      viewedAt: now,
    );
    _writeProgress();
    _writeHistory();
    notifyListeners();
  }

  void removeProgress(String titleId) {
    final int before = _progress.length;
    _progress.removeWhere(
      (ProgressEntry entry) =>
          entry.profileId == activeProfileId && entry.titleId == titleId,
    );
    if (_progress.length == before) return;
    _writeProgress();
    notifyListeners();
  }

  void clearProgress() {
    if (_progress.isEmpty) return;
    _progress.clear();
    _writeProgress();
    notifyListeners();
  }

  /// Debug-build helper used by Settings > Developer tools. Release builds
  /// ignore it, so the row can never seed fake progress for a user.
  bool debugSeedProgress(List<ProgressEntry> seeds) {
    if (!kDebugMode) return false;
    _progress.removeWhere(
      (ProgressEntry entry) => entry.profileId == activeProfileId,
    );
    _progress.addAll(
      seeds.where((ProgressEntry entry) => entry.profileId == activeProfileId),
    );
    _progress.sort(
      (ProgressEntry a, ProgressEntry b) => b.updatedAt.compareTo(a.updatedAt),
    );
    _writeProgress();
    notifyListeners();
    return true;
  }

  void _upsertHistory({
    required String titleId,
    required ContentType contentType,
    required String unit,
    required double progress,
    required DateTime viewedAt,
  }) {
    _history.removeWhere((HistoryEntry entry) => entry.titleId == titleId);
    _history.insert(
      0,
      HistoryEntry(
        titleId: titleId,
        contentType: contentType,
        unit: unit,
        progress: progress.clamp(0, 1).toDouble(),
        viewedAt: viewedAt,
      ),
    );
    if (_history.length > 50) {
      _history.removeRange(50, _history.length);
    }
  }

  void removeHistory(String titleId) {
    final int before = _history.length;
    _history.removeWhere((HistoryEntry entry) => entry.titleId == titleId);
    if (_history.length == before) return;
    _writeHistory();
    notifyListeners();
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    _writeHistory();
    notifyListeners();
  }

  void _writeHistory() {
    _writeStringList(
      'library_prefs.history',
      <String>[
        for (final HistoryEntry entry in _history) jsonEncode(entry.toJson()),
      ],
    );
  }

  void _writeProgress() {
    _writeStringList(
      'progress_prefs.entries',
      <String>[
        for (final ProgressEntry entry in _progress) jsonEncode(entry.toJson()),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Local backup and export
  // ---------------------------------------------------------------------------
  static const int backupSchema = kLocalTransferSchema;

  String? get lastBackupEnvelope => _prefs.getString('backup_prefs.envelope');

  DateTime? get lastBackupAt =>
      DateTime.tryParse(_prefs.getString('backup_prefs.at') ?? '');

  bool get hasLocalBackup => lastBackupEnvelope != null;

  /// Serializes local lists, history and safe settings. Credentials and
  /// retired purchase state do not exist in this build and are never included.
  String createLocalBackup() {
    final DateTime now = DateTime.now();
    final String envelope = jsonEncode(<String, Object?>{
      'app': 'MOVEXA',
      'schema': backupSchema,
      'createdAt': now.toIso8601String(),
      'contentType': _contentType.name,
      'theme': <String, Object?>{
        'mode': _themeMode.name,
        'accent': _accentIndex,
        'font': _fontFamily,
        'reduceMotion': _reduceMotion,
        'animationStyle': _animationStyle.name,
        'performanceMode': _performanceMode.name,
        'glassIntensity': _glassIntensity,
        'rotatingBackground': _rotatingBackground,
        'kenBurns': _kenBurns,
        'launchAnimationMode': _launchMode.name,
        'launchAnimation': launchAnimation,
        'haptics': _hapticsEnabled,
      },
      'library': <Map<String, Object?>>[
        for (final LibraryEntry entry in _library.values) entry.toJson(),
      ],
      'customLists': <Map<String, Object?>>[
        for (final CustomList list in _customLists) list.toJson(),
      ],
      'history': <Map<String, Object?>>[
        for (final HistoryEntry entry in _history) entry.toJson(),
      ],
      'recentSearches': _recentSearches,
    });
    _writeString('backup_prefs.envelope', envelope);
    _writeString('backup_prefs.at', now.toIso8601String());
    notifyListeners();
    return envelope;
  }

  /// Restores a validated local envelope. Returns false when the schema is
  /// missing, newer than this build or malformed.
  bool restoreLocalBackup([String? raw]) {
    final String? source = raw ?? lastBackupEnvelope;
    if (source == null) return false;
    try {
      final Object? decoded = jsonDecode(source);
      if (decoded is! Map) return false;
      final Map<String, Object?> json = decoded.map<String, Object?>(
        (Object? key, Object? value) =>
            MapEntry<String, Object?>('$key', value),
      );
      final Object? rawSchema = json['schema'];
      if (rawSchema is! num ||
          rawSchema.toInt() < 1 ||
          rawSchema.toInt() > backupSchema) {
        return false;
      }
      final List<CustomList> customLists = <CustomList>[];
      final Object? rawCustomLists = json['customLists'];
      if (rawCustomLists is List) {
        for (final Object? value in rawCustomLists) {
          if (value is! Map) continue;
          final CustomList? list = CustomList.fromJson(
            value.map<String, Object?>(
              (Object? key, Object? item) =>
                  MapEntry<String, Object?>('$key', item),
            ),
          );
          if (list != null) customLists.add(list);
        }
      }
      final Map<String, ContentType> listTypes = <String, ContentType>{
        for (final CustomList list in customLists) list.id: list.contentType,
      };
      final Map<String, LibraryEntry> library = <String, LibraryEntry>{};
      final List<HistoryEntry> history = <HistoryEntry>[];
      final Object? rawLibrary = json['library'];
      if (rawLibrary is List) {
        for (final Object? value in rawLibrary) {
          if (value is! Map) continue;
          final LibraryEntry? parsed = LibraryEntry.fromJson(
            value.map<String, Object?>(
              (Object? key, Object? item) =>
                  MapEntry<String, Object?>('$key', item),
            ),
          );
          if (parsed == null) continue;
          final Set<String> valid = parsed.customListIds
              .where((String id) => listTypes[id] == parsed.contentType)
              .toSet();
          final LibraryEntry entry = valid.length == parsed.customListIds.length
              ? parsed
              : parsed.copyWith(customListIds: valid);
          if (!entry.hasAnyMembership) continue;
          library[entry.titleId] = entry;
        }
      }
      final Object? rawHistory = json['history'];
      if (rawHistory is List) {
        for (final Object? value in rawHistory) {
          if (value is! Map) continue;
          final HistoryEntry? entry = HistoryEntry.fromJson(
            value.map<String, Object?>(
              (Object? key, Object? item) =>
                  MapEntry<String, Object?>('$key', item),
            ),
          );
          if (entry != null) history.add(entry);
        }
      }
      _customLists
        ..clear()
        ..addAll(customLists);
      _library
        ..clear()
        ..addAll(library);
      _history
        ..clear()
        ..addAll(history);
      _librarySeeded = true;
      _writeBool('library_prefs.seeded', true);
      _writeLibrary();

      final String? type = json['contentType'] as String?;
      if (type != null) {
        _contentType = ContentTypeInfo.fromStorage(type);
        _writeString('content_prefs.type', _contentType.name);
      }
      final Object? rawTheme = json['theme'];
      if (rawTheme is Map) {
        final Object? mode = rawTheme['mode'];
        if (mode is String) {
          _themeMode = AppThemeMode.values.firstWhere(
            (AppThemeMode value) => value.name == mode,
            orElse: () => _themeMode,
          );
          _writeString('theme_prefs.mode', _themeMode.name);
        }
        final Object? accent = rawTheme['accent'];
        if (accent is num) {
          _accentIndex = accent.toInt().clamp(0, AppAccents.options.length - 1);
          _writeInt('theme_prefs.accent', _accentIndex);
        }
        final Object? font = rawTheme['font'];
        if (font is String && font.isNotEmpty) {
          _fontFamily = font;
          _writeString('theme_prefs.font', _fontFamily);
        }
        final Object? reduce = rawTheme['reduceMotion'];
        if (reduce is bool) {
          _reduceMotion = reduce;
          _writeBool('theme_prefs.reduceMotion', _reduceMotion);
        }
        final Object? style = rawTheme['animationStyle'];
        if (style is String) {
          _animationStyle = AppAnimationStyle.fromStored(style);
          _writeString('theme_prefs.animationStyle', _animationStyle.name);
        }
        final Object? performance = rawTheme['performanceMode'];
        if (performance is String) {
          _performanceMode = _enumByName(
            PerformanceMode.values,
            performance,
            _performanceMode,
          );
          _writeString('theme_prefs.performanceMode', _performanceMode.name);
        }
        final Object? glass = rawTheme['glassIntensity'];
        if (glass is num) {
          _glassIntensity = glass.toDouble().clamp(0.0, 1.4);
          _writeDouble('theme_prefs.glassIntensity', _glassIntensity);
        }
        final Object? rotating = rawTheme['rotatingBackground'];
        if (rotating is bool) {
          _rotatingBackground = rotating;
          _writeBool('profile_prefs.rotatingBackground', rotating);
        }
        final Object? kenBurns = rawTheme['kenBurns'];
        if (kenBurns is bool) {
          _kenBurns = kenBurns;
          _writeBool('profile_prefs.kenBurns', kenBurns);
        }
        final Object? launchMode = rawTheme['launchAnimationMode'];
        if (launchMode is String) {
          _launchMode = LaunchAnimationMode.fromStorage(launchMode);
          _writeString('startup_prefs.launchAnimationMode', _launchMode.name);
          _writeBool(
            'startup_prefs.launchAnimation',
            _launchMode != LaunchAnimationMode.off,
          );
        } else {
          final Object? launch = rawTheme['launchAnimation'];
          if (launch is bool) {
            _launchMode =
                launch ? LaunchAnimationMode.full : LaunchAnimationMode.off;
            _writeString(
              'startup_prefs.launchAnimationMode',
              _launchMode.name,
            );
            _writeBool('startup_prefs.launchAnimation', launch);
          }
        }
        final Object? haptics = rawTheme['haptics'];
        if (haptics is bool) {
          _hapticsEnabled = haptics;
          _writeBool('theme_prefs.haptics', haptics);
        }
      }
      final Object? recents = json['recentSearches'];
      if (recents is List) {
        _recentSearches
          ..clear()
          ..addAll(recents.whereType<String>());
        _writeStringList('search_prefs.recent', _recentSearches);
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// S84: validates a pasted envelope and compares it with the current local
  /// library without applying anything.
  LocalTransferPreview previewLocalImport(String raw) {
    final LocalEnvelopeResult parsed = parseLocalEnvelope(raw);
    final LocalEnvelope? envelope = parsed.envelope;
    if (envelope == null) {
      return LocalTransferPreview.invalid(
        parsed.error ?? 'This export could not be read.',
      );
    }

    int newTitles = 0;
    int existingTitles = 0;
    int conflictingTitles = 0;
    final Set<String> importedIds = <String>{};
    for (final LibraryEntry entry in envelope.library) {
      importedIds.add(entry.titleId);
      final LibraryEntry? local = _library[entry.titleId];
      if (local == null) {
        newTitles++;
        continue;
      }
      existingTitles++;
      if (!_sameMembership(local, entry)) conflictingTitles++;
    }
    final int localOnlyTitles =
        _library.keys.where((String id) => !importedIds.contains(id)).length;
    final int newLists = envelope.customLists
        .where(
          (CustomList list) =>
              !_customLists.any((CustomList local) => local.id == list.id),
        )
        .length;
    final int newHistory = envelope.history.where((HistoryEntry entry) {
      final int index = _history.indexWhere(
        (HistoryEntry local) => local.titleId == entry.titleId,
      );
      return index < 0 || entry.viewedAt.isAfter(_history[index].viewedAt);
    }).length;

    return LocalTransferPreview(
      valid: true,
      schema: envelope.schema,
      createdAt: envelope.createdAt,
      libraryCount: envelope.library.length,
      listCount: envelope.customLists.length,
      historyCount: envelope.history.length,
      newTitles: newTitles,
      existingTitles: existingTitles,
      conflictingTitles: conflictingTitles,
      localOnlyTitles: localOnlyTitles,
      newLists: newLists,
      newHistory: newHistory,
    );
  }

  /// S84: merges a validated envelope into the local library.
  ///
  /// Existing titles are kept unless [replaceConflicts] is true, so a pasted
  /// export can never silently overwrite a newer local row. History keeps the
  /// newest row per title. Theme and preference blocks in the envelope are
  /// ignored by design.
  bool importLocalEnvelope(
    String raw, {
    bool replaceConflicts = false,
  }) {
    final LocalEnvelope? envelope = parseLocalEnvelope(raw).envelope;
    if (envelope == null || envelope.isEmpty) return false;

    for (final CustomList list in envelope.customLists) {
      if (_customLists.any((CustomList local) => local.id == list.id)) {
        if (!replaceConflicts) continue;
        _customLists.removeWhere((CustomList local) => local.id == list.id);
      }
      _customLists.add(list);
    }

    for (final LibraryEntry entry in envelope.library) {
      if (_library.containsKey(entry.titleId) && !replaceConflicts) continue;
      _library[entry.titleId] = entry;
    }

    for (final HistoryEntry entry in envelope.history) {
      final int index = _history.indexWhere(
        (HistoryEntry local) => local.titleId == entry.titleId,
      );
      if (index < 0) {
        _history.add(entry);
      } else if (entry.viewedAt.isAfter(_history[index].viewedAt)) {
        _history[index] = entry;
      }
    }
    _history.sort(
      (HistoryEntry a, HistoryEntry b) => b.viewedAt.compareTo(a.viewedAt),
    );
    if (_history.length > 50) {
      _history.removeRange(50, _history.length);
    }

    _librarySeeded = true;
    _writeBool('library_prefs.seeded', true);
    _writeLibrary();
    _writeHistory();
    notifyListeners();
    return true;
  }

  bool _sameMembership(LibraryEntry a, LibraryEntry b) {
    final List<LibraryStatus> aStatuses = a.statuses;
    final List<LibraryStatus> bStatuses = b.statuses;
    if (aStatuses.length != bStatuses.length) return false;
    for (int index = 0; index < aStatuses.length; index++) {
      if (aStatuses[index] != bStatuses[index]) return false;
    }
    if (a.customListIds.length != b.customListIds.length) return false;
    for (final String id in a.customListIds) {
      if (!b.customListIds.contains(id)) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Home rows
  // ---------------------------------------------------------------------------
  List<String> homeRowsOrderFor(ContentType type) => List<String>.unmodifiable(
        _homeRowsOrderByType[type] ?? defaultRailIdsFor(type),
      );

  Set<String> homeRowsHiddenFor(ContentType type) =>
      Set<String>.unmodifiable(_homeRowsHiddenByType[type] ?? <String>{});

  List<String> get homeRowsOrder => homeRowsOrderFor(contentType);
  Set<String> get homeRowsHidden => homeRowsHiddenFor(contentType);

  bool toggleHomeRowHiddenFor(ContentType type, String id) {
    final Set<String> hidden = _homeRowsHiddenByType[type]!;
    if (hidden.contains(id)) {
      hidden.remove(id);
    } else {
      final int visible = homeRowsOrderFor(type)
          .where((String row) => !hidden.contains(row))
          .length;
      if (visible <= 1) return false;
      hidden.add(id);
    }
    _writeStringList(
      'home_rows_prefs.${type.name}.hidden',
      hidden.toList(),
    );
    notifyListeners();
    return true;
  }

  bool toggleHomeRowHidden(String id) =>
      toggleHomeRowHiddenFor(contentType, id);

  void moveHomeRowFor(ContentType type, int index, int delta) {
    final List<String> order = _homeRowsOrderByType[type]!;
    final int target = index + delta;
    if (target < 0 || target >= order.length) return;
    final String item = order.removeAt(index);
    order.insert(target, item);
    _writeStringList('home_rows_prefs.${type.name}.order', order);
    notifyListeners();
  }

  void moveHomeRow(int index, int delta) =>
      moveHomeRowFor(contentType, index, delta);

  void resetHomeRowsFor(ContentType type) {
    _homeRowsOrderByType[type] = List<String>.of(defaultRailIdsFor(type));
    _homeRowsHiddenByType[type]!.clear();
    _writeStringList(
      'home_rows_prefs.${type.name}.order',
      _homeRowsOrderByType[type]!,
    );
    _writeStringList('home_rows_prefs.${type.name}.hidden', const <String>[]);
    notifyListeners();
  }

  void resetHomeRows() => resetHomeRowsFor(contentType);

  void _normalizeAllHomeRows() {
    for (final ContentType type in ContentType.values) {
      _normalizeHomeRowsFor(type);
    }
  }

  /// A4 CR-57 renamed the Home rails. Keep the order and hidden choices a user
  /// made under the A3 names instead of silently resetting them, and drop the
  /// old rows that no longer exist (for example the old "Action" rail).
  static const Map<ContentType, Map<String, String>> _legacyRailIds =
      <ContentType, Map<String, String>>{
    ContentType.movieTv: <String, String>{
      'trending': 'trendingNow',
      'newReleases': 'recentlyReleased',
      'popular': 'nowPlaying',
      'coming': 'upcoming',
      'topMovies': 'trendingMovies',
      'topSeries': 'trendingSeries',
      'action': 'airingNow',
    },
    ContentType.anime: <String, String>{
      'airing': 'airingNow',
      'newEpisodes': 'freshReleases',
      'trending': 'trendingNow',
      'seasonal': 'inProgress',
      'nextSeason': 'comingSoon',
      'allTime': 'classicAnime',
    },
    ContentType.manga: <String, String>{
      'trending': 'trendingNow',
      'popular': 'popularThisWeek',
      'coming': 'comingSoon',
      'action': 'fullColour',
    },
    ContentType.novel: <String, String>{
      'trending': 'trendingNow',
      'popular': 'popularThisWeek',
      'coming': 'comingSoon',
      'fantasy': 'reincarnation',
    },
  };

  void _normalizeHomeRowsFor(ContentType type) {
    final List<String> defaults = defaultRailIdsFor(type);
    final List<String> stored = List<String>.of(
      _homeRowsOrderByType[type] ?? const <String>[],
    );
    final Set<String> seen = <String>{};
    final List<String> normalized = <String>[];
    final Map<String, String> legacy =
        _legacyRailIds[type] ?? <String, String>{};
    for (final String id in <String>[
      ...stored,
      ...defaults,
    ]) {
      final String mapped = legacy[id] ?? id;
      if (defaults.contains(mapped) && seen.add(mapped)) {
        normalized.add(mapped);
      }
    }
    // A saved order from before the Original rows existed would otherwise push
    // them to the very bottom. Put the missing rails back in their intended
    // slot directly after Trending TV Series; an order that already contains
    // them is left exactly as the viewer arranged it.
    if (type == ContentType.movieTv) {
      const List<String> originals = <String>[
        'originalKdrama',
        'originalCdrama',
      ];
      final bool missing = originals.any((String id) => !stored.contains(id));
      if (missing) {
        final List<String> present = <String>[
          for (final String id in originals)
            if (normalized.contains(id)) id,
        ];
        final int anchor = normalized.indexOf('trendingSeries');
        normalized.removeWhere(originals.contains);
        if (anchor >= 0) {
          normalized.insertAll(anchor + 1, present);
        } else {
          normalized.addAll(present);
        }
      }
    }
    _homeRowsOrderByType[type] = normalized;
    final Set<String> hidden = _homeRowsHiddenByType[type]!;
    final Set<String> mappedHidden = <String>{
      for (final String id in hidden) legacy[id] ?? id,
    };
    hidden
      ..clear()
      ..addAll(mappedHidden);
    hidden.removeWhere((String id) => !defaults.contains(id));
    final int visible =
        normalized.where((String id) => !hidden.contains(id)).length;
    if (visible == 0) {
      hidden.clear();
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
  bool get showSubtitlesControl => _showSubtitlesControl;

  void setShowSubtitlesControl(bool value) {
    if (_showSubtitlesControl == value) return;
    _showSubtitlesControl = value;
    _writeBool('playback_prefs.subtitles', value);
    notifyListeners();
  }

  void resetPlayerControls() {
    _showSubtitlesControl = true;
    _writeBool('playback_prefs.subtitles', true);
    notifyListeners();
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

  void resetPosterCards() {
    _posterStyle = PosterStyle.poster;
    _showPosterTitle = true;
    _showPosterRating = true;
    _posterCorner = PosterCorner.standard;
    _writeString('poster_prefs.style', _posterStyle.name);
    _writeBool('poster_prefs.showTitle', true);
    _writeBool('poster_prefs.showRating', true);
    _writeString('poster_prefs.corner', _posterCorner.name);
    notifyListeners();
  }

  void resetReader() {
    _mangaDirection = MangaDirection.longStrip;
    _mangaFit = ReaderFit.width;
    _mangaTheme = ReaderTheme.dark;
    _novelFontSize = 16;
    _novelLineHeight = 1.5;
    _novelTheme = ReaderTheme.dark;
    _writeString('reader_prefs.mangaDirection', _mangaDirection.name);
    _writeString('reader_prefs.mangaFit', _mangaFit.name);
    _writeString('reader_prefs.mangaTheme', _mangaTheme.name);
    _writeDouble('reader_prefs.novelFontSize', _novelFontSize);
    _writeDouble('reader_prefs.novelLineHeight', _novelLineHeight);
    _writeString('reader_prefs.novelTheme', _novelTheme.name);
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

  void resetTapZones() {
    _tapLeft = TapAction.previousPage;
    _tapCenter = TapAction.toggleControls;
    _tapRight = TapAction.nextPage;
    _writeString('zmode_prefs.left', _tapLeft.name);
    _writeString('zmode_prefs.center', _tapCenter.name);
    _writeString('zmode_prefs.right', _tapRight.name);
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

  void resetDownloads() {
    _downloadLocation = 'Download/MOVEXA';
    _keepDownloadsPrivate = true;
    _parallelDownloads = 1;
    _connectionsPerDownload = 1;
    _writeString('download_prefs.location', _downloadLocation);
    _writeBool('download_prefs.private', _keepDownloadsPrivate);
    _writeInt('download_prefs.parallel', _parallelDownloads);
    _writeInt('download_prefs.connections', _connectionsPerDownload);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Companion and artwork
  // ---------------------------------------------------------------------------
  bool get companionEnabled => _companionEnabled;
  bool get decorativeArtwork => _decorativeArtwork;

  void setCompanionEnabled(bool value) {
    if (_companionEnabled == value) return;
    _companionEnabled = value;
    _writeBool('home_prefs.companion', value);
    notifyListeners();
  }

  void setDecorativeArtwork(bool value) {
    if (_decorativeArtwork == value) return;
    _decorativeArtwork = value;
    _writeBool('home_prefs.artwork', value);
    notifyListeners();
  }

  void resetCompanionArtwork() {
    _companionEnabled = true;
    _decorativeArtwork = false;
    _writeBool('home_prefs.companion', true);
    _writeBool('home_prefs.artwork', false);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Accessibility
  // ---------------------------------------------------------------------------
  void resetAccessibility() {
    setReduceMotion(false);
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------
  bool isNotificationEnabled(NotificationCategory category) {
    return _notifications[category] ?? category.defaultValue;
  }

  void setNotificationEnabled(NotificationCategory category, bool value) {
    if (category.locked) return;
    if (isNotificationEnabled(category) == value) return;
    _notifications[category] = value;
    _writeBool('notification_prefs.${category.name}', value);
    notifyListeners();
  }

  /// Master switch for the CR-62 "My likes and comments" group.
  bool get myActivityNotificationsEnabled => _myActivityNotifications;

  /// The stored sub-toggle value, even while the master is off.
  bool myActivitySelection(MyActivityNotification kind) {
    return _myActivity[kind] ?? true;
  }

  /// Effective delivery/filter state: master and the individual row.
  bool isMyActivityNotificationEnabled(MyActivityNotification kind) {
    return _myActivityNotifications && myActivitySelection(kind);
  }

  void setMyActivityNotificationsEnabled(bool value) {
    if (_myActivityNotifications == value) return;
    _myActivityNotifications = value;
    _writeBool('notification_prefs.myActivity', value);
    notifyListeners();
  }

  void setMyActivityNotificationEnabled(
    MyActivityNotification kind,
    bool value,
  ) {
    if (myActivitySelection(kind) == value) return;
    _myActivity[kind] = value;
    _writeBool('notification_prefs.myActivity.${kind.name}', value);
    notifyListeners();
  }

  void resetNotifications() {
    for (final NotificationCategory category in NotificationCategory.values) {
      _notifications[category] = category.defaultValue;
      _writeBool('notification_prefs.${category.name}', category.defaultValue);
    }
    _notifications[NotificationCategory.accountSecurity] = true;
    _myActivityNotifications = false;
    _writeBool('notification_prefs.myActivity', false);
    for (final MyActivityNotification kind in MyActivityNotification.values) {
      _myActivity[kind] = true;
      _writeBool('notification_prefs.myActivity.${kind.name}', true);
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Notification inbox (S14 local fixtures)
  // ---------------------------------------------------------------------------
  bool isNotificationRead(String id) => _readNotifications.contains(id);

  bool isNotificationDismissed(String id) =>
      _dismissedNotifications.contains(id);

  void markNotificationRead(String id) {
    if (!_readNotifications.add(id)) return;
    _writeNotificationInbox();
    notifyListeners();
  }

  void markAllNotificationsRead(Iterable<String> ids) {
    bool changed = false;
    for (final String id in ids) {
      changed = _readNotifications.add(id) || changed;
    }
    if (!changed) return;
    _writeNotificationInbox();
    notifyListeners();
  }

  void dismissNotification(String id) {
    if (!_dismissedNotifications.add(id)) return;
    _writeNotificationInbox();
    notifyListeners();
  }

  void clearNotificationInbox(Iterable<String> ids) {
    bool changed = false;
    for (final String id in ids) {
      changed = _dismissedNotifications.add(id) || changed;
    }
    if (!changed) return;
    _writeNotificationInbox();
    notifyListeners();
  }

  /// Restores dismissed local samples as unread so the empty state is
  /// reversible without a reload.
  void restoreNotificationSamples(Iterable<String> ids) {
    bool changed = false;
    for (final String id in ids) {
      changed = _dismissedNotifications.remove(id) || changed;
      changed = _readNotifications.remove(id) || changed;
    }
    if (!changed) return;
    _writeNotificationInbox();
    notifyListeners();
  }

  void _writeNotificationInbox() {
    _writeStringList(
      'notification_prefs.read',
      _readNotifications.toList()..sort(),
    );
    _writeStringList(
      'notification_prefs.dismissed',
      _dismissedNotifications.toList()..sort(),
    );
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

  @override
  void dispose() {
    _badgeAccentNotifier.dispose();
    super.dispose();
  }
}

enum TapZone { left, center, right }

extension ReaderThemeColors on ReaderTheme {
  Color get background {
    switch (this) {
      case ReaderTheme.dark:
        return AppColors.readerDarkBg;
      case ReaderTheme.black:
        return AppColors.readerBlackBg;
      case ReaderTheme.sepia:
        return AppColors.readerSepiaBg;
      case ReaderTheme.gray:
        return AppColors.readerGrayBg;
      case ReaderTheme.paper:
        return AppColors.readerPaperBg;
      case ReaderTheme.light:
        return AppColors.readerLightBg;
    }
  }

  Color get foreground {
    switch (this) {
      case ReaderTheme.dark:
        return AppColors.textPrimary;
      case ReaderTheme.black:
        return AppColors.readerBlackText;
      case ReaderTheme.sepia:
        return AppColors.readerSepiaText;
      case ReaderTheme.gray:
        return AppColors.readerGrayText;
      case ReaderTheme.paper:
        return AppColors.readerPaperText;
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

  /// Null outside the app scope, for reusable widgets that must still render
  /// in isolation (for example golden or unit tests).
  static AppSettingsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppSettingsScope>()
        ?.notifier;
  }

  /// Reads the controller without registering an inherited dependency.
  /// Widgets that own a filtered listener use this so unrelated settings
  /// notifications cannot rebuild them.
  static AppSettingsController? maybeRead(BuildContext context) {
    final InheritedElement? element = context
        .getElementForInheritedWidgetOfExactType<AppSettingsScope>();
    final AppSettingsScope? scope = element?.widget as AppSettingsScope?;
    return scope?.notifier;
  }

  static AppSettingsController read(BuildContext context) {
    final AppSettingsController? settings = maybeRead(context);
    assert(settings != null, 'AppSettingsScope is missing above this widget.');
    return settings!;
  }
}
