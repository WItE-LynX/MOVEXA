import 'package:flutter/material.dart';

import '../content/content_type.dart';

/// Central design tokens for the Flutter chrome.
///
/// The native player palette (`#FF626D`) is deliberately absent: the native
/// player is a separate system and must not use these Flutter tokens.
class AppColors {
  AppColors._();

  static const Color transparent = Color(0x00000000);

  static const Color bg = Color(0xFF000000);
  static const Color bgAmoled = Color(0xFF000000);
  static const Color surface = Color(0xFF101013);
  static const Color surfaceAmoled = Color(0xFF08080A);
  static const Color surface2 = Color(0xFF1A1A1F);
  static const Color surface2Amoled = Color(0xFF121216);

  /// Reference violet. Matches the selected icon and See All links in the
  /// Phase 2.2 visual reference.
  static const Color accent = Color(0xFF9B6DFF);
  static const Color onAccent = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFC7C7C7);
  static const Color textTertiary = Color(0xFF8A8A93);

  /// CR-33: light-theme surfaces and text. The accent is darkened from the kit
  /// violet so text and icons keep AA contrast on white.
  static const Color lightBg = Color(0xFFF5F4F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurface2 = Color(0xFFEDEAF3);
  static const Color lightTextPrimary = Color(0xFF17131F);
  static const Color lightTextSecondary = Color(0xFF4B4657);
  static const Color lightTextTertiary = Color(0xFF6E687C);
  static const Color lightAccent = Color(0xFF6B46D6);
  static const Color lightDivider = Color(0x2417131F);
  static const Color lightShadow = Color(0x1F17131F);

  /// CR-33 Dim: a low-luminance grey theme that keeps white text.
  static const Color dimBg = Color(0xFF15161A);
  static const Color dimSurface = Color(0xFF1E2026);
  static const Color dimSurface2 = Color(0xFF282A32);

  static const Color divider = Color(0x1FFFFFFF);
  static const Color scrim = Color(0x8A000000);
  static const Color shadow = Color(0x66000000);

  /// Image-overlay stops. Screens use these instead of raw black alphas.
  static const Color overlaySoft = Color(0x22000000);
  static const Color overlayMedium = Color(0x66000000);
  static const Color overlayBar = Color(0x99000000);
  static const Color overlayStrong = Color(0xB3000000);
  static const Color overlayHeavy = Color(0xCC000000);

  /// Dock and brand accents drawn locally (not third-party artwork).
  static const Color dockInactive = Color(0xFF9A9A9A);
  static const Color dockAvatarTop = Color(0xFF4A3A6B);
  static const Color dockAvatarBottom = Color(0xFF1A1622);
  static const Color brandSlash = Color(0xFFE23A45);
  static const Color quickTileTint = Color(0xFF24143F);

  /// Liquid-glass chrome used by the dock, top-bar actions and switcher.
  static const Color glass = Color(0x80101013);
  static const Color glassStrong = Color(0xB3101013);

  /// CR-33 user-selectable glass tints. Kept in the theme so feature screens
  /// never carry raw colour literals.
  static const Color glassTintNeutral = Color(0xFF101013);
  static const Color glassTintViolet = Color(0xFF1A1030);
  static const Color glassTintWarm = Color(0xFF2A1810);
  static const Color glassTintCool = Color(0xFF0F1A24);
  static const Color glassTintBlack = Color(0xFF000000);

  static const List<(String, Color)> glassTintPresets = <(String, Color)>[
    ('Neutral', glassTintNeutral),
    ('Violet', glassTintViolet),
    ('Warm', glassTintWarm),
    ('Cool', glassTintCool),
    ('Black', glassTintBlack),
  ];

  /// CR-13 glass slider. Keeps the kit hue and blur, and scales only the tint
  /// alpha around the CR-07 value. 1.0 is the default 0xB3 tint.
  static Color glassTint(double intensity) {
    final double alpha = (0xB3 / 255 * intensity).clamp(0.40, 0.88);
    return const Color(0xFF101013).withValues(alpha: alpha);
  }

  /// CR-20 dock/hamburger glass. The 1.0 value is about 31% tint, inside the
  /// requested 25–35% band. `0` is the Off fallback: a tinted surface with no
  /// blur, handled by [AppColors.dockGlassBlur].
  static Color dockGlassTint(
    double intensity, {
    Color tint = const Color(0xFF101013),
  }) {
    if (intensity <= 0) {
      return tint.withValues(alpha: 0.30);
    }
    final double alpha = 0.22 + (intensity.clamp(0, 1.4) / 1.4) * 0.13;
    return tint.withValues(alpha: alpha);
  }

  /// CR-20: 1 px border at 16% white.
  static const Color dockGlassBorder = Color(0x29FFFFFF);

  /// CR-20: soft top highlight over the tint.
  static const Color dockGlassHighlightTop = Color(0x29FFFFFF);
  static const Color dockGlassHighlightBottom = Color(0x05FFFFFF);

  /// CR-20: soft drop shadow behind the glass.
  static const Color dockGlassShadow = Color(0x73000000);

  /// CR-21: saved-poster scrim, derived from the detail hero scrim stops.
  static const Color savedScrimMid = Color(0x33000000);
  static const Color savedScrimBottom = Color(0xE6000000);

  /// CR-07 USER-OVERRIDE: the dock tint drops from 0xCC to 0xB3 so more of
  /// the artwork shows through. The blur stays at the kit base of 24.
  ///
  /// CR-20 USER-OVERRIDE: the dock/hamburger blur drops to 14 and the tint is
  /// now [dockGlassTint]; the old kit values are kept in `docs/TUNE_LOG.md`.
  static const double glassDockBlur = 14;
  static const Color glassBorder = Color(0x1FFFFFFF);

  /// CR-20: Off (0) removes the blur but keeps the tinted fallback.
  static double dockGlassBlur(double intensity) =>
      intensity <= 0 ? 0 : glassDockBlur;
  static const Color rating = Color(0xFFFFC24B);

  static const Color danger = Color(0xFFFF4D57);
  static const Color success = Color(0xFF32D583);
  static const Color warning = Color(0xFFFFB020);
  static const Color info = Color(0xFF4D8DFF);

  // Reader surfaces. Each preset pairs a page background with its ink.
  static const Color readerDarkBg = Color(0xFF0B0B0F);
  static const Color readerBlackBg = Color(0xFF000000);
  static const Color readerSepiaBg = Color(0xFFF4ECD8);
  static const Color readerGrayBg = Color(0xFF2E3035);
  static const Color readerPaperBg = Color(0xFFFAF7F0);
  static const Color readerLightBg = Color(0xFFF7F7FA);
  static const Color readerBlackText = Color(0xFFE8E8EA);
  static const Color readerSepiaText = Color(0xFF3A2E1F);
  static const Color readerGrayText = Color(0xFFE6E7E9);
  static const Color readerPaperText = Color(0xFF26221C);
  static const Color readerLightText = Color(0xFF1B1B1F);

  /// CR-41: neutral backings for user-supplied streaming logos. A tile is
  /// dark for white marks, light for black marks, and follows the theme for
  /// coloured marks; see [ProviderLogoTone] and `ProviderTile`.
  static const Color providerTileDark = Color(0xFF15151B);
  static const Color providerTileLight = Color(0xFFF3F3F7);
  static const Color providerTileBorderDark = Color(0x29FFFFFF);
  static const Color providerTileBorderLight = Color(0x1F17131F);

  /// Token-based poster artwork. No network image is used in Phase 1.
  static const List<List<Color>> posterGradients = <List<Color>>[
    <Color>[Color(0xFF3B2467), Color(0xFF1B1435), Color(0xFF08060F)],
    <Color>[Color(0xFF123A4A), Color(0xFF0C2130), Color(0xFF05080D)],
    <Color>[Color(0xFF4A1A2C), Color(0xFF24101B), Color(0xFF0A0508)],
    <Color>[Color(0xFF163D2F), Color(0xFF0D241D), Color(0xFF050A08)],
    <Color>[Color(0xFF4A3417), Color(0xFF281D0D), Color(0xFF0A0704)],
    <Color>[Color(0xFF23244F), Color(0xFF15162F), Color(0xFF06060C)],
    <Color>[Color(0xFF4A1D3A), Color(0xFF291023), Color(0xFF0A0508)],
    <Color>[Color(0xFF23303D), Color(0xFF141D26), Color(0xFF06080A)],
  ];

  /// CR-05 original genre art sets, one per content type. These are local
  /// gradient placeholders, never third-party images.
  static const Map<ContentType, List<List<Color>>> genreArtSets =
      <ContentType, List<List<Color>>>{
    ContentType.anime: <List<Color>>[
      <Color>[Color(0xFF5A2A83), Color(0xFF160A26)],
      <Color>[Color(0xFF1F5C73), Color(0xFF07171D)],
      <Color>[Color(0xFF7A2B5A), Color(0xFF1C0714)],
      <Color>[Color(0xFF3A3F8F), Color(0xFF0A0B24)],
    ],
    ContentType.movieTv: <List<Color>>[
      <Color>[Color(0xFF7A2E2A), Color(0xFF1B0908)],
      <Color>[Color(0xFF6B4A1F), Color(0xFF1A1206)],
      <Color>[Color(0xFF2C4A63), Color(0xFF08131C)],
      <Color>[Color(0xFF4C3550), Color(0xFF120B14)],
    ],
    ContentType.manga: <List<Color>>[
      <Color>[Color(0xFF4A4A52), Color(0xFF0B0B0F)],
      <Color>[Color(0xFF6B2F2F), Color(0xFF160808)],
      <Color>[Color(0xFF3E4F45), Color(0xFF0A120E)],
      <Color>[Color(0xFF5C4A2E), Color(0xFF161006)],
    ],
    ContentType.novel: <List<Color>>[
      <Color>[Color(0xFF2E4A3A), Color(0xFF08130D)],
      <Color>[Color(0xFF5A2F3A), Color(0xFF17080C)],
      <Color>[Color(0xFF3A425C), Color(0xFF0A0D17)],
      <Color>[Color(0xFF6B5326), Color(0xFF171105)],
    ],
  };

  /// CR-14 fallback mist behind the Who's watching picture.
  static const List<Color> profileFallbackGradient = <Color>[
    Color(0xFF2A1745),
    Color(0xFF120C1E),
    Color(0xFF000000),
  ];

  static const Color profileAvatarPlaceholder = Color(0xFF24143F);

  /// CR-17/CR-18 original misty placeholder, used when no cover/avatar exists.
  static const Color profileMistTop = Color(0xFF2B3140);
  static const Color profileMistMid = Color(0xFF1B1E27);
  static const Color profileMistBottom = Color(0xFF101116);

  /// Soft highlight at the end of the avatar gradient ring.
  static const Color profileRingHighlight = Color(0x55FFFFFF);
}

class AccentOption {
  const AccentOption(this.name, this.color);

  final String name;
  final Color color;
}

class AppAccents {
  AppAccents._();

  /// Violet is the Phase 2.2 reference default.
  static const int defaultIndex = 2;

  /// CR-33: the eight kit presets stay first; sixteen more named presets follow.
  static const List<AccentOption> options = <AccentOption>[
    AccentOption('Coral', Color(0xFFFF4D57)),
    AccentOption('Blue', Color(0xFF4D8DFF)),
    AccentOption('Violet', Color(0xFF9B6DFF)),
    AccentOption('Emerald', Color(0xFF32D583)),
    AccentOption('Amber', Color(0xFFFFB020)),
    AccentOption('Rose', Color(0xFFFF5FA2)),
    AccentOption('Cyan', Color(0xFF3DD6D0)),
    AccentOption('Crimson', Color(0xFFF04438)),
    AccentOption('Ocean', Color(0xFF2E7DD1)),
    AccentOption('Teal', Color(0xFF14B8A6)),
    AccentOption('Mint', Color(0xFF5EE0A0)),
    AccentOption('Lime', Color(0xFFA3D93C)),
    AccentOption('Olive', Color(0xFF8A9A3B)),
    AccentOption('Sand', Color(0xFFD8B978)),
    AccentOption('Peach', Color(0xFFFF9A6B)),
    AccentOption('Orange', Color(0xFFFF7A1A)),
    AccentOption('Rust', Color(0xFFC25A34)),
    AccentOption('Magenta', Color(0xFFE04FC4)),
    AccentOption('Fuchsia', Color(0xFFB84DFF)),
    AccentOption('Lavender', Color(0xFFB8A6FF)),
    AccentOption('Indigo', Color(0xFF5C6BFF)),
    AccentOption('Steel', Color(0xFF7C8FA6)),
    AccentOption('Graphite', Color(0xFF9AA0A8)),
    AccentOption('Gold', Color(0xFFE8C45A)),
  ];
}

class AppSpacing {
  AppSpacing._();

  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x7 = 28;
  static const double x8 = 48;
  static const double x9 = 96;

  static const double pageInset = 28;
  static const double cardInset = 20;
  static const double dockHeight = 62;
  static const double minTapTarget = 48;
}

class AppRadius {
  AppRadius._();

  static const double hairline = 2;
  static const double badge = 8;
  static const double optical = 8.84;
  static const double small = 10;
  static const double poster = 12;
  static const double field = 12;
  static const double card = 14;
  static const double button = 14;

  /// The kit has no dialog radius. The nearest component is the 14 dp card.
  /// `[DERIVED] 06 §3`; the old 20 dp value was invented.
  static const double dialog = 14;
  static const double sheet = 24;
  static const double avatar = 36;
  static const double pill = 999;
}

/// Component geometry copied from `06_DESIGN_TOKENS.md`.
///
/// Widgets use these names instead of repeating numbers. A value marked
/// `[DERIVED]` copies the nearest kit component and is logged in
/// `docs/PHASE2_DECISIONS.md`.
class AppSizes {
  AppSizes._();

  static const double appBarHeight = 56;
  static const double statusBarHeight = 32;

  // Kit dock geometry. The separate menu button is a new component derived
  // from the 38 dp active pill and the 48 dp tap target.
  static const double dockWidth = 367;
  static const double dockHeight = 62;
  static const double dockItemWidth = 72.4;
  static const double dockActiveHeight = 38;

  /// CR-13: the hero artwork now sits at its natural cover scale, so a
  /// horizontal parallax shift would expose the page edge. The depth cue is
  /// dropped rather than re-cropping the poster.
  static const double heroParallax = 0;
  static const double dockBottomMargin = 51.8;
  static const double dockIcon = 27;
  static const double dockLabel = 10;
  static const double dockMenu = 51;
  static const double dockMenuGap = 8;
  static const double dockSideInset = 28;

  /// Space a scrolling tab leaves under its last item so the floating dock
  /// never covers content. Replaces the Phase 2 fixed 120 dp inset.
  static const double shellBottomInset = 124;

  static const double homeTopBarInset = 30;
  static const double homeTopBarAction = 32;
  static const double homeTopBarActionGap = 5;
  static const double homeTopBarLogo = 28;

  static const double heroHeight = 416;

  /// The hero now reaches the quick-action row instead of stopping above it.
  /// 0.70 keeps the title block clear of the two shortcuts on short phones.
  static const double heroHeightFraction = 0.70;

  /// 1.0 shows the artwork at its natural cover scale; the old 1.12 crop read
  /// as too tight on tall phones.
  static const double heroArtworkZoom = 1.0;

  /// Slow artwork-only drift. The 5 s hero rotation only reveals the first
  /// ~40% of this, so a poster never reaches full zoom before switching.
  static const double heroArtworkZoomAmount = 0.06;

  /// Space reserved inside the hero for the Schedule & lists / Genres row.
  static const double heroQuickActionsBand = 70;
  static const double heroDotsHeight = 36;
  static const double heroTitleMaxWidth = 312;

  /// Height of TMDB's stylised title logo in the hero. The logo is capped at
  /// 96 dp; MOVEXA's hero is tall enough for that cap while keeping the
  /// meta line and View Details pill in place.
  static const double heroLogoHeight = 96;
  static const double heroButtonHeight = 34;
  static const double heroButtonMinWidth = 112;

  static const double quickTileHeight = 46;
  static const double quickTileGap = 10;
  static const double quickTileRadius = 14;

  static const double continueCardWidth = 157;
  static const double continueCardHeight = 89;
  static const double continueCardGap = 9;
  static const double continueCardRadius = 10;

  static const double switcherWidth = 248;
  static const double switcherRowHeight = 44;
  static const double switcherRadius = 22;

  static const double profileAvatarLarge = 112;

  /// CR-17: Profile-tab header avatar (kit 72 dp + large tile, 88 dp).
  static const double profileHeaderAvatar = 88;

  /// CR-31: the Profile tab lifts its avatar, name, bio and stats by this
  /// fraction of the screen height. The banner geometry is not affected.
  static const double profileTabLiftFraction = 0.05;

  /// CR-53: additional lift on top of CR-31 (3.5 % of the screen height).
  static const double profileTabExtraLiftFraction = 0.035;

  /// CR-18: Edit-profile avatar (S90 96 dp).
  static const double editProfileAvatar = 96;

  /// CR-18: initials size inside the 96 dp avatar.
  static const double editProfileInitials = 30;

  /// CR-17/CR-18: 16:9 cover preview in Edit profile.
  static const double profileCoverAspect = 16 / 9;

  /// CR-26: 42 dp is the old 32 dp gap plus 31 %, inside the 25-35 % band.
  static const double profileTileGap = 42;
  static const double profileTileRadius = 14;

  /// CR-26: 33 sp is 17.5 % smaller than the old 40 sp title.
  static const double profileTitleSize = 33;
  static const double profileTitleGap = 12;
  static const double profileTaglineGap = 8;
  static const double profileLabelSize = 18;
  static const double profileLabelGap = 16;
  static const double profileAvatarIcon = 52;
  static const double profileAddIcon = 42;
  static const double profilePillHeight = 48;
  static const double profilePillPadding = 24;
  static const double profilePillFont = 16;

  static const double settingsCardWidth = 356.6;
  static const double settingsRowHeight = 70.9;
  static const double settingsIconTile = 34.3;
  static const double settingsChevron = 24;

  static const double searchFieldWidth = 349.7;
  static const double searchFieldHeight = 45;

  static const double posterWidth = 106.7;
  static const double posterHeight = 163.8;
  static const double posterGap = 14.5;
  static const double posterRadius = 12.2;
  static const double posterTitleGap = 7;
  static const double posterTitleLine = 18;
  static const double seeAllPosterWidth = 112;
  static const double seeAllPosterHeight = 167.2;
  static const double seeAllGap = 10.7;
  static const double seeAllSideMargin = 27.4;
  static const double seeAllRadius = 10.3;
  static const double seeAllOptionPaneWidth = 116;
  static const double seeAllOptionGap = 12;
  static const double seeAllOptionRowHeight = 46;

  static const double chipHeight = 35.4;
  static const double chipPaddingH = 12.2;
  static const double chipGap = 7.2;

  /// Phase 3 list, detail and reader geometry. All values copy the nearest
  /// kit token; no measured pixel count becomes a production constant.
  static const double listThumbWidth = 72;
  static const double listThumbHeight = 108;
  static const double detailHeroHeight = 320;
  static const double episodeRowHeight = 70.9;
  static const double avatarLarge = 72;
  static const double calendarCell = 40;
  static const double readerPageInset = 28;
  static const double readerMaxWidth = 640;

  /// F2/F3: fixed chrome heights the readers reserve so page text and the
  /// back arrow never sit under the bars. [DERIVED] 48 dp tap target plus the
  /// kit's 8/20 dp and 20/12 dp vertical padding.
  static const double readerTopBarHeight = 76;
  static const double readerBottomBarHeight = 136;
  static const double playerSurfaceHeight = 220;
  static const double progressBarHeight = 3;
  static const double iconSmall = 18;
  static const double iconMedium = 20;
  static const double listThumbRadius = 10.3;
  static const double statusPillHeight = 22;

  /// CR-09 My List top pill. 64 dp = the 48 dp tap target plus two 8 dp
  /// steps of breathing room. `[DERIVED]`
  static const double listTopPillHeight = 64;

  /// CR-09 avatar inside the top pill. 42 dp = the 36 dp kit avatar plus a
  /// 6 dp optical lift for the larger pill. `[DERIVED]`
  static const double listTopPillAvatar = 42;

  /// CR-09 two-column saved grid. 0.51 is the two-column phone width divided
  /// by the kit poster plus two text lines. `[DERIVED]`
  static const double libraryGridAspect = 0.51;
  static const double progressTrack = 4;
  static const double gridSpacing = 10.7;
  static const double gridRowSpacing = 18;

  /// CR-21: saved-poster progress ring `[DERIVED]` from the kit 4 dp progress
  /// track and the 38 dp active pill.
  static const double savedRing = 34;
  static const double savedRingStroke = 3.2;
  static const double savedRingLabel = 8.5;
  static const double detailAction = 44;
  static const double detailHeroScrim = 0.55;
  static const double calendarDot = 5;

  static const double sheetGrabberWidth = 32;
  static const double sheetGrabberHeight = 3;
  static const double sheetRowHeight = 53.3;
  static const double sheetBottomInset = 96;

  static const double primaryButtonWidth = 350.4;
  static const double primaryButtonHeight = 43.8;
  static const double ctaWidth = 140.2;
  static const double ctaHeight = 45.7;

  static const double playButton = 56;
  static const double seekButton = 48;
  static const double ratingBadge = 15;

  /// No drawer width exists in the kit. The settings card is the nearest
  /// full-width component. `[DERIVED] 06 §5.3`.
  static const double drawerWidth = settingsCardWidth;

  /// CR-15: the Flutter launch mark matches the 160 dp X inside the Android
  /// 12 system splash so the hand-off feels continuous. The 160 dp value is
  /// `[DERIVED]` from the platform splash icon's 160 dp safe content.
  static const double splashMark = 160;

  /// Top-bar placeholder symbol. The kit has no brand size; the dock icon is
  /// the nearest measured icon token. `[DERIVED] 06 §5.2`.
  static const double topBarMark = 24;

  static const double topBarAction = 48;
  static const double drawerItemHeight = 56;
  static const double drawerAvatar = 36;
  static const double drawerCheck = 20;
  static const double profileTile = 140;
  static const double profileAvatar = 72;
  static const double settingsResetButton = 43.8;

  /// Status/empty glyph and loader geometry. These reuse the nearest measured
  /// kit icon or inset scale; no new brand size is introduced. `[DERIVED] 06 §5`.
  static const double statusIcon = 40;
  static const double splashLoaderWidth = 120;
  static const double splashLoaderHeight = 3;
  static const double edgeSwipeWidth = 24;

  /// Accent swatch and appearance preview geometry retained from Phase 1.
  static const double accentSwatch = 44;
  static const double accentSwatchIcon = 28;
  static const double previewBar = 3;
  static const double previewIcon = 22;
  static const double smallChevron = 18;

  /// Home state and skeleton geometry retained from Phase 1. `[DERIVED] 06 §5.5`.
  static const double homeStateHeight = 420;
  static const double homeHeroHeight = 440;
  static const double homeSkeletonTileHeight = 76;
  static const double homeSkeletonLabelHeight = 24;
  static const double homeSkeletonLabelWidth = 160;
  static const double homeSkeletonLabelWideWidth = 190;
  static const double homeSkeletonRowHeight = 188;
  static const double homeSkeletonPosterWidth = 112;
  static const double homeSkeletonPosterHeight = 168;

  /// Decorative artwork glyphs. These are art placeholders, not text styles.
  static const double posterGlyph = 52;
  static const double heroGlyph = 190;
  static const double sheetGlyph = 40;

  static const double minTapTarget = 48;
}

/// Motion values copied from `06_DESIGN_TOKENS.md §7`.
///
/// Only functional motion is listed. Decorative motion is disabled by the
/// reduced-motion setting.
class AppCurves {
  AppCurves._();

  static const Curve standard = Curves.easeOut;
  static const Curve drawer = Curves.easeOutCubic;
  static const Curve page = Curves.fastOutSlowIn;
}

class AppOpacity {
  AppOpacity._();

  static const double divider = 0.12;
  static const double scrim = 0.54;
  static const double accentSoft = 0.13;
  static const double disabled = 0.38;
  static const double artwork = 0.06;
}

class AppText {
  /// CR-33: light mode maps the kit's semantic text colours without touching
  /// every call site. Dark mode returns the shared const style unchanged.
  static bool _light = false;
  static bool _bold = false;
  static bool _highContrast = false;
  static final Map<TextStyle, TextStyle> _lightCache = <TextStyle, TextStyle>{};

  static void applyBrightness(Brightness brightness) {
    _light = brightness == Brightness.light;
  }

  /// CR-43: Bold text and high contrast are global reading aids applied on top
  /// of the light/dark mapping, so every AppText call site follows the switch.
  static void applyAccessibility({
    required bool bold,
    required bool highContrast,
  }) {
    _bold = bold;
    _highContrast = highContrast;
  }

  static FontWeight _boldWeight(FontWeight? weight) {
    final int value = (weight ?? FontWeight.w400).value + 200;
    if (value >= 900) return FontWeight.w900;
    if (value >= 800) return FontWeight.w800;
    if (value >= 700) return FontWeight.w700;
    if (value >= 600) return FontWeight.w600;
    return FontWeight.w500;
  }

  static TextStyle _adapt(TextStyle style) {
    TextStyle result = style;
    if (_light) {
      result = _lightCache.putIfAbsent(style, () {
        final Color? source = style.color;
        final Color mapped;
        if (source == AppColors.textPrimary) {
          mapped = AppColors.lightTextPrimary;
        } else if (source == AppColors.textSecondary) {
          mapped = AppColors.lightTextSecondary;
        } else if (source == AppColors.textTertiary) {
          mapped = AppColors.lightTextTertiary;
        } else if (source == AppColors.accent) {
          mapped = AppColors.lightAccent;
        } else if (source == const Color(0xFFC7C7C7) ||
            source == const Color(0xFFC9C9C9)) {
          mapped = AppColors.lightTextSecondary;
        } else if (source == const Color(0xFF9A9A9A)) {
          mapped = AppColors.lightTextTertiary;
        } else if (source == AppColors.onAccent) {
          mapped = AppColors.onAccent;
        } else {
          return style;
        }
        return style.copyWith(color: mapped);
      });
    }
    if (_highContrast) {
      final Color? colour = result.color;
      if (colour == AppColors.textSecondary ||
          colour == AppColors.lightTextSecondary ||
          colour == const Color(0xFFC7C7C7) ||
          colour == const Color(0xFFC9C9C9)) {
        result = result.copyWith(
          color: _light ? AppColors.lightTextPrimary : const Color(0xFFF2F2F2),
        );
      } else if (colour == AppColors.textTertiary ||
          colour == AppColors.lightTextTertiary ||
          colour == const Color(0xFF9A9A9A)) {
        result = result.copyWith(
          color:
              _light ? AppColors.lightTextSecondary : const Color(0xFFD0D0D0),
        );
      }
    }
    if (_bold) {
      result = result.copyWith(fontWeight: _boldWeight(result.fontWeight));
    }
    return result;
  }

  AppText._();

  static TextStyle get largeTitle => _adapt(_largeTitle);

  static const TextStyle _largeTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.5,
  );

  static TextStyle get title => _adapt(_title);

  static const TextStyle _title = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.3,
  );

  /// CR-17 stat number, 24 sp `[DERIVED]` from the kit type scale.
  static TextStyle get statCount => _adapt(_statCount);

  static const TextStyle _statCount = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.3,
  );

  /// CR-17 stat label, 12 sp `[DERIVED]` from the kit type scale.
  static TextStyle get statLabel => _adapt(_statLabel);

  static const TextStyle _statLabel = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  /// Reference hero title, 28 sp / 700, centred over the artwork.
  static TextStyle get heroTitle => _adapt(_heroTitle);

  static const TextStyle _heroTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.14,
    letterSpacing: -0.4,
  );

  static TextStyle get heroMeta => _adapt(_heroMeta);

  static const TextStyle _heroMeta = TextStyle(
    color: Color(0xFFC9C9C9),
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 2.2,
  );

  static TextStyle get heroButton => _adapt(_heroButton);

  static const TextStyle _heroButton = TextStyle(
    color: Color(0xFF000000),
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: -0.2,
  );

  /// Rail header. Reverted to the kit title token after the Phase 2.2 audit.
  static TextStyle get railTitle => _adapt(_railTitle);

  static const TextStyle _railTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static TextStyle get seeAll => _adapt(_seeAll);

  static const TextStyle _seeAll = TextStyle(
    color: AppColors.accent,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static TextStyle get quickLabel => _adapt(_quickLabel);

  static const TextStyle _quickLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static TextStyle get continueTitle => _adapt(_continueTitle);

  static const TextStyle _continueTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle get continueSubtitle => _adapt(_continueSubtitle);

  static const TextStyle _continueSubtitle = TextStyle(
    color: Color(0xFFC7C7C7),
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.2,
  );

  static TextStyle get posterTitle => _adapt(_posterTitle);

  static const TextStyle _posterTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.1,
  );

  static TextStyle get dockLabel => _adapt(_dockLabel);

  static const TextStyle _dockLabel = TextStyle(
    color: Color(0xFF9A9A9A),
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.1,
  );

  static TextStyle get barTitle => _adapt(_barTitle);

  static const TextStyle _barTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get headline => _adapt(_headline);

  static const TextStyle _headline = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle get button => _adapt(_button);

  static const TextStyle _button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static TextStyle get body => _adapt(_body);

  static const TextStyle _body = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static TextStyle get caption => _adapt(_caption);

  static const TextStyle _caption = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// CR-26 Who's watching tagline, 14 sp / 400.
  static TextStyle get tagline => _adapt(_tagline);

  static const TextStyle _tagline = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  static TextStyle get overline => _adapt(_overline);

  static const TextStyle _overline = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  /// Switcher section label, 10.5 sp / 700. `[OBSERVED]` proportion, tokenised.
  static TextStyle get sectionOverline => _adapt(_sectionOverline);

  static const TextStyle _sectionOverline = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  /// Rating label inside a poster badge, 11 sp / 600.
  static TextStyle get ratingLabel => _adapt(_ratingLabel);

  /// Streaming provider tile label, 10 sp / 500.
  static TextStyle get tileCaption => _adapt(_tileCaption);

  static const TextStyle _tileCaption = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  static const TextStyle _ratingLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1,
  );

  /// Onboarding body copy, 16 sp / 400.
  static TextStyle get bodyLarge => _adapt(_bodyLarge);

  static const TextStyle _bodyLarge = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// Settings card title, 18 sp / 600. `[KIT] 04 §5.3`.
  static TextStyle get rowTitle => _adapt(_rowTitle);

  static const TextStyle _rowTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Settings card subtitle, 14 sp / 400. `[KIT] 04 §5.3` (14–15 sp).
  static TextStyle get rowSubtitle => _adapt(_rowSubtitle);

  static const TextStyle _rowSubtitle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Sheet and compact row label, 15 sp / 500. `[KIT] 04 §5.8` (15–16 sp).
  static TextStyle get rowLabel => _adapt(_rowLabel);

  static const TextStyle _rowLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// Rating badge text, 9 sp / 700, tracking 0.5. `[KIT] 04 §5.9`.
  static TextStyle get badge => _adapt(_badge);

  static const TextStyle _badge = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );

  /// Reader body, 17 sp. `[KIT] S35`.
  static TextStyle get readerBody => _adapt(_readerBody);

  static const TextStyle _readerBody = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );

  /// Search placeholder and chip label, 15 sp / 14 sp. `[KIT] S05`.
  static TextStyle get searchHint => _adapt(_searchHint);

  static const TextStyle _searchHint = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 15,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get chipLabel => _adapt(_chipLabel);

  static const TextStyle _chipLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  /// Phase 3 list rows, detail metadata and pills. All sizes copy the kit
  /// type scale; none is a measured screenshot value.
  static TextStyle get listTitle => _adapt(_listTitle);

  static const TextStyle _listTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  static TextStyle get listSubtitle => _adapt(_listSubtitle);

  static const TextStyle _listSubtitle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  static TextStyle get detailTitle => _adapt(_detailTitle);

  static const TextStyle _detailTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.12,
    letterSpacing: -0.4,
  );

  static TextStyle get detailMeta => _adapt(_detailMeta);

  static const TextStyle _detailMeta = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static TextStyle get tabLabel => _adapt(_tabLabel);

  static const TextStyle _tabLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle get pill => _adapt(_pill);

  static const TextStyle _pill = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: 0.2,
  );

  static TextStyle get readerChapter => _adapt(_readerChapter);

  static const TextStyle _readerChapter = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
  );

  static TextStyle get readerHeading => _adapt(_readerHeading);

  static const TextStyle _readerHeading = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );
}

class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 380);
  static const Duration drawer = Duration(milliseconds: 320);
  static const Duration splashHold = Duration(milliseconds: 1600);
  static const Duration brandLoader = Duration(milliseconds: 1100);

  /// Legacy name kept for callers that still pass the kit hold.
  static const Duration launchZoom = Duration(milliseconds: 1600);

  /// CR-25 totals. The system splash hands off to the first Flutter frame.
  static const Duration launchFull = Duration(milliseconds: 2600);
  static const Duration launchShort = Duration(milliseconds: 1400);
  static const Duration launchStatic = Duration(milliseconds: 1600);

  /// CR-25 impact window: 2-3 dp shake for 120 ms plus one haptic tick.
  static const Duration launchShake = Duration(milliseconds: 120);
  static const Duration backgroundCrossfade = Duration(milliseconds: 700);
  static const Duration heroRotation = Duration(seconds: 5);
  static const Duration heroArtworkZoom = Duration(seconds: 12);
  static const Duration skeletonPulse = Duration(milliseconds: 900);
  static const Duration searchDebounce = Duration(milliseconds: 400);
  static const Duration errorBanner = Duration(milliseconds: 4000);

  /// CR-17: live stat count-up `[DERIVED]` from the kit normal duration.
  static const Duration countUp = Duration(milliseconds: 600);

  /// CR-17: Profile-tab entrance stagger `[DERIVED]` from the kit normal
  /// duration; reduce motion skips it.
  static const Duration profileEntrance = Duration(milliseconds: 400);

  /// CR-21: My List card entrance `[DERIVED]` from the kit slow (380) plus
  /// press (120) durations; reduce motion skips it.
  static const Duration listEntrance = Duration(milliseconds: 500);

  /// CR-21: My List local skeleton gate, matching the existing LocalLoader
  /// 220 ms convention. Reduce motion removes the gate.
  static const Duration listSkeletonHold = Duration(milliseconds: 220);
}

/// Theme-aware semantic palette. Widgets read this instead of raw colours so
/// AMOLED and accent changes apply everywhere.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.danger,
    required this.success,
    required this.warning,
    this.isLight = false,
    this.shadow = AppColors.shadow,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color accent;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color divider;
  final Color danger;
  final Color success;
  final Color warning;
  final bool isLight;
  final Color shadow;

  static const AppPalette fallback = AppPalette(
    bg: AppColors.bg,
    surface: AppColors.surface,
    surface2: AppColors.surface2,
    accent: AppColors.accent,
    onAccent: AppColors.onAccent,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    divider: AppColors.divider,
    danger: AppColors.danger,
    success: AppColors.success,
    warning: AppColors.warning,
  );

  static AppPalette light({Color accent = AppColors.lightAccent}) {
    return AppPalette(
      bg: AppColors.lightBg,
      surface: AppColors.lightSurface,
      surface2: AppColors.lightSurface2,
      accent: accent,
      onAccent: AppColors.onAccent,
      textPrimary: AppColors.lightTextPrimary,
      textSecondary: AppColors.lightTextSecondary,
      textTertiary: AppColors.lightTextTertiary,
      divider: AppColors.lightDivider,
      danger: AppColors.danger,
      success: Color(0xFF137A4A),
      warning: Color(0xFF9A5B00),
      isLight: true,
      shadow: AppColors.lightShadow,
    );
  }

  static AppPalette dim({Color accent = AppColors.accent}) {
    return AppPalette(
      bg: AppColors.dimBg,
      surface: AppColors.dimSurface,
      surface2: AppColors.dimSurface2,
      accent: accent,
      onAccent: AppColors.onAccent,
      textPrimary: AppColors.textPrimary,
      textSecondary: AppColors.textSecondary,
      textTertiary: AppColors.textTertiary,
      divider: AppColors.divider,
      danger: AppColors.danger,
      success: AppColors.success,
      warning: AppColors.warning,
    );
  }

  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? fallback;
  }

  @override
  AppPalette copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? accent,
    Color? onAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? divider,
    Color? danger,
    Color? success,
    Color? warning,
    bool? isLight,
    Color? shadow,
  }) {
    return AppPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      divider: divider ?? this.divider,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      isLight: isLight ?? this.isLight,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) {
      return this;
    }
    return AppPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

/// CR-33 surface treatment. Glass keeps translucent panels, Flat removes
/// elevation, Elevated adds a soft shadow.
enum SurfaceStyle {
  glass('Glass'),
  flat('Flat'),
  elevated('Elevated');

  const SurfaceStyle(this.label);

  final String label;
}

/// CR-33 corner roundness. Multiplies the kit radii in the theme layer.
enum AppCornerStyle {
  sharp('Sharp', 0.35),
  standard('Default', 1),
  round('Round', 1.5),
  extraRound('Extra round', 2.1);

  const AppCornerStyle(this.label, this.scale);

  final String label;
  final double scale;
}

/// CR-33 card treatment inside a surface style.
enum CardStyle {
  flat('Flat'),
  elevated('Elevated'),
  outlined('Outlined');

  const CardStyle(this.label);

  final String label;
}

/// CR-33 text density, applied through Material visual density and the shared
/// page inset.
enum TextDensity {
  compact('Compact', -2),
  comfortable('Comfortable', 0),
  spacious('Spacious', 2);

  const TextDensity(this.label, this.visualDensity);

  final String label;
  final double visualDensity;
}

/// CR-33 accent source.
enum AccentMode {
  preset('Preset'),
  custom('Custom'),
  gradient('Gradient'),
  dynamic('Dynamic');

  const AccentMode(this.label);

  final String label;
}

/// CR-33 poster corner option. The existing Poster/Compact/Wide styles still
/// own the aspect ratio; this only changes the corner.
enum PosterCorner {
  sharp('Sharp', 0.3),
  standard('Default', 1),
  round('Round', 1.6),
  extraRound('Extra round', 2.2);

  const PosterCorner(this.label, this.scale);

  final String label;
  final double scale;
}

class AppTheme {
  AppTheme._();

  // Compatibility aliases used by the scaffold screens until they are
  // replaced in the Phase 1 settings milestone.
  static const Color accent = AppColors.accent;
  static const Color surface = AppColors.surface;
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textTertiary = AppColors.textTertiary;

  static ThemeData build({
    required bool light,
    bool dim = false,
    bool amoled = false,
    required Color accent,
    Color? accentSecond,
    bool gradientAccent = false,
    SurfaceStyle surfaceStyle = SurfaceStyle.glass,
    CardStyle cardStyle = CardStyle.flat,
    AppCornerStyle corners = AppCornerStyle.standard,
    PosterCorner posterCorner = PosterCorner.standard,
    TextDensity density = TextDensity.comfortable,
    double textScale = 1,
    String? fontFamily,
    double glassIntensity = 1,
    Color glassTint = const Color(0xFF101013),
    bool highContrast = false,
    bool boldText = false,
    bool largeTapTargets = false,
  }) {
    final Brightness brightness = light ? Brightness.light : Brightness.dark;
    AppText.applyBrightness(brightness);
    AppText.applyAccessibility(bold: boldText, highContrast: highContrast);
    AppPalette palette;
    if (light) {
      palette = AppPalette.light(accent: accent);
    } else if (dim) {
      palette = AppPalette.dim(accent: accent);
    } else {
      palette = AppPalette.fallback.copyWith(
        accent: accent,
        bg: amoled ? AppColors.bgAmoled : AppColors.bg,
        surface: amoled ? AppColors.surfaceAmoled : AppColors.surface,
        surface2: amoled ? AppColors.surface2Amoled : AppColors.surface2,
      );
    }
    if (highContrast) {
      palette = palette.copyWith(
        textSecondary:
            light ? AppColors.lightTextPrimary : const Color(0xFFF2F2F2),
        textTertiary:
            light ? AppColors.lightTextSecondary : const Color(0xFFD0D0D0),
        divider: light ? const Color(0x5517131F) : const Color(0x55FFFFFF),
      );
    }

    final double radius = corners.scale;
    final bool glass = surfaceStyle == SurfaceStyle.glass;
    final Color surface = glass
        ? palette.surface.withValues(alpha: light ? 0.86 : 0.78)
        : palette.surface;
    final Color surface2 = glass
        ? palette.surface2.withValues(alpha: light ? 0.9 : 0.82)
        : palette.surface2;
    final double cardElevation =
        surfaceStyle == SurfaceStyle.elevated || cardStyle == CardStyle.elevated
            ? 4
            : 0;
    final BorderSide cardBorder = BorderSide(
      color: cardStyle == CardStyle.outlined
          ? palette.divider
          : glass
              ? palette.textPrimary.withValues(alpha: light ? 0.06 : 0.08)
              : AppColors.transparent,
    );
    final RoundedRectangleBorder cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card * radius),
      side: cardBorder,
    );

    final ColorScheme scheme = light
        ? ColorScheme.light(
            primary: accent,
            onPrimary: AppColors.onAccent,
            secondary: accent,
            onSecondary: AppColors.onAccent,
            surface: surface,
            onSurface: palette.textPrimary,
            surfaceContainerHighest: surface2,
            error: palette.danger,
            onError: AppColors.onAccent,
            outline: palette.divider,
          )
        : ColorScheme.dark(
            primary: accent,
            onPrimary: AppColors.onAccent,
            secondary: accent,
            onSecondary: AppColors.onAccent,
            surface: surface,
            onSurface: palette.textPrimary,
            surfaceContainerHighest: surface2,
            error: palette.danger,
            onError: AppColors.textPrimary,
            outline: palette.divider,
          );

    final TextTheme textTheme = TextTheme(
      displayLarge: AppText.largeTitle,
      displayMedium: AppText.largeTitle,
      displaySmall: AppText.largeTitle,
      headlineLarge: AppText.title,
      headlineMedium: AppText.title,
      headlineSmall: AppText.title,
      titleLarge: AppText.barTitle,
      titleMedium: AppText.headline,
      titleSmall: AppText.headline,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.caption,
      labelLarge: AppText.button,
      labelMedium: AppText.overline,
      labelSmall: AppText.overline,
    ).apply(
      fontFamily: fontFamily,
      bodyColor: palette.textSecondary,
      displayColor: palette.textPrimary,
    );

    final TextTheme primaryTextTheme = textTheme.apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: palette.bg,
      canvasColor: palette.bg,
      colorScheme: scheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: largeTapTargets
          ? VisualDensity.comfortable
          : VisualDensity(
              horizontal: density.visualDensity,
              vertical: density.visualDensity,
            ),
      extensions: <ThemeExtension<dynamic>>[
        palette,
        AppShapes(
          radiusScale: radius,
          posterScale: posterCorner.scale,
          surfaceStyle: surfaceStyle,
          cardStyle: cardStyle,
          textScale: textScale,
          glassIntensity: glassIntensity,
          glassTint: glassTint,
          gradientAccent: gradientAccent,
          accentSecond: accentSecond,
        ),
      ],
      textTheme: textTheme,
      primaryTextTheme: primaryTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.appBarHeight,
        titleTextStyle: AppText.barTitle.copyWith(fontFamily: fontFamily),
        iconTheme: IconThemeData(color: palette.textPrimary, size: 24),
        actionsIconTheme: IconThemeData(color: palette.textPrimary, size: 24),
      ),
      iconTheme: IconThemeData(color: palette.textSecondary, size: 24),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: AppColors.transparent,
        elevation: cardElevation,
        shadowColor: palette.shadow,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: cardShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        elevation: cardElevation,
        shadowColor: palette.shadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog * radius),
        ),
        titleTextStyle: AppText.title.copyWith(fontFamily: fontFamily),
        contentTextStyle: AppText.body.copyWith(fontFamily: fontFamily),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        modalBackgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet * radius),
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        width: AppSizes.drawerWidth,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            right: Radius.circular(AppRadius.sheet * radius),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface2,
        contentTextStyle: AppText.body.copyWith(
          color: palette.textPrimary,
          fontFamily: fontFamily,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small * radius),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface2,
        hintStyle: AppText.body.copyWith(
          color: palette.textTertiary,
          fontFamily: fontFamily,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field * radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field * radius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field * radius),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.onAccent
              : palette.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          return states.contains(WidgetState.selected) ? accent : surface2;
        }),
        trackOutlineColor: WidgetStatePropertyAll<Color>(palette.divider),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: surface2,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.16),
        trackHeight: 4,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent.withValues(alpha: 0.13),
        secondarySelectedColor: accent.withValues(alpha: 0.13),
        side: BorderSide(color: palette.divider),
        shape: const StadiumBorder(),
        labelStyle: AppText.body.copyWith(
          color: palette.textPrimary,
          fontSize: 14,
          fontFamily: fontFamily,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x1,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.textSecondary,
        textColor: palette.textPrimary,
        minVerticalPadding: largeTapTargets ? 14 : 4,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll<Size>(
            Size.square(largeTapTargets ? 56 : 48),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: Size(0, largeTapTargets ? 56 : AppSpacing.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button * radius),
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: Size(0, largeTapTargets ? 56 : AppSpacing.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
          side: BorderSide(color: palette.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button * radius),
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: Size(
            largeTapTargets ? 56 : AppSpacing.minTapTarget,
            largeTapTargets ? 56 : AppSpacing.minTapTarget,
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      splashFactory: InkRipple.splashFactory,
    );
  }

  /// Compatibility entry point used by the test harness and older call sites.
  static ThemeData dark({
    Color accent = AppColors.accent,
    bool amoled = false,
    String? fontFamily,
  }) {
    return build(
      light: false,
      amoled: amoled,
      accent: accent,
      fontFamily: fontFamily,
    );
  }
}

/// CR-33 shape/effect tokens carried in the theme so widgets never hard-code
/// appearance values.
@immutable
class AppShapes extends ThemeExtension<AppShapes> {
  const AppShapes({
    required this.radiusScale,
    required this.posterScale,
    required this.surfaceStyle,
    required this.cardStyle,
    required this.textScale,
    required this.glassIntensity,
    required this.gradientAccent,
    this.glassTint = const Color(0xFF101013),
    this.accentSecond,
  });

  final double radiusScale;
  final double posterScale;
  final SurfaceStyle surfaceStyle;
  final CardStyle cardStyle;
  final double textScale;
  final double glassIntensity;
  final bool gradientAccent;
  final Color glassTint;
  final Color? accentSecond;

  /// Applies the accent gradient when enabled, otherwise the solid accent.
  BoxDecoration accentDecoration({
    required Color accent,
    BorderRadius? borderRadius,
    Border? border,
    List<BoxShadow>? boxShadow,
  }) {
    final Color? second = accentSecond;
    return BoxDecoration(
      color: gradientAccent && second != null ? null : accent,
      gradient: gradientAccent && second != null
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[accent, second],
            )
          : null,
      borderRadius: borderRadius,
      border: border,
      boxShadow: boxShadow,
    );
  }

  static const AppShapes fallback = AppShapes(
    radiusScale: 1,
    posterScale: 1,
    surfaceStyle: SurfaceStyle.glass,
    cardStyle: CardStyle.flat,
    textScale: 1,
    glassIntensity: 1,
    gradientAccent: false,
  );

  static AppShapes of(BuildContext context) =>
      Theme.of(context).extension<AppShapes>() ?? fallback;

  double radius(double base) => base * radiusScale;

  @override
  AppShapes copyWith({
    double? radiusScale,
    double? posterScale,
    SurfaceStyle? surfaceStyle,
    CardStyle? cardStyle,
    double? textScale,
    double? glassIntensity,
    bool? gradientAccent,
    Color? glassTint,
    Color? accentSecond,
  }) {
    return AppShapes(
      radiusScale: radiusScale ?? this.radiusScale,
      posterScale: posterScale ?? this.posterScale,
      surfaceStyle: surfaceStyle ?? this.surfaceStyle,
      cardStyle: cardStyle ?? this.cardStyle,
      textScale: textScale ?? this.textScale,
      glassIntensity: glassIntensity ?? this.glassIntensity,
      gradientAccent: gradientAccent ?? this.gradientAccent,
      glassTint: glassTint ?? this.glassTint,
      accentSecond: accentSecond ?? this.accentSecond,
    );
  }

  @override
  AppShapes lerp(covariant AppShapes? other, double t) {
    if (other == null) return this;
    return AppShapes(
      radiusScale: radiusScale + (other.radiusScale - radiusScale) * t,
      posterScale: posterScale + (other.posterScale - posterScale) * t,
      surfaceStyle: t < 0.5 ? surfaceStyle : other.surfaceStyle,
      cardStyle: t < 0.5 ? cardStyle : other.cardStyle,
      textScale: textScale + (other.textScale - textScale) * t,
      glassIntensity:
          glassIntensity + (other.glassIntensity - glassIntensity) * t,
      gradientAccent: t < 0.5 ? gradientAccent : other.gradientAccent,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      accentSecond: Color.lerp(accentSecond, other.accentSecond, t),
    );
  }
}
