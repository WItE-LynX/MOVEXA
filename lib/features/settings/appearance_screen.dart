import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'companion_artwork_screen.dart';

/// S41 — Appearance (CR-33).
///
/// Every value is persisted in [AppSettingsController] and resolved in the
/// theme layer. The live preview at the top uses the real palette, radius and
/// accent tokens, so changes are visible before leaving the page.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  static const List<String> _fonts = <String>[
    'System',
    'Inter',
    'Nunito',
    'Noto Sans',
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);

    return SettingsPage(
      title: 'Appearance',
      onReset: settings.resetAppearance,
      resetMessage:
          'Theme, accent, surface, corners, typography, motion, glass and '
          'background rotation return to their defaults. Companion and artwork '
          'choices are unchanged.',
      children: <Widget>[
        _LivePreview(settings: settings),
        const SettingsSectionLabel('Theme'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Background', style: AppText.headline),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'System follows the device. Light is a complete light '
                    'palette; AMOLED uses pure black; Dim keeps white text on '
                    'low-luminance grey.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  SettingsSegmented<AppThemeMode>(
                    key: const ValueKey<String>('appearance-theme-mode'),
                    options: <SettingsSegmentedOption<AppThemeMode>>[
                      for (final AppThemeMode mode in AppThemeMode.values)
                        SettingsSegmentedOption<AppThemeMode>(mode, mode.label),
                    ],
                    value: settings.themeMode,
                    onChanged: settings.setThemeMode,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Accent colour'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x4,
                AppSpacing.x4,
                AppSpacing.x3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SettingsSegmented<AccentMode>(
                    key: const ValueKey<String>('appearance-accent-mode'),
                    options: <SettingsSegmentedOption<AccentMode>>[
                      for (final AccentMode mode in AccentMode.values)
                        SettingsSegmentedOption<AccentMode>(mode, mode.label),
                    ],
                    value: settings.accentMode,
                    onChanged: settings.setAccentMode,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  if (settings.accentMode == AccentMode.preset)
                    Wrap(
                      spacing: AppSpacing.x3,
                      runSpacing: AppSpacing.x3,
                      children: <Widget>[
                        for (int index = 0;
                            index < AppAccents.options.length;
                            index++)
                          _AccentSwatch(
                            option: AppAccents.options[index],
                            selected: settings.accentIndex == index,
                            onTap: () => settings.setAccentIndex(index),
                          ),
                      ],
                    ),
                  if (settings.accentMode == AccentMode.custom)
                    _ColourPicker(
                      key: const ValueKey<String>('appearance-custom-accent'),
                      value: settings.customAccentColor,
                      onChanged: settings.setCustomAccent,
                    ),
                  if (settings.accentMode == AccentMode.gradient) ...<Widget>[
                    Text(
                      'Gradient start',
                      style: AppText.rowLabel,
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    _ColourPicker(
                      key: const ValueKey<String>('appearance-gradient-start'),
                      value: settings.customAccentColor,
                      onChanged: settings.setCustomAccent,
                    ),
                    const SizedBox(height: AppSpacing.x4),
                    Text('Gradient end', style: AppText.rowLabel),
                    const SizedBox(height: AppSpacing.x2),
                    _ColourPicker(
                      key: const ValueKey<String>('appearance-gradient-end'),
                      value: settings.gradientAccentColor,
                      onChanged: settings.setGradientAccent,
                    ),
                    const SizedBox(height: AppSpacing.x3),
                    Container(
                      height: 18,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        gradient: LinearGradient(
                          colors: <Color>[
                            settings.customAccentColor,
                            settings.gradientAccentColor,
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (settings.accentMode == AccentMode.dynamic)
                    Text(
                      'Dynamic colour reads the Android 12+ wallpaper. The '
                      'optional dynamic_color package is not bundled in this '
                      'offline build, so the custom accent is used as the '
                      'graceful fallback. Your choice is stored.',
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Surface & shape'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Surface style', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<SurfaceStyle>(
                    key: const ValueKey<String>('appearance-surface-style'),
                    options: <SettingsSegmentedOption<SurfaceStyle>>[
                      for (final SurfaceStyle style in SurfaceStyle.values)
                        SettingsSegmentedOption<SurfaceStyle>(
                          style,
                          style.label,
                        ),
                    ],
                    value: settings.surfaceStyle,
                    onChanged: settings.setSurfaceStyle,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text('Card style', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<CardStyle>(
                    key: const ValueKey<String>('appearance-card-style'),
                    options: <SettingsSegmentedOption<CardStyle>>[
                      for (final CardStyle style in CardStyle.values)
                        SettingsSegmentedOption<CardStyle>(style, style.label),
                    ],
                    value: settings.cardStyle,
                    onChanged: settings.setCardStyle,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text('Corner roundness', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<AppCornerStyle>(
                    key: const ValueKey<String>('appearance-corners'),
                    options: <SettingsSegmentedOption<AppCornerStyle>>[
                      for (final AppCornerStyle style in AppCornerStyle.values)
                        SettingsSegmentedOption<AppCornerStyle>(
                          style,
                          style.label,
                        ),
                    ],
                    value: settings.cornerStyle,
                    onChanged: settings.setCornerStyle,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text('Poster corner', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'The existing Poster, Compact and Wide styles keep their '
                    'aspect ratios.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<PosterCorner>(
                    key: const ValueKey<String>('appearance-poster-corner'),
                    options: <SettingsSegmentedOption<PosterCorner>>[
                      for (final PosterCorner corner in PosterCorner.values)
                        SettingsSegmentedOption<PosterCorner>(
                          corner,
                          corner.label,
                        ),
                    ],
                    value: settings.posterCorner,
                    onChanged: settings.setPosterCorner,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Typography'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x4,
                AppSpacing.x5,
                AppSpacing.x2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('Text scale', style: AppText.rowTitle),
                      ),
                      Text(
                        '${(settings.textScale * 100).round()}%',
                        style: AppText.rowSubtitle.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    key: const ValueKey<String>('appearance-text-scale'),
                    value: settings.textScale,
                    min: 0.85,
                    max: 1.3,
                    divisions: 9,
                    label: '${(settings.textScale * 100).round()}%',
                    onChanged: settings.setTextScale,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text('Density', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<TextDensity>(
                    key: const ValueKey<String>('appearance-text-density'),
                    options: <SettingsSegmentedOption<TextDensity>>[
                      for (final TextDensity density in TextDensity.values)
                        SettingsSegmentedOption<TextDensity>(
                          density,
                          density.label,
                        ),
                    ],
                    value: settings.textDensity,
                    onChanged: settings.setTextDensity,
                  ),
                ],
              ),
            ),
          ],
        ),
        SettingsCard(
          children: <Widget>[
            SettingsChoiceList<String>(
              options: <SettingsChoiceOption<String>>[
                for (final String font in _fonts)
                  SettingsChoiceOption<String>(
                    value: font,
                    title: font == 'System' ? 'System default' : font,
                    subtitle: font == 'System'
                        ? 'Uses the platform font'
                        : 'Bundled font · no download',
                  ),
              ],
              value: settings.fontFamily,
              onChanged: settings.setFontFamily,
            ),
          ],
        ),
        InfoBanner(
          message: 'Only bundled open-licence fonts are listed: Inter, Nunito '
              'and Noto Sans. No font is fetched at runtime. Supply another '
              'open-licence font file to add it to this list.',
        ),
        const SettingsSectionLabel('Badges'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-badge-accent'),
              icon: Icons.new_releases_outlined,
              title: 'Accent badges',
              subtitle: 'Draw rating stars and language outlines in the accent '
                  'colour instead of the kit amber/white',
              value: settings.badgeAccent,
              onChanged: settings.setBadgeAccent,
            ),
          ],
        ),
        const SettingsSectionLabel('Glass'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x4,
                AppSpacing.x5,
                AppSpacing.x2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('Glass intensity', style: AppText.rowTitle),
                      ),
                      Text(
                        settings.glassIntensity <= 0
                            ? 'Off'
                            : '${(settings.glassIntensity * 100).round()}%',
                        style: AppText.rowSubtitle.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Controls the dock and hamburger glass. Set it to Off for a '
                    'tinted surface without blur; lower values show more of the '
                    'artwork.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  Slider(
                    key: const ValueKey<String>('appearance-glass-intensity'),
                    value: settings.glassIntensity,
                    min: 0,
                    max: 1.4,
                    divisions: 7,
                    label: settings.glassIntensity <= 0
                        ? 'Off'
                        : '${(settings.glassIntensity * 100).round()}%',
                    onChanged: settings.setGlassIntensity,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text('Glass tint', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  Wrap(
                    spacing: AppSpacing.x3,
                    runSpacing: AppSpacing.x3,
                    children: <Widget>[
                      for (final (String, Color) tint
                          in AppColors.glassTintPresets)
                        _GlassTintSwatch(
                          name: tint.$1,
                          color: tint.$2,
                          selected: settings.glassTintColor.toARGB32() ==
                              tint.$2.toARGB32(),
                          onTap: () => settings.setGlassTint(tint.$2),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Motion'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-reduce-motion'),
              icon: Icons.motion_photos_off_outlined,
              title: 'Reduce motion',
              subtitle: 'Stops the Home hero auto-rotation and shortens '
                  'animations',
              value: settings.reduceMotion,
              onChanged: settings.setReduceMotion,
            ),
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-collapse-dock'),
              icon: Icons.vertical_align_bottom_rounded,
              title: 'Collapse dock while scrolling',
              subtitle: 'Scrolling down tucks the pill into the round button; '
                  'scrolling up brings it back',
              value: settings.collapseDockOnScroll,
              onChanged: settings.setCollapseDockOnScroll,
            ),
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-profile-dance'),
              icon: Icons.directions_run_rounded,
              title: 'Profile dance animation',
              subtitle: 'The 20-second character loop below the profile stats. '
                  'Off hides it; Reduce motion keeps a still frame.',
              value: settings.profileDanceEnabled,
              onChanged: settings.setProfileDanceEnabled,
            ),
            Padding(
              key: const ValueKey<String>('appearance-launch-animation'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x3,
                AppSpacing.x5,
                AppSpacing.x4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Launch animation', style: AppText.rowTitle),
                  const SizedBox(height: 2),
                  Text(
                    'Full runs the two-stroke fuse and zoom in 2.2–2.8 s. '
                    'Short keeps the fuse and zoom. Off shows the static X.',
                    style: AppText.rowSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  SettingsSegmented<LaunchAnimationMode>(
                    options: <SettingsSegmentedOption<LaunchAnimationMode>>[
                      for (final LaunchAnimationMode mode
                          in LaunchAnimationMode.values)
                        SettingsSegmentedOption<LaunchAnimationMode>(
                          mode,
                          mode.label,
                        ),
                    ],
                    value: settings.launchAnimationMode,
                    onChanged: settings.setLaunchAnimationMode,
                  ),
                ],
              ),
            ),
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-haptics'),
              icon: Icons.vibration_rounded,
              title: 'Haptic feedback',
              subtitle: 'A light tap on the dock, menu and primary actions',
              value: settings.hapticsEnabled,
              onChanged: settings.setHapticsEnabled,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x2,
                AppSpacing.x5,
                AppSpacing.x4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Animation style', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Subtle shortens decorative motion. Off disables it. The '
                    'system reduce-motion setting always wins.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  SettingsSegmented<AppAnimationStyle>(
                    key: const ValueKey<String>('appearance-animation-style'),
                    options: <SettingsSegmentedOption<AppAnimationStyle>>[
                      for (final AppAnimationStyle style
                          in AppAnimationStyle.values)
                        SettingsSegmentedOption<AppAnimationStyle>(
                          style,
                          style.label,
                        ),
                    ],
                    value: settings.animationStyle,
                    onChanged: settings.setAnimationStyle,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Performance'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Performance mode', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Auto watches real frame timing: two janky windows or a '
                    'low-RAM device switch to the reduced mode, and six calm '
                    'windows restore the full effects. On removes the dock '
                    'blur and turns off parallax, shimmer and the profile Ken '
                    'Burns drift; Off keeps the full effects.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  SettingsSegmented<PerformanceMode>(
                    key: const ValueKey<String>('appearance-performance-mode'),
                    options: <SettingsSegmentedOption<PerformanceMode>>[
                      for (final PerformanceMode mode in PerformanceMode.values)
                        SettingsSegmentedOption<PerformanceMode>(
                          mode,
                          mode.label,
                        ),
                    ],
                    value: settings.performanceMode,
                    onChanged: settings.setPerformanceMode,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Who’s watching'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-rotating-background'),
              icon: Icons.photo_library_outlined,
              title: 'Rotating background',
              subtitle: 'Crossfades the supplied pictures behind the profiles',
              value: settings.rotatingBackground,
              onChanged: settings.setRotatingBackground,
            ),
            SettingsSwitchTile(
              key: const ValueKey<String>('appearance-ken-burns'),
              icon: Icons.zoom_out_map_outlined,
              title: 'Gentle zoom',
              subtitle: 'Slow Ken Burns drift on the profile background',
              value: settings.kenBurns,
              onChanged: settings.setKenBurns,
            ),
          ],
        ),
        const SettingsSectionLabel('Companion & artwork'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              icon: Icons.auto_awesome_outlined,
              title: 'Companion and artwork',
              subtitle:
                  'Companion ${settings.companionEnabled ? 'on' : 'off'} · '
                  'Artwork ${settings.decorativeArtwork ? 'on' : 'off'}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CompanionArtworkScreen(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AccentOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.name} accent',
      child: Tooltip(
        message: option.name,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: AppSpacing.minTapTarget,
            height: AppSpacing.minTapTarget,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: option.color,
              border: Border.all(
                color: selected ? palette.textPrimary : AppColors.transparent,
                width: 3,
              ),
            ),
            child: selected
                ? Icon(
                    Icons.check_rounded,
                    color: palette.onAccent,
                    size: 22,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _GlassTintSwatch extends StatelessWidget {
  const _GlassTintSwatch({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name glass tint',
      child: Tooltip(
        message: name,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(
                color: selected ? palette.accent : palette.divider,
                width: selected ? 3 : 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// HSV + hex picker with live preview. No package is used.
class _ColourPicker extends StatefulWidget {
  const _ColourPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Color value;
  final ValueChanged<Color> onChanged;

  @override
  State<_ColourPicker> createState() => _ColourPickerState();
}

class _ColourPickerState extends State<_ColourPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.value);
  late final TextEditingController _hex = TextEditingController(
    text: _hexOf(widget.value),
  );

  static String _hexOf(Color color) {
    final int argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  void didUpdateWidget(covariant _ColourPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value.toARGB32() != widget.value.toARGB32()) {
      _hsv = HSVColor.fromColor(widget.value);
      _hex.text = _hexOf(widget.value);
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _apply(HSVColor hsv) {
    setState(() => _hsv = hsv);
    final Color color = hsv.toColor();
    _hex.text = _hexOf(color);
    widget.onChanged(color);
  }

  void _applyHex(String raw) {
    final String cleaned = raw.replaceAll('#', '').trim();
    if (cleaned.length != 6) return;
    final int? parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return;
    final Color color = Color.fromARGB(
      255,
      (parsed >> 16) & 0xFF,
      (parsed >> 8) & 0xFF,
      parsed & 0xFF,
    );
    setState(() => _hsv = HSVColor.fromColor(color));
    widget.onChanged(color);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _hsv.toColor(),
                borderRadius: BorderRadius.circular(AppRadius.small),
                border: Border.all(color: palette.divider),
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: TextField(
                key: const ValueKey<String>('appearance-hex-field'),
                controller: _hex,
                decoration: const InputDecoration(
                  labelText: 'Hex colour',
                  hintText: '#9B6DFF',
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                onSubmitted: _applyHex,
                onChanged: _applyHex,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        _ChannelSlider(
          label: 'Hue',
          value: _hsv.hue,
          max: 360,
          activeColor: HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
          onChanged: (double value) => _apply(_hsv.withHue(value)),
        ),
        _ChannelSlider(
          label: 'Saturation',
          value: _hsv.saturation,
          max: 1,
          activeColor: _hsv.toColor(),
          onChanged: (double value) => _apply(_hsv.withSaturation(value)),
        ),
        _ChannelSlider(
          label: 'Brightness',
          value: _hsv.value,
          max: 1,
          activeColor: _hsv.toColor(),
          onChanged: (double value) => _apply(_hsv.withValue(value)),
        ),
      ],
    );
  }
}

class _ChannelSlider extends StatelessWidget {
  const _ChannelSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: activeColor,
              thumbColor: activeColor,
            ),
            child: Slider(
              value: value,
              min: 0,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// Live preview card. Uses the current theme extension values so surface,
/// radius, accent and typography changes show immediately.
class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.settings});

  final AppSettingsController settings;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final Color accent = settings.accent;
    final Color second = settings.accentSecond ?? accent;
    final String? previewFont =
        settings.fontFamily == 'System' ? null : settings.fontFamily;

    return Container(
      key: const ValueKey<String>('appearance-live-preview'),
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(
          AppRadius.card * shapes.radiusScale,
        ),
        border: Border.all(color: accent.withValues(alpha: 0.42)),
        boxShadow: shapes.surfaceStyle == SurfaceStyle.elevated
            ? <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[accent, second],
                  ),
                  borderRadius: BorderRadius.circular(
                    AppRadius.small * shapes.radiusScale,
                  ),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.onAccent,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${settings.accentLabel} · ${settings.themeMode.label}',
                      style: AppText.rowLabel.copyWith(fontFamily: previewFont),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${settings.surfaceStyle.label} surface · '
                      '${settings.cornerStyle.label} corners · '
                      '${(settings.textScale * 100).round()}% text',
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                        fontFamily: previewFont,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      AppRadius.card * shapes.radiusScale,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        palette.surface2,
                        accent.withValues(alpha: 0.35),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Aa',
                      style: AppText.title.copyWith(
                        fontFamily: previewFont,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Column(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 18,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(
                        AppRadius.pill,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Container(
                    width: 44,
                    height: 18,
                    decoration: BoxDecoration(
                      color: palette.surface2,
                      borderRadius: BorderRadius.circular(
                        AppRadius.pill,
                      ),
                      border: Border.all(color: palette.divider),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
