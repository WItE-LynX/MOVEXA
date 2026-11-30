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

  /// CR-13 glass slider. Keeps the kit hue and blur, and scales only the tint
  /// alpha around the CR-07 value. 1.0 is the default 0xB3 tint.
  static Color glassTint(double intensity) {
    final double alpha = (0xB3 / 255 * intensity).clamp(0.40, 0.88);
    return const Color(0xFF101013).withValues(alpha: alpha);
  }

  /// CR-20 dock/hamburger glass. The 1.0 value is about 31% tint, inside the
  /// requested 25–35% band. `0` is the Off fallback: a tinted surface with no
  /// blur, handled by [AppColors.dockGlassBlur].
  static Color dockGlassTint(double intensity) {
    if (intensity <= 0) {
      return const Color(0xFF101013).withValues(alpha: 0.30);
    }
    final double alpha = 0.22 + (intensity.clamp(0, 1.4) / 1.4) * 0.13;
    return const Color(0xFF101013).withValues(alpha: alpha);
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

  // Reader preview surfaces. Reader UI arrives in a later phase.
  static const Color readerDarkBg = Color(0xFF0B0B0F);
  static const Color readerSepiaBg = Color(0xFFF4ECD8);
  static const Color readerLightBg = Color(0xFFF7F7FA);
  static const Color readerSepiaText = Color(0xFF3A2E1F);
  static const Color readerLightText = Color(0xFF1B1B1F);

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

  static const List<AccentOption> options = <AccentOption>[
    AccentOption('Coral', Color(0xFFFF4D57)),
    AccentOption('Blue', Color(0xFF4D8DFF)),
    AccentOption('Violet', Color(0xFF9B6DFF)),
    AccentOption('Emerald', Color(0xFF32D583)),
    AccentOption('Amber', Color(0xFFFFB020)),
    AccentOption('Rose', Color(0xFFFF5FA2)),
    AccentOption('Cyan', Color(0xFF3DD6D0)),
    AccentOption('Crimson', Color(0xFFF04438)),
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

  /// CR-13 subtle horizontal hero parallax on page swipes. [DERIVED] from the
  /// kit's 8 dp motion step; small enough to read as depth, not a slide.
  static const double heroParallax = 24;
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
  static const double heroHeightFraction = 0.5;
  static const double heroArtworkZoom = 1.12;
  static const double heroDotsHeight = 36;
  static const double heroTitleMaxWidth = 312;
  static const double heroButtonHeight = 38;
  static const double heroButtonMinWidth = 123;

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
  AppText._();

  static const TextStyle largeTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.5,
  );

  static const TextStyle title = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.3,
  );

  /// CR-17 stat number, 24 sp `[DERIVED]` from the kit type scale.
  static const TextStyle statCount = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.3,
  );

  /// CR-17 stat label, 12 sp `[DERIVED]` from the kit type scale.
  static const TextStyle statLabel = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  /// Reference hero title, 28 sp / 700, centred over the artwork.
  static const TextStyle heroTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.14,
    letterSpacing: -0.4,
  );

  static const TextStyle heroMeta = TextStyle(
    color: Color(0xFFC9C9C9),
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 2.2,
  );

  static const TextStyle heroButton = TextStyle(
    color: Color(0xFF000000),
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: -0.2,
  );

  /// Rail header. Reverted to the kit title token after the Phase 2.2 audit.
  static const TextStyle railTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static const TextStyle seeAll = TextStyle(
    color: AppColors.accent,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static const TextStyle quickLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static const TextStyle continueTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle continueSubtitle = TextStyle(
    color: Color(0xFFC7C7C7),
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.2,
  );

  static const TextStyle posterTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.1,
  );

  static const TextStyle dockLabel = TextStyle(
    color: Color(0xFF9A9A9A),
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.1,
  );

  static const TextStyle barTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle headline = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static const TextStyle overline = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  /// Switcher section label, 10.5 sp / 700. `[OBSERVED]` proportion, tokenised.
  static const TextStyle sectionOverline = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  /// Rating label inside a poster badge, 11 sp / 600.
  static const TextStyle ratingLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1,
  );

  /// Onboarding body copy, 16 sp / 400.
  static const TextStyle bodyLarge = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// Settings card title, 18 sp / 600. `[KIT] 04 §5.3`.
  static const TextStyle rowTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Settings card subtitle, 14 sp / 400. `[KIT] 04 §5.3` (14–15 sp).
  static const TextStyle rowSubtitle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Sheet and compact row label, 15 sp / 500. `[KIT] 04 §5.8` (15–16 sp).
  static const TextStyle rowLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// Rating badge text, 9 sp / 700, tracking 0.5. `[KIT] 04 §5.9`.
  static const TextStyle badge = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );

  /// Reader body, 17 sp. `[KIT] S35`.
  static const TextStyle readerBody = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );

  /// Search placeholder and chip label, 15 sp / 14 sp. `[KIT] S05`.
  static const TextStyle searchHint = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 15,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle chipLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  /// Phase 3 list rows, detail metadata and pills. All sizes copy the kit
  /// type scale; none is a measured screenshot value.
  static const TextStyle listTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  static const TextStyle listSubtitle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  static const TextStyle detailTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.12,
    letterSpacing: -0.4,
  );

  static const TextStyle detailMeta = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static const TextStyle tabLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle pill = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: 0.2,
  );

  static const TextStyle readerChapter = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
  );

  static const TextStyle readerHeading = TextStyle(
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
  static const Duration skeletonPulse = Duration(milliseconds: 900);
  static const Duration searchDebounce = Duration(milliseconds: 250);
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
    );
  }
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

  static ThemeData dark({
    Color accent = AppColors.accent,
    bool amoled = false,
    String? fontFamily,
  }) {
    final Color background = amoled ? AppColors.bgAmoled : AppColors.bg;
    final Color surface = amoled ? AppColors.surfaceAmoled : AppColors.surface;
    final Color surface2 =
        amoled ? AppColors.surface2Amoled : AppColors.surface2;

    final ColorScheme scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: AppColors.onAccent,
      secondary: accent,
      onSecondary: AppColors.onAccent,
      surface: surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: surface2,
      error: AppColors.danger,
      onError: AppColors.textPrimary,
      outline: AppColors.divider,
    );

    final TextTheme textTheme = const TextTheme(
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
      bodyColor: AppColors.textSecondary,
      displayColor: AppColors.textPrimary,
    );

    final TextTheme primaryTextTheme = textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[
        AppPalette(
          bg: background,
          surface: surface,
          surface2: surface2,
          accent: accent,
          onAccent: AppColors.onAccent,
          textPrimary: AppColors.textPrimary,
          textSecondary: AppColors.textSecondary,
          textTertiary: AppColors.textTertiary,
          divider: AppColors.divider,
          danger: AppColors.danger,
          success: AppColors.success,
          warning: AppColors.warning,
        ),
      ],
      textTheme: textTheme,
      primaryTextTheme: primaryTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.appBarHeight,
        titleTextStyle: AppText.barTitle.copyWith(fontFamily: fontFamily),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: 24,
        ),
        actionsIconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: 24,
        ),
      ),
      iconTheme: const IconThemeData(
        color: AppColors.textSecondary,
        size: 24,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        titleTextStyle: AppText.title.copyWith(fontFamily: fontFamily),
        contentTextStyle: AppText.body.copyWith(fontFamily: fontFamily),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        modalBackgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: surface,
        surfaceTintColor: AppColors.transparent,
        width: AppSizes.drawerWidth,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            right: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface2,
        contentTextStyle: AppText.body.copyWith(
          color: AppColors.textPrimary,
          fontFamily: fontFamily,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface2,
        hintStyle: AppText.body.copyWith(
          color: AppColors.textTertiary,
          fontFamily: fontFamily,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.onAccent
              : AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          return states.contains(WidgetState.selected) ? accent : surface2;
        }),
        trackOutlineColor: WidgetStatePropertyAll<Color>(
          AppColors.divider,
        ),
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
        side: const BorderSide(color: AppColors.divider),
        shape: const StadiumBorder(),
        labelStyle: AppText.body.copyWith(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontFamily: fontFamily,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x1,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: const Size(0, AppSpacing.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, AppSpacing.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
          side: const BorderSide(color: AppColors.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size(
            AppSpacing.minTapTarget,
            AppSpacing.minTapTarget,
          ),
          textStyle: AppText.button.copyWith(fontFamily: fontFamily),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      splashFactory: InkRipple.splashFactory,
    );
  }
}
