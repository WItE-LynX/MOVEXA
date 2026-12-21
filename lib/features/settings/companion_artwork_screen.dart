import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import '../companions/data/companion_catalogue.dart';
import '../companions/data/companion_library.dart';
import '../companions/data/companion_models.dart';
import '../senpai/senpai_screen.dart';

/// S85 - companion, its behaviour, and decorative artwork.
///
/// CR-42 puts every companion control here instead of scattering preferences
/// through Appearance. The gallery itself is S88; this page only previews the
/// active companion, summons/dismisses it, and owns the presentation settings.
class CompanionArtworkScreen extends StatelessWidget {
  const CompanionArtworkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        settings,
        CompanionCatalogue.instance,
      ]),
      builder: (BuildContext context, Widget? _) {
        final CompanionLibrary library = CompanionLibrary(settings: settings);
        final CompanionSeed active = library.activeCompanion;
        return SettingsPage(
          title: 'Companion and artwork',
          onReset: () {
            library.resetPreferences();
            settings.resetCompanionArtwork();
          },
          resetMessage:
              'Companion returns on with Sassy, medium size, normal '
              'speed, Home and browsing, wander and 30 fps. Special effects '
              'return on and decorative artwork returns off.',
          children: <Widget>[
            const InfoBanner(
              message: 'Sassy, Xeia and LynX are included. Sassy is the '
                  'default and opens the gallery first. You can add your own '
                  'companion ZIP from the gallery. All art stays on the '
                  'device.',
            ),
            const SettingsSectionLabel('Companion', icon: Icons.auto_awesome),
            SettingsCard(
              children: <Widget>[
                SettingsSwitchTile(
                  key: const ValueKey<String>('companion-toggle'),
                  icon: Icons.auto_awesome_outlined,
                  title: 'Companion presence',
                  subtitle: 'Show the roaming companion over the app',
                  value: settings.companionEnabled,
                  onChanged: settings.setCompanionEnabled,
                ),
                SettingsTile(
                  key: const ValueKey<String>('companion-gallery-row'),
                  icon: Icons.grid_view_rounded,
                  title: 'Companion gallery',
                  subtitle:
                      '${library.companions.length} companions \u00b7 all included',
                  onTap: () => AppNavigator.pushScreen(
                    context,
                    const SenpaiScreen(),
                  ),
                ),
              ],
            ),
            _CompanionPreview(
              seed: active,
              visible: settings.companionEnabled,
              onToggle: () =>
                  settings.setCompanionEnabled(!settings.companionEnabled),
              onOpenGallery: () => AppNavigator.pushScreen(
                context,
                const SenpaiScreen(),
              ),
            ),
            const SettingsSectionLabel(
              'Size & movement',
              icon: Icons.open_with_rounded,
            ),
            SettingsCard(
              children: <Widget>[
                _SegmentedRow<CompanionSize>(
                  key: const ValueKey<String>('companion-size'),
                  icon: Icons.straighten_rounded,
                  title: 'Size',
                  subtitle: '96 px on phones, 120 px on desktop, before scale',
                  options: <SettingsSegmentedOption<CompanionSize>>[
                    for (final CompanionSize size in CompanionSize.values)
                      SettingsSegmentedOption<CompanionSize>(size, size.label),
                  ],
                  value: library.size,
                  onChanged: library.setSize,
                ),
                _SegmentedRow<CompanionSpeed>(
                  key: const ValueKey<String>('companion-speed'),
                  icon: Icons.speed_rounded,
                  title: 'Speed',
                  subtitle: 'Walk and animation pace',
                  options: <SettingsSegmentedOption<CompanionSpeed>>[
                    for (final CompanionSpeed speed in CompanionSpeed.values)
                      SettingsSegmentedOption<CompanionSpeed>(
                        speed,
                        speed.label,
                      ),
                  ],
                  value: library.speed,
                  onChanged: library.setSpeed,
                ),
                SettingsSwitchTile(
                  key: const ValueKey<String>('companion-roam'),
                  icon: Icons.explore_outlined,
                  title: 'Roam anywhere',
                  subtitle: 'Leave the floor and wander the whole page',
                  value: library.roamAnywhere,
                  onChanged: library.setRoamAnywhere,
                ),
                SettingsSwitchTile(
                  key: const ValueKey<String>('companion-reactions'),
                  icon: Icons.touch_app_outlined,
                  title: 'Touch reactions',
                  subtitle:
                      'Tap, double-tap and drag responses; hold for poses',
                  value: library.reactions,
                  onChanged: library.setReactions,
                ),
                SettingsSwitchTile(
                  key: const ValueKey<String>('companion-effects'),
                  icon: Icons.auto_awesome_outlined,
                  title: 'Special effects',
                  subtitle: 'Hearts, sparkles, notes and sleep Zs; off in '
                      'Performance mode and reduced motion',
                  value: library.effects,
                  onChanged: library.setEffects,
                ),
              ],
            ),
            const SettingsSectionLabel(
              'When it appears',
              icon: Icons.layers_outlined,
            ),
            SettingsCard(
              children: <Widget>[
                SettingsChoiceList<CompanionShowScope>(
                  key: const ValueKey<String>('companion-scope'),
                  options: <SettingsChoiceOption<CompanionShowScope>>[
                    SettingsChoiceOption<CompanionShowScope>(
                      value: CompanionShowScope.home,
                      title: 'Home only',
                      subtitle: 'The main Home tab',
                      icon: Icons.home_outlined,
                    ),
                    SettingsChoiceOption<CompanionShowScope>(
                      value: CompanionShowScope.mainTabs,
                      title: 'Home and browsing',
                      subtitle: 'Home, My List, Sources and Profile',
                      icon: Icons.tab_outlined,
                    ),
                    SettingsChoiceOption<CompanionShowScope>(
                      value: CompanionShowScope.allScreens,
                      title: 'Every screen',
                      subtitle: 'Except players, readers and launch surfaces',
                      icon: Icons.select_all_rounded,
                    ),
                  ],
                  value: library.scope,
                  onChanged: library.setScope,
                ),
                _SegmentedRow<CompanionIdleBehaviour>(
                  key: const ValueKey<String>('companion-idle'),
                  icon: Icons.bedtime_outlined,
                  title: 'Idle behaviour',
                  subtitle: 'What happens after a quiet minute',
                  options: <SettingsSegmentedOption<CompanionIdleBehaviour>>[
                    for (final CompanionIdleBehaviour idle
                        in CompanionIdleBehaviour.values)
                      SettingsSegmentedOption<CompanionIdleBehaviour>(
                        idle,
                        idle.label.split(' ').first,
                      ),
                  ],
                  value: library.idleBehaviour,
                  onChanged: library.setIdleBehaviour,
                ),
                _SegmentedRow<int>(
                  key: const ValueKey<String>('companion-fps'),
                  icon: Icons.battery_saver_outlined,
                  title: 'Frame rate cap',
                  subtitle: 'Lower saves battery; one ticker is always used',
                  options: const <SettingsSegmentedOption<int>>[
                    SettingsSegmentedOption<int>(30, '30 fps'),
                    SettingsSegmentedOption<int>(12, '12 fps'),
                  ],
                  value: library.frameRateCap,
                  onChanged: library.setFrameRateCap,
                ),
              ],
            ),
            const SettingsSectionLabel(
              'Decorative artwork',
              icon: Icons.wallpaper_rounded,
            ),
            SettingsCard(
              children: <Widget>[
                SettingsSwitchTile(
                  key: const ValueKey<String>('artwork-toggle'),
                  icon: Icons.wallpaper_rounded,
                  title: 'Decorative artwork',
                  subtitle: 'Optional background art on Home',
                  value: settings.decorativeArtwork,
                  onChanged: settings.setDecorativeArtwork,
                ),
              ],
            ),
            _ArtworkPreview(enabled: settings.decorativeArtwork),
            InfoBanner(
              message: settings.reduceMotion
                  ? 'Reduced motion is on. The companion stays visible but '
                      'holds a still pose. Performance mode also pauses it.'
                  : 'Reduced motion and Performance mode pause roaming while '
                      'keeping the chosen companion visible. Change them in '
                      'Appearance or Accessibility.',
            ),
            Text(
              'The decorative artwork set is not approved. No placeholder '
              'image is shipped as if it were final brand art.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        );
      },
    );
  }
}

class _CompanionPreview extends StatelessWidget {
  const _CompanionPreview({
    required this.seed,
    required this.visible,
    required this.onToggle,
    required this.onOpenGallery,
  });

  final CompanionSeed seed;
  final bool visible;
  final VoidCallback onToggle;
  final VoidCallback onOpenGallery;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      key: const ValueKey<String>('companion-preview'),
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            seed.accentColor.withValues(alpha: 0.22),
            palette.surface,
          ],
        ),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              SizedBox(
                width: 84,
                height: 84,
                child: Opacity(
                  opacity: visible ? 1 : 0.42,
                  child: Image(
                    image: seed.previewImage(decodePx: 252),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    semanticLabel: seed.name,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? stack,
                    ) {
                      return Icon(
                        Icons.auto_awesome_rounded,
                        size: 44,
                        color: seed.accentColor,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(seed.name, style: AppText.rowTitle),
                    if (seed.source.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        seed.source,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.x2),
                    Wrap(
                      spacing: AppSpacing.x2,
                      runSpacing: AppSpacing.x1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.x2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            seed.isDefault
                                ? 'Default'
                                : seed.isImported
                                    ? 'Imported'
                                    : 'Included',
                            style: AppText.caption.copyWith(
                              color: palette.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        Text(
                          visible ? 'Roaming now' : 'Dismissed',
                          style: AppText.caption.copyWith(
                            color: visible
                                ? palette.textSecondary
                                : palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.tonal(
                  key: const ValueKey<String>('companion-preview-toggle'),
                  onPressed: onToggle,
                  child: Text(visible ? 'Dismiss' : 'Summon'),
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey<String>('companion-open-gallery'),
                  onPressed: onOpenGallery,
                  child: const Text('Gallery'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentedRow<T> extends StatelessWidget {
  const _SegmentedRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<SettingsSegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x5,
        AppSpacing.x3,
        AppSpacing.x5,
        AppSpacing.x3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Icon(icon, size: 19, color: palette.accent),
              ),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: AppText.rowTitle),
                    Text(subtitle, style: AppText.rowSubtitle),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          SettingsSegmented<T>(
            options: options,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ArtworkPreview extends StatelessWidget {
  const _ArtworkPreview({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      height: AppSizes.profileTile,
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: <Widget>[
          for (int index = 0; index < 3; index++) ...<Widget>[
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: enabled
                      ? palette.accent.withValues(
                          alpha: AppOpacity.accentSoft,
                        )
                      : palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  border: Border.all(color: palette.divider),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.image_outlined,
                  color: enabled ? palette.accent : palette.textTertiary,
                ),
              ),
            ),
            if (index < 2) const SizedBox(width: AppSpacing.x2),
          ],
        ],
      ),
    );
  }
}
