import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

/// S85 — companion and decorative artwork.
class CompanionArtworkScreen extends StatelessWidget {
  const CompanionArtworkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Companion and artwork',
      onReset: settings.resetCompanionArtwork,
      resetMessage:
          'Companion returns on and decorative artwork returns off. No '
          'character or artwork set is downloaded.',
      children: <Widget>[
        const InfoBanner(
          message: 'These switches are independent. The companion is on by '
              'default; decorative artwork is off by default. No companion '
              'data leaves the device.',
        ),
        const SettingsSectionLabel('Companion'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              key: const ValueKey<String>('companion-toggle'),
              icon: Icons.auto_awesome_outlined,
              title: 'Companion presence',
              subtitle: 'Stored on, but not drawn until its size and anchor '
                  'are approved',
              value: settings.companionEnabled,
              onChanged: settings.setCompanionEnabled,
            ),
          ],
        ),
        _PlaceholderPreview(
          title: 'Companion preview',
          message: 'Character art is pending Q-06. The placement is not '
              'guessed in this build.',
          icon: Icons.auto_awesome_rounded,
          enabled: settings.companionEnabled,
        ),
        const SettingsSectionLabel('Decorative artwork'),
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
              ? 'Reduced motion is on. The chosen visibility is kept, but the '
                  'presentation stays static.'
              : 'Reduced motion overrides animation while preserving the '
                  'chosen visibility. Change it in Appearance or Accessibility.',
        ),
        Text(
          'The artwork set is not approved. No placeholder image is shipped as '
          'if it were final brand art.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _PlaceholderPreview extends StatelessWidget {
  const _PlaceholderPreview({
    required this.title,
    required this.message,
    required this.icon,
    required this.enabled,
  });

  final String title;
  final String message;
  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: AppSizes.profileAvatar,
            height: AppSizes.profileAvatar,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: enabled
                  ? palette.accent.withValues(alpha: AppOpacity.accentSoft)
                  : palette.surface2,
              border: Border.all(color: palette.divider),
            ),
            child: Icon(
              icon,
              color: enabled ? palette.accent : palette.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppText.rowTitle),
                const SizedBox(height: AppSpacing.x1),
                Text(message, style: AppText.rowSubtitle),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  enabled ? 'Visibility on · static placeholder' : 'Visibility off',
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
              ],
            ),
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
