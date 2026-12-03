import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

/// S46 — player controls editor (CR-43).
///
/// Only rows that the local player consumes are shown. Play/pause, seek and
/// back are fixed; the subtitle button can be hidden. Audio-track selection,
/// quality, a sleep timer and Cast are absent because a user-picked local file
/// and this build cannot provide them.
class PlayerControlsScreen extends StatelessWidget {
  const PlayerControlsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      key: const ValueKey<String>('settings-page-Player controls'),
      title: 'Player controls',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'Play/pause, seek and back are always present. Subtitles '
                'come from a local file you choose; this build has no '
                'alternate audio tracks, quality ladder, sleep timer or Cast.',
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
                subtitle: 'Scrub through the current file',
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
              SettingsSwitchTile(
                key: const ValueKey<String>('control-subtitles'),
                icon: Icons.subtitles_outlined,
                title: 'Subtitle button',
                subtitle: 'Show the button that loads an .srt or .vtt file',
                value: settings.showSubtitlesControl,
                onChanged: settings.setShowSubtitlesControl,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(
            'Audio tracks, quality and a sleep timer are not stored as dead '
            'switches. They wait for a playback engine that can expose them.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          SettingsResetButton(
            onReset: settings.resetPlayerControls,
            message: 'The subtitle button returns to visible.',
          ),
        ],
      ),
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
