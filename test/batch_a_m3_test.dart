import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/profiles/profile_home_screen.dart';
import 'package:movexa/features/settings/appearance_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

/// CR-31: the Profile tab lifts the avatar, name, bio and stats by 5 % of the
/// screen height while the banner keeps its geometry.
void main() {
  test('the CR-31 lift stays inside the requested 4-6 % band', () {
    expect(AppSizes.profileTabLiftFraction, greaterThanOrEqualTo(0.04));
    expect(AppSizes.profileTabLiftFraction, lessThanOrEqualTo(0.06));
    // CR-53 moves the identity block up a little more (3-5 %).
    expect(AppSizes.profileTabExtraLiftFraction, greaterThanOrEqualTo(0.03));
    expect(AppSizes.profileTabExtraLiftFraction, lessThanOrEqualTo(0.05));
  });

  testWidgets('profile identity lifts 5 % + CR-53 extra and banner never moves',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setProfileName('Nova');
    settings.setProfileBio('Local profile');
    await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
    await tester.pumpAndSettle();

    final Finder banner = find.byKey(const ValueKey<String>('profile-banner'));
    final Finder avatar = find.byKey(const ValueKey<String>('profile-avatar'));
    final Finder name = find.byKey(const ValueKey<String>('profile-name'));
    final Finder stat =
        find.byKey(const ValueKey<String>('profile-stat-myList'));

    double gapBetweenNameAndStats() =>
        tester.getTopLeft(stat).dy - tester.getTopLeft(name).dy;

    final double firstGap = gapBetweenNameAndStats();

    for (final Size size in <Size>[
      const Size(390, 844),
      const Size(360, 640),
    ]) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
      await tester.pumpAndSettle();

      final double bannerHeight = size.height * 0.44;
      final double lift = size.height *
          (AppSizes.profileTabLiftFraction +
              AppSizes.profileTabExtraLiftFraction);
      final double avatarSize = AppSizes.profileHeaderAvatar;

      final Rect bannerRect = tester.getRect(banner);
      final Rect avatarRect = tester.getRect(avatar);
      final Rect nameRect = tester.getRect(name);

      // Banner: top -24, height 44 % + 24. Nothing in CR-31 changes these.
      expect(bannerRect.top, closeTo(-24, 0.01));
      expect(bannerRect.height, closeTo(bannerHeight + 24, 0.01));

      // Avatar and name move up by exactly the lift; the old avatar top was
      // bannerHeight - avatar * 0.55 and the old name top added the container
      // plus the x3 padding.
      final double oldAvatarTop = bannerHeight - avatarSize * 0.55;
      final double oldNameTop =
          bannerHeight + avatarSize * 0.55 + AppSpacing.x3;
      expect(avatarRect.top, closeTo(oldAvatarTop - lift, 0.01));
      expect(nameRect.top, closeTo(oldNameTop - lift, 0.01));

      // CR-53 moves the avatar further into the banner, so it no longer sits
      // on the banner edge. It must stay inside the fade tail, clear of the
      // visible picture (the gradient is solid bg over the last ~10 %).
      expect(avatarRect.bottom, lessThanOrEqualTo(bannerRect.bottom + 0.01));
      expect(
        avatarRect.bottom,
        greaterThan(bannerRect.top + bannerRect.height * 0.88),
      );

      // No text starts on top of the banner picture. CR-53 may place the name
      // over the last, fully opaque tail of the fade (the final 5 %), never
      // over the visible picture.
      expect(
        nameRect.top,
        greaterThan(bannerRect.top + bannerRect.height * 0.95),
      );

      // The stats block rides with the identity block: the internal gap is
      // unchanged between resolutions.
      expect(gapBetweenNameAndStats(), closeTo(firstGap, 0.5));
    }
  });

  test('CR-33 keeps the kit presets and offers at least 24 named accents', () {
    expect(AppAccents.options.length, greaterThanOrEqualTo(24));
    expect(
      AppAccents.options
          .map((AccentOption option) => option.name)
          .toSet()
          .length,
      AppAccents.options.length,
    );
    // The eight kit accents stay first and the default stays Violet.
    expect(AppAccents.options[0].name, 'Coral');
    expect(AppAccents.options[7].name, 'Crimson');
    expect(AppAccents.options[AppAccents.defaultIndex].name, 'Violet');
  });

  test('CR-33 theme modes produce complete light, dim and AMOLED palettes', () {
    double contrast(Color a, Color b) {
      final double first = a.computeLuminance();
      final double second = b.computeLuminance();
      final double high = first > second ? first : second;
      final double low = first > second ? second : first;
      return (high + 0.05) / (low + 0.05);
    }

    final ThemeData light = AppTheme.build(
      light: true,
      accent: AppColors.lightAccent,
    );
    final AppPalette lightPalette = light.extension<AppPalette>()!;
    expect(lightPalette.isLight, isTrue);
    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, AppColors.lightBg);
    expect(
      contrast(lightPalette.textPrimary, lightPalette.bg),
      greaterThanOrEqualTo(7),
    );
    expect(
      contrast(lightPalette.textSecondary, lightPalette.bg),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(lightPalette.textTertiary, lightPalette.bg),
      greaterThanOrEqualTo(3),
    );
    expect(
      contrast(AppColors.lightAccent, AppColors.lightSurface),
      greaterThanOrEqualTo(4.5),
    );

    // AppText swaps the kit whites for the light text tokens.
    expect(AppText.body.color, AppColors.lightTextSecondary);
    expect(AppText.title.color, AppColors.lightTextPrimary);

    final ThemeData dark =
        AppTheme.build(light: false, accent: AppColors.accent);
    expect(dark.extension<AppPalette>()!.isLight, isFalse);
    expect(AppText.title.color, AppColors.textPrimary);

    final ThemeData amoled = AppTheme.build(
      light: false,
      amoled: true,
      accent: AppColors.accent,
    );
    expect(amoled.extension<AppPalette>()!.bg, AppColors.bgAmoled);
    expect(amoled.extension<AppPalette>()!.surface, AppColors.surfaceAmoled);

    final ThemeData dim = AppTheme.build(
      light: false,
      dim: true,
      accent: AppColors.accent,
    );
    expect(dim.extension<AppPalette>()!.bg, AppColors.dimBg);
    expect(dim.extension<AppPalette>()!.surface, AppColors.dimSurface);
  });

  test('CR-33 custom, gradient, shape and glass values persist and reset',
      () async {
    final AppSettingsController settings = await testSettings();
    settings.setProfileName('Nova');
    settings.setThemeMode(AppThemeMode.light);
    settings.setAccentMode(AccentMode.custom);
    settings.setCustomAccent(const Color(0xFF123456));
    settings.setGradientAccent(const Color(0xFFABCDEF));
    settings.setAccentMode(AccentMode.gradient);
    settings.setSurfaceStyle(SurfaceStyle.elevated);
    settings.setCardStyle(CardStyle.outlined);
    settings.setCornerStyle(AppCornerStyle.round);
    settings.setPosterCorner(PosterCorner.extraRound);
    settings.setTextDensity(TextDensity.spacious);
    settings.setTextScale(1.15);
    settings.setGlassTint(const Color(0xFF123456));
    settings.setBadgeAccent(false);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettingsController restored = AppSettingsController(prefs);
    expect(restored.themeMode, AppThemeMode.light);
    expect(restored.accentMode, AccentMode.gradient);
    expect(restored.customAccentColor, const Color(0xFF123456));
    expect(restored.gradientAccentColor, const Color(0xFFABCDEF));
    expect(restored.accent, const Color(0xFF123456));
    expect(restored.accentSecond, const Color(0xFFABCDEF));
    expect(restored.surfaceStyle, SurfaceStyle.elevated);
    expect(restored.cardStyle, CardStyle.outlined);
    expect(restored.cornerStyle, AppCornerStyle.round);
    expect(restored.posterCorner, PosterCorner.extraRound);
    expect(restored.textDensity, TextDensity.spacious);
    expect(restored.textScale, 1.15);
    expect(restored.glassTintColor, const Color(0xFF123456));
    expect(restored.badgeAccent, isFalse);

    final ThemeData theme = AppTheme.build(
      light: true,
      accent: restored.accent,
      accentSecond: restored.accentSecond,
      gradientAccent: restored.gradientAccent,
      surfaceStyle: restored.surfaceStyle,
      cardStyle: restored.cardStyle,
      corners: restored.cornerStyle,
      posterCorner: restored.posterCorner,
      density: restored.textDensity,
      textScale: restored.textScale,
      glassIntensity: restored.glassIntensity,
      glassTint: restored.glassTintColor,
    );
    final AppShapes shapes = theme.extension<AppShapes>()!;
    expect(shapes.radiusScale, AppCornerStyle.round.scale);
    expect(shapes.posterScale, PosterCorner.extraRound.scale);
    expect(shapes.glassTint, const Color(0xFF123456));
    expect(
        shapes.accentDecoration(accent: restored.accent).gradient, isNotNull);

    restored.resetAppearance();
    expect(restored.themeMode, AppThemeMode.dark);
    expect(restored.accentMode, AccentMode.preset);
    expect(restored.accentIndex, AppAccents.defaultIndex);
    expect(restored.surfaceStyle, SurfaceStyle.glass);
    expect(restored.cardStyle, CardStyle.flat);
    expect(restored.cornerStyle, AppCornerStyle.standard);
    expect(restored.posterCorner, PosterCorner.standard);
    expect(restored.textDensity, TextDensity.comfortable);
    expect(restored.textScale, 1);
    expect(restored.badgeAccent, isTrue);
    // Resetting appearance never touches profile or library data.
    expect(restored.profileName, 'Nova');
  });

  test('CR-32 animation levels are Off, Subtle, Normal and Expressive',
      () async {
    expect(
      AppAnimationStyle.values.map((AppAnimationStyle style) => style.label),
      <String>['Off', 'Subtle', 'Normal', 'Expressive'],
    );
    final AppSettingsController settings = await testSettings(
      <String, Object>{'theme_prefs.animationStyle': 'standard'},
    );
    // Pre-Batch-A `standard` migrates to Normal.
    expect(settings.animationStyle, AppAnimationStyle.normal);
    settings.setAnimationStyle(AppAnimationStyle.expressive);
    expect(settings.motionScale, greaterThan(1));
    settings.setAnimationStyle(AppAnimationStyle.off);
    expect(settings.motionDisabled, isTrue);
    expect(settings.motionScale, 0);
  });

  testWidgets('CR-33 Appearance preview follows the theme controls',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const AppearanceScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('appearance-live-preview')),
      findsOneWidget,
    );

    final Finder light = find.descendant(
      of: find.byKey(const ValueKey<String>('appearance-theme-mode')),
      matching: find.text('Light'),
    );
    await tester.ensureVisible(light);
    await tester.tap(light);
    await tester.pumpAndSettle();
    expect(settings.themeMode, AppThemeMode.light);

    final Finder accentMode = find.byKey(
      const ValueKey<String>('appearance-accent-mode'),
    );
    await tester.ensureVisible(accentMode);
    final Finder custom = find.descendant(
      of: accentMode,
      matching: find.text('Custom'),
    );
    await tester.tap(custom);
    await tester.pumpAndSettle();
    expect(settings.accentMode, AccentMode.custom);
    expect(
      find.byKey(const ValueKey<String>('appearance-custom-accent')),
      findsOneWidget,
    );
  });
}
