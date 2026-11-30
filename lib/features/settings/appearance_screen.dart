import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'companion_artwork_screen.dart';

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
    final String? previewFont =
        settings.fontFamily == 'System' ? null : settings.fontFamily;

    return SettingsPage(
      title: 'Appearance',
      onReset: settings.resetAppearance,
      resetMessage:
          'Theme, accent, font, motion, glass and background rotation return '
          'to their defaults. Companion and artwork choices are unchanged.',
      children: <Widget>[
        _AppearancePreview(settings: settings),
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
                    'System follows the device; only the dark palette exists '
                    'in v1. AMOLED uses pure black backgrounds.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  SettingsSegmented<AppThemeMode>(
                    options: const <SettingsSegmentedOption<AppThemeMode>>[
                      SettingsSegmentedOption<AppThemeMode>(
                        AppThemeMode.system,
                        'System',
                      ),
                      SettingsSegmentedOption<AppThemeMode>(
                        AppThemeMode.dark,
                        'Dark',
                      ),
                      SettingsSegmentedOption<AppThemeMode>(
                        AppThemeMode.amoled,
                        'AMOLED',
                      ),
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
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpacing.x4,
                    runSpacing: AppSpacing.x4,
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
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'Coral is the MOVEXA default. Violet is only one of the '
                    'available choices.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Font'),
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
          message: 'Fonts are bundled with the app. Remote font download is '
              'disabled and no font is fetched at runtime.',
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
                    'Auto keeps the visual effects. On halves the dock blur and '
                    'turns off parallax, shimmer and the profile Ken Burns '
                    'drift; Off keeps the full effects.',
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
        const InfoBanner(
          message: 'English only in v1. The layout is localization-ready, but '
              'no language picker or font download is offered.',
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.x2),
          child: Text(
            'Preview',
            style: AppText.overline.copyWith(color: palette.accent),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x5),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'MOVEXA',
                style: AppText.largeTitle.copyWith(
                  fontFamily: previewFont,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'Your gateway to endless fantasies.',
                style: AppText.body.copyWith(fontFamily: previewFont),
              ),
              const SizedBox(height: AppSpacing.x4),
              Wrap(
                spacing: AppSpacing.x3,
                runSpacing: AppSpacing.x2,
                children: <Widget>[
                  FilledButton(
                    onPressed: () {},
                    child: Text(
                      'Primary action',
                      style: AppText.button.copyWith(fontFamily: previewFont),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {},
                    child: Text(
                      'Secondary',
                      style: AppText.button.copyWith(fontFamily: previewFont),
                    ),
                  ),
                ],
              ),
            ],
          ),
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

class _AppearancePreview extends StatelessWidget {
  const _AppearancePreview({required this.settings});

  final AppSettingsController settings;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.accent.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              color: palette.onAccent,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${AppAccents.options[settings.accentIndex].name} · '
                  '${settings.amoled ? 'AMOLED' : 'Dark'}',
                  style: AppText.rowLabel,
                ),
                const SizedBox(height: 2),
                Text(
                  '${settings.fontFamily} · '
                  '${settings.reduceMotion ? 'Reduced motion' : 'Motion on'}',
                  style: AppText.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
