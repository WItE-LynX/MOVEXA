import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'player_controls_screen.dart';

/// S86 — accessibility preferences and status.
class AccessibilityScreen extends StatelessWidget {
  const AccessibilityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final double scale = textScaler.scale(16) / 16;
    final bool accessibleNavigation =
        MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    return SettingsPage(
      title: 'Accessibility',
      onReset: settings.resetAccessibility,
      resetMessage: 'Reduced motion returns to the platform default (off).',
      children: <Widget>[
        const InfoBanner(
          message: 'MOVEXA is validated for accessibility before launch. '
              'Controls expose semantic labels and the layout follows platform '
              'text scaling.',
        ),
        const SettingsSectionLabel('Motion'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              key: const ValueKey<String>('accessibility-reduced-motion'),
              icon: Icons.motion_photos_off_outlined,
              title: 'Reduce motion',
              subtitle: 'Stops decorative motion and keeps functional feedback',
              value: settings.reduceMotion,
              onChanged: settings.setReduceMotion,
            ),
          ],
        ),
        const SettingsSectionLabel('Text scaling'),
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
              Row(
                children: <Widget>[
                  Icon(
                    Icons.format_size_rounded,
                    color: palette.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Text(
                      'Platform scale',
                      style: AppText.rowTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Text(
                    '${scale.toStringAsFixed(2)}×',
                    style: AppText.caption.copyWith(color: palette.accent),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                'This sample follows the device text scale. No in-app scale '
                'slider is offered in v1.',
                style: AppText.body,
              ),
              const SizedBox(height: AppSpacing.x3),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.x3),
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  'Sample title · Sample body text',
                  style: AppText.headline,
                ),
              ),
            ],
          ),
        ),
        const SettingsSectionLabel('Contrast and focus'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.contrast_rounded,
              title: 'High contrast',
              subtitle: 'The dark palette meets the contrast baseline; a '
                  'separate high-contrast theme is not offered in v1',
            ),
            SettingsTile(
              icon: Icons.touch_app_outlined,
              title: 'Touch targets',
              subtitle: 'Controls keep the 48 dp minimum target',
            ),
          ],
        ),
        const SettingsSectionLabel('Screen reader'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              icon: Icons.record_voice_over_outlined,
              title: 'Accessible navigation',
              subtitle: accessibleNavigation
                  ? 'On · the platform screen reader is active'
                  : 'Off · semantic labels are always present',
              trailing: StatusPill(
                label: accessibleNavigation ? 'On' : 'Platform',
                configured: accessibleNavigation,
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Captions'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              icon: Icons.subtitles_outlined,
              title: 'Subtitle and caption defaults',
              subtitle: 'Open the player controls editor',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PlayerControlsScreen(),
                ),
              ),
            ),
          ],
        ),
        Text(
          'The final accessibility checklist is deferred. Player and reader '
          'validation happens in their own phases.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
