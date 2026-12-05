import '../../../core/settings/app_settings.dart';
import '../../../core/tokens/token_service.dart';
import 'companion_models.dart';
import 'companion_seed.dart';

enum CompanionSize {
  small('Small', 0.72),
  medium('Medium', 1.0),
  large('Large', 1.35);

  const CompanionSize(this.label, this.scale);

  final String label;
  final double scale;

  static CompanionSize fromStorage(String? value) => values.firstWhere(
        (CompanionSize size) => size.name == value,
        orElse: () => CompanionSize.medium,
      );
}

enum CompanionSpeed {
  slow('Slow', 0.65),
  normal('Normal', 1.0),
  fast('Fast', 1.45);

  const CompanionSpeed(this.label, this.scale);

  final String label;
  final double scale;

  static CompanionSpeed fromStorage(String? value) => values.firstWhere(
        (CompanionSpeed speed) => speed.name == value,
        orElse: () => CompanionSpeed.normal,
      );
}

/// Where the companion is allowed to draw. Launch, Who's watching, players
/// and readers are always excluded regardless of this choice.
enum CompanionShowScope {
  home('Home only'),
  mainTabs('Home and browsing'),
  allScreens('Every screen');

  const CompanionShowScope(this.label);

  final String label;

  static CompanionShowScope fromStorage(String? value) => values.firstWhere(
        (CompanionShowScope scope) => scope.name == value,
        orElse: () => CompanionShowScope.mainTabs,
      );
}

enum CompanionIdleBehaviour {
  wander('Wander'),
  sit('Sit after a while'),
  sleep('Sleep after a while');

  const CompanionIdleBehaviour(this.label);

  final String label;

  static CompanionIdleBehaviour fromStorage(String? value) => values.firstWhere(
        (CompanionIdleBehaviour idle) => idle.name == value,
        orElse: () => CompanionIdleBehaviour.wander,
      );
}

enum CompanionUnlockResult {
  unlocked,
  alreadyUnlocked,
  notEnoughTokens,
  readOnly,
}

/// Companion preferences, the unlocked shelf and the token boundary.
///
/// Osage-chan is the one free companion. Hitori Gotou and everything else stay
/// locked at the flat token price and unlock only through the existing ledger
/// (mock in debug and profile builds, read-only "coming with accounts" in
/// release).
class CompanionLibrary {
  CompanionLibrary({
    required this.settings,
    TokenService? tokens,
  }) : tokens = tokens ?? createTokenService(settings);

  static const String activeKey = 'companion.activeId';
  static const String sizeKey = 'companion.size';
  static const String speedKey = 'companion.speed';
  static const String roamKey = 'companion.roamAnywhere';
  static const String reactionsKey = 'companion.reactions';
  static const String scopeKey = 'companion.scope';
  static const String idleKey = 'companion.idle';
  static const String fpsKey = 'companion.fps';
  static const String effectsKey = 'companion.effects';
  static const String unlockedKey = 'companion.unlocked';

  final AppSettingsController settings;
  final TokenService tokens;

  /// Free first so the gallery opens on the one companion that needs no
  /// unlock; the rest keep the supplied order.
  List<CompanionSeed> get companions => <CompanionSeed>[
        freeCompanion,
        for (final CompanionSeed seed in kCompanions)
          if (!seed.free) seed,
      ];

  CompanionSeed get freeCompanion =>
      kCompanions.firstWhere((CompanionSeed seed) => seed.free);

  /// Kept for callers that only need a safe default; it is the free companion,
  /// not necessarily the first seed in the supplied catalogue.
  CompanionSeed get firstCompanion => freeCompanion;

  int get count => kCompanions.length;

  CompanionSeed? byId(String? id) {
    if (id == null) return null;
    for (final CompanionSeed seed in kCompanions) {
      if (seed.id == id) return seed;
    }
    return null;
  }

  Set<String> get unlockedIds {
    final String raw = settings.getPref<String>(unlockedKey, '');
    return raw
        .split(',')
        .map((String id) => id.trim())
        .where((String id) => id.isNotEmpty)
        .toSet();
  }

  bool isUnlocked(CompanionSeed seed) =>
      seed.free || unlockedIds.contains(seed.id);

  int get unlockedCount =>
      kCompanions.where((CompanionSeed seed) => isUnlocked(seed)).length;

  CompanionSeed get storedActive =>
      byId(settings.getPref<String>(activeKey, firstCompanion.id)) ??
      firstCompanion;

  /// A locked companion can never become the visible one; this protects a
  /// release build from a debug-era preference pointing at paid art.
  CompanionSeed get activeCompanion =>
      isUnlocked(storedActive) ? storedActive : firstCompanion;

  bool get activeIsUnlocked => isUnlocked(activeCompanion);

  bool get visible =>
      settings.companionEnabled && activeIsUnlocked && !forceHidden;

  /// Tests and the hide policy may force the layer off without changing the
  /// stored preference.
  bool forceHidden = false;

  void select(CompanionSeed seed) {
    if (!isUnlocked(seed)) return;
    settings.setPrefString(activeKey, seed.id);
    settings.setCompanionEnabled(true);
  }

  void dismiss() {
    settings.setCompanionEnabled(false);
  }

  CompanionUnlockResult unlock(CompanionSeed seed) {
    if (isUnlocked(seed)) return CompanionUnlockResult.alreadyUnlocked;
    if (!tokens.isMock) return CompanionUnlockResult.readOnly;
    if (!tokens.spend(
      seed.tokenPrice,
      title: 'Companion unlocked',
      detail: seed.name,
    )) {
      return CompanionUnlockResult.notEnoughTokens;
    }
    final Set<String> next = unlockedIds..add(seed.id);
    settings.setPrefString(unlockedKey, next.join(','));
    return CompanionUnlockResult.unlocked;
  }

  CompanionSize get size =>
      CompanionSize.fromStorage(settings.getPref<String?>(sizeKey, null));

  void setSize(CompanionSize value) =>
      settings.setPrefString(sizeKey, value.name);

  CompanionSpeed get speed =>
      CompanionSpeed.fromStorage(settings.getPref<String?>(speedKey, null));

  void setSpeed(CompanionSpeed value) =>
      settings.setPrefString(speedKey, value.name);

  /// Full-screen roaming is the default. The switch remains available for
  /// users who prefer the old floor-only walk.
  bool get roamAnywhere => settings.getPref<bool>(roamKey, true);

  void setRoamAnywhere(bool value) => settings.setPrefBool(roamKey, value);

  bool get reactions => settings.getPref<bool>(reactionsKey, true);

  void setReactions(bool value) => settings.setPrefBool(reactionsKey, value);

  /// CR-54d: cute vector effects are on by default; Performance mode and
  /// reduced motion still suppress them in the overlay.
  bool get effects => settings.getPref<bool>(effectsKey, true);

  void setEffects(bool value) => settings.setPrefBool(effectsKey, value);

  CompanionShowScope get scope =>
      CompanionShowScope.fromStorage(settings.getPref<String?>(scopeKey, null));

  void setScope(CompanionShowScope value) =>
      settings.setPrefString(scopeKey, value.name);

  CompanionIdleBehaviour get idleBehaviour =>
      CompanionIdleBehaviour.fromStorage(
          settings.getPref<String?>(idleKey, null));

  void setIdleBehaviour(CompanionIdleBehaviour value) =>
      settings.setPrefString(idleKey, value.name);

  /// The verified target is 30 fps. Performance mode lowers the overlay to
  /// 12 fps; the user-facing switch keeps 30 fps or 12 fps.
  int get frameRateCap {
    final int value = settings.getPref<int>(fpsKey, 30);
    return value == 12 ? 12 : 30;
  }

  void setFrameRateCap(int value) =>
      settings.setPrefInt(fpsKey, value == 12 ? 12 : 30);

  /// Presentation preferences only. Unlocks and the mock token balance are
  /// purchases/dev state and are deliberately kept.
  void resetPreferences() {
    settings.resetPrefs(<String>[
      activeKey,
      sizeKey,
      speedKey,
      roamKey,
      reactionsKey,
      scopeKey,
      idleKey,
      fpsKey,
      effectsKey,
    ]);
    settings.setCompanionEnabled(true);
  }
}

/// Pure hide policy so tests can exercise every route without building the
/// whole navigator.
class CompanionVisibilityPolicy {
  const CompanionVisibilityPolicy._();

  static const Set<String> alwaysHidden = <String>{
    '/',
    's01Splash',
    'SplashScreen',
    's37',
    's37ProfilePicker',
    'ProfilePickerScreen',
    's31Player',
    's32DrmPlayer',
    's33TvPlayer',
    's34MangaReader',
    's35NovelReader',
    's62PhonePlayer',
    's63TvPlayerNative',
    'MangaReaderScreen',
    'NovelReaderScreen',
    'PhonePlayerScreen',
    'DrmPlayerScreen',
    'TvPlayerScreen',
    'LocalVideoPlayerScreen',
    'SenpaiScreen',
    'TrailerScreen',
  };

  static const Set<String> mainTabs = <String>{
    's04Home',
    's05Search',
    's06MyList',
    's07Downloads',
    's08History',
    's09Schedule',
    's10Genres',
    's13ListsHub',
    's38ProfileHome',
    's74Tokens',
  };

  /// Route names stored as enum names, for example `s40Settings`.
  static bool hiddenForRoute(String? name) {
    if (name == null) return false;
    if (alwaysHidden.contains(name)) return true;
    return name.endsWith('PlayerScreen') ||
        name.endsWith('ReaderScreen') ||
        name.endsWith('TrailerScreen');
  }

  static bool shouldShow({
    required String? routeName,
    required bool popupOpen,
    required CompanionShowScope scope,
    required bool enabled,
    required bool unlocked,
    required bool appResumed,
  }) {
    if (!enabled || !unlocked || !appResumed || popupOpen) return false;
    if (hiddenForRoute(routeName)) return false;
    switch (scope) {
      case CompanionShowScope.home:
        return routeName == null;
      case CompanionShowScope.mainTabs:
        return routeName == null || mainTabs.contains(routeName);
      case CompanionShowScope.allScreens:
        return true;
    }
  }
}
