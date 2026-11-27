import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

/// S46 — player controls editor.
///
/// P2-D10: play/pause, seek and back are always present; subtitles and audio
/// are optional; quality lives in overflow; Cast is absent.
class PlayerControlsScreen extends StatelessWidget {
  const PlayerControlsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Player controls',
      onReset: settings.resetPlayerControls,
      resetMessage:
          'Subtitles and audio return to visible. The fixed controls never '
          'change.',
      children: <Widget>[
        const InfoBanner(
          message: 'Play/pause, seek and back are always present. Subtitles '
              'and audio appear only when the source provides tracks. Quality '
              'stays in the overflow menu and Cast is not part of v1.',
        ),
        const SettingsSectionLabel('Always on'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.play_arrow_rounded,
              title: 'Play / pause',
              subtitle: 'Primary transport control',
              trailing: _LockedBadge(),
            ),
            SettingsTile(
              icon: Icons.linear_scale_rounded,
              title: 'Seek bar',
              subtitle: 'Scrub through the current episode',
              trailing: _LockedBadge(),
            ),
            SettingsTile(
              icon: Icons.arrow_back_rounded,
              title: 'Back',
              subtitle: 'Leave the player and keep progress',
              trailing: _LockedBadge(),
            ),
          ],
        ),
        const SettingsSectionLabel('Optional'),
        SettingsCard(
          children: <Widget>[
            SwitchListTile(
              key: const ValueKey<String>('control-subtitles'),
              value: settings.showSubtitlesControl,
              onChanged: settings.setShowSubtitlesControl,
              title: Text('Subtitles', style: AppText.rowTitle),
              subtitle: Text(
                'Show the track picker when subtitles exist',
                style: AppText.rowSubtitle,
              ),
              secondary: Icon(
                Icons.subtitles_outlined,
                color: palette.textSecondary,
              ),
            ),
            Divider(height: 1, color: palette.divider),
            SwitchListTile(
              key: const ValueKey<String>('control-audio'),
              value: settings.showAudioControl,
              onChanged: settings.setShowAudioControl,
              title: Text('Audio', style: AppText.rowTitle),
              subtitle: Text(
                'Show the audio-track picker when tracks exist',
                style: AppText.rowSubtitle,
              ),
              secondary: Icon(
                Icons.audiotrack_outlined,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Overflow'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.high_quality_outlined,
              title: 'Quality',
              subtitle: 'Manual quality selection lives in the overflow menu',
            ),
            SettingsTile(
              icon: Icons.speed_rounded,
              title: 'Speed',
              subtitle: 'Playback rate lives in the overflow menu',
            ),
            SettingsTile(
              icon: Icons.timer_outlined,
              title: 'Sleep timer',
              subtitle: 'Lives in the overflow menu',
            ),
          ],
        ),
      ],
    );
  }
}

class _LockedBadge extends StatelessWidget {
  const _LockedBadge();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.divider),
      ),
      child: Text(
        'Always on',
        style: AppText.caption.copyWith(color: palette.textSecondary),
      ),
    );
  }
}
