import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

/// S41 — Video player settings (CR-34).
///
/// The native player is not part of this batch, so every value is stored,
/// previewed and covered by settings tests, and marked “wired later” in the
/// report. Nothing here claims a player behaviour that does not exist.
class PlayerSettingsScreen extends StatelessWidget {
  const PlayerSettingsScreen({super.key});

  static const List<String> _resetKeys = <String>[
    'player.orientation',
    'player.lock',
    'player.gestures',
    'player.seekStep',
    'player.defaultSpeed',
    'player.speedList',
    'player.skipIntro',
    'player.skipIntroSeconds',
    'player.skipOutro',
    'player.skipOutroSeconds',
    'player.autoplayNext',
    'player.resumePrompt',
    'player.subtitleSize',
    'player.subtitleColour',
    'player.subtitleOutline',
    'player.subtitleBackground',
    'player.subtitlePosition',
    'player.subtitleDelay',
    'player.audioLanguage',
    'player.subtitleLanguage',
    'player.aspect',
    'player.controlsHide',
    'player.showClock',
    'player.showBattery',
    'player.showRemaining',
    'player.keepScreenOn',
    'player.pictureInPicture',
    'player.backgroundPlay',
    'player.quality',
    'player.dataSaver',
    'player.brightnessSensitivity',
    'player.volumeSensitivity',
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    String pref(String key, String fallback) =>
        settings.getPref<String>(key, fallback);
    bool flag(String key, bool fallback) =>
        settings.getPref<bool>(key, fallback);

    return AppPageScaffold(
      title: 'Video player',
      body: ListView(
        key: const ValueKey<String>('player-settings-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'The native player arrives in a later phase. These values '
                'are stored now and marked “wired later”; nothing here claims '
                'playback behaviour that does not exist.',
          ),
          const SettingsSectionLabel('Playback'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'player-orientation',
                title: 'Orientation',
                subtitle: 'How the player rotates',
                options: const <String>[
                  'Auto',
                  'Portrait',
                  'Landscape',
                  'System'
                ],
                value: pref('player.orientation', 'Auto'),
                onChanged: (String value) =>
                    settings.setPrefString('player.orientation', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-lock'),
                icon: Icons.lock_outline_rounded,
                title: 'Lock controls',
                subtitle: 'Show a lock button over the player',
                value: flag('player.lock', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.lock', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-gestures'),
                icon: Icons.swipe_rounded,
                title: 'Gesture controls',
                subtitle: 'Swipe for brightness, volume and seek',
                value: flag('player.gestures', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.gestures', value),
              ),
              _SegmentedPref(
                keyName: 'player-seek-step',
                title: 'Double-tap seek',
                subtitle: 'Jump distance on each side',
                options: const <String>['5 s', '10 s', '15 s', '30 s'],
                value: pref('player.seekStep', '10 s'),
                onChanged: (String value) =>
                    settings.setPrefString('player.seekStep', value),
              ),
              _SegmentedPref(
                keyName: 'player-speed',
                title: 'Default speed',
                subtitle: 'Applied when playback starts',
                options: const <String>[
                  '0.5×',
                  '0.75×',
                  '1×',
                  '1.25×',
                  '1.5×',
                  '2×',
                ],
                value: pref('player.defaultSpeed', '1×'),
                onChanged: (String value) =>
                    settings.setPrefString('player.defaultSpeed', value),
              ),
              _SegmentedPref(
                keyName: 'player-speed-list',
                title: 'Speed list',
                subtitle: 'Choices offered by the speed button',
                options: const <String>['Standard', 'Extended'],
                value: pref('player.speedList', 'Standard'),
                onChanged: (String value) =>
                    settings.setPrefString('player.speedList', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-skip-intro'),
                icon: Icons.skip_next_rounded,
                title: 'Skip intro button',
                subtitle: 'Show a skip button while the intro plays',
                value: flag('player.skipIntro', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.skipIntro', value),
              ),
              _SegmentedPref(
                keyName: 'player-skip-intro-seconds',
                title: 'Intro length',
                subtitle: 'How long the skip button stays',
                options: const <String>['60 s', '90 s', '120 s'],
                value: pref('player.skipIntroSeconds', '90 s'),
                onChanged: (String value) =>
                    settings.setPrefString('player.skipIntroSeconds', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-skip-outro'),
                icon: Icons.skip_previous_rounded,
                title: 'Skip outro button',
                subtitle: 'Offer the next episode near the credits',
                value: flag('player.skipOutro', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.skipOutro', value),
              ),
              _SegmentedPref(
                keyName: 'player-skip-outro-seconds',
                title: 'Outro length',
                subtitle: 'How early the outro button appears',
                options: const <String>['30 s', '60 s', '90 s'],
                value: pref('player.skipOutroSeconds', '60 s'),
                onChanged: (String value) =>
                    settings.setPrefString('player.skipOutroSeconds', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-autoplay-next'),
                icon: Icons.playlist_play_rounded,
                title: 'Autoplay next episode',
                subtitle: 'Count down, then play the next episode',
                value: flag('player.autoplayNext', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.autoplayNext', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-resume-prompt'),
                icon: Icons.restore_rounded,
                title: 'Resume prompt',
                subtitle: 'Ask before jumping to the saved position',
                value: flag('player.resumePrompt', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.resumePrompt', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Subtitles'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'player-subtitle-size',
                title: 'Subtitle size',
                subtitle: 'Text size over the video',
                options: const <String>['Small', 'Medium', 'Large'],
                value: pref('player.subtitleSize', 'Medium'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitleSize', value),
              ),
              _SegmentedPref(
                keyName: 'player-subtitle-colour',
                title: 'Subtitle colour',
                subtitle: 'Text colour',
                options: const <String>['White', 'Yellow', 'Cyan'],
                value: pref('player.subtitleColour', 'White'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitleColour', value),
              ),
              _SegmentedPref(
                keyName: 'player-subtitle-outline',
                title: 'Outline',
                subtitle: 'Keeps text readable over bright scenes',
                options: const <String>['None', 'Shadow', 'Outline'],
                value: pref('player.subtitleOutline', 'Outline'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitleOutline', value),
              ),
              _SegmentedPref(
                keyName: 'player-subtitle-background',
                title: 'Background',
                subtitle: 'Box behind the subtitle text',
                options: const <String>['Off', 'Translucent', 'Solid'],
                value: pref('player.subtitleBackground', 'Translucent'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitleBackground', value),
              ),
              _SegmentedPref(
                keyName: 'player-subtitle-position',
                title: 'Position',
                subtitle: 'Where subtitles sit',
                options: const <String>['Bottom', 'Lower', 'Top'],
                value: pref('player.subtitlePosition', 'Bottom'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitlePosition', value),
              ),
              _SliderPref(
                keyName: 'player-subtitle-delay',
                title: 'Subtitle delay',
                subtitle: 'Shift subtitles against the audio',
                value: settings.getPref<double>('player.subtitleDelay', 0),
                min: -5,
                max: 5,
                divisions: 20,
                label: (double value) => '${value.toStringAsFixed(1)} s',
                onChanged: (double value) =>
                    settings.setPrefDouble('player.subtitleDelay', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Languages'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'player-audio-language',
                title: 'Default audio',
                subtitle: 'Linked to Content language where available',
                options: const <String>['English', 'Japanese', 'Hindi'],
                value: pref('player.audioLanguage', 'English'),
                onChanged: (String value) =>
                    settings.setPrefString('player.audioLanguage', value),
              ),
              _SegmentedPref(
                keyName: 'player-subtitle-language',
                title: 'Default subtitles',
                subtitle: 'Off unless a track is chosen',
                options: const <String>['Off', 'English', 'Hindi'],
                value: pref('player.subtitleLanguage', 'Off'),
                onChanged: (String value) =>
                    settings.setPrefString('player.subtitleLanguage', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Picture & controls'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'player-aspect',
                title: 'Aspect mode',
                subtitle: 'How video fills the screen',
                options: const <String>[
                  'Fit',
                  'Fill',
                  'Stretch',
                  '16:9',
                  '4:3',
                ],
                value: pref('player.aspect', 'Fit'),
                onChanged: (String value) =>
                    settings.setPrefString('player.aspect', value),
              ),
              _SegmentedPref(
                keyName: 'player-controls-hide',
                title: 'Controls auto-hide',
                subtitle: 'Idle time before the chrome fades',
                options: const <String>['3 s', '5 s', '8 s', 'Never'],
                value: pref('player.controlsHide', '5 s'),
                onChanged: (String value) =>
                    settings.setPrefString('player.controlsHide', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-show-clock'),
                icon: Icons.schedule_rounded,
                title: 'Show clock',
                subtitle: 'Current time over the player',
                value: flag('player.showClock', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.showClock', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-show-battery'),
                icon: Icons.battery_std_rounded,
                title: 'Show battery',
                subtitle: 'Battery percentage over the player',
                value: flag('player.showBattery', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.showBattery', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-show-remaining'),
                icon: Icons.hourglass_bottom_rounded,
                title: 'Show remaining time',
                subtitle: 'Time left instead of total duration',
                value: flag('player.showRemaining', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.showRemaining', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-keep-screen-on'),
                icon: Icons.light_mode_outlined,
                title: 'Keep screen on',
                subtitle: 'Prevent sleep while playing',
                value: flag('player.keepScreenOn', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.keepScreenOn', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-pip'),
                icon: Icons.picture_in_picture_alt_outlined,
                title: 'Picture-in-picture',
                subtitle: 'Stored now · needs platform support (wired later)',
                value: flag('player.pictureInPicture', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.pictureInPicture', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-background-play'),
                icon: Icons.headphones_rounded,
                title: 'Background play',
                subtitle: 'Stored now · needs platform support (wired later)',
                value: flag('player.backgroundPlay', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.backgroundPlay', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Quality & data'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'player-quality',
                title: 'Default quality',
                subtitle: 'Used when a source offers a choice',
                options: const <String>['Auto', '1080p', '720p', '480p'],
                value: pref('player.quality', 'Auto'),
                onChanged: (String value) =>
                    settings.setPrefString('player.quality', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-data-saver'),
                icon: Icons.data_saver_on_rounded,
                title: 'Data saver on mobile data',
                subtitle: 'Prefer lower quality when not on Wi-Fi',
                value: flag('player.dataSaver', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.dataSaver', value),
              ),
              _SliderPref(
                keyName: 'player-brightness-sensitivity',
                title: 'Brightness sensitivity',
                subtitle: 'How far a vertical swipe moves brightness',
                value: settings.getPref<double>(
                  'player.brightnessSensitivity',
                  0.5,
                ),
                min: 0.2,
                max: 1,
                divisions: 8,
                label: (double value) => '${(value * 100).round()}%',
                onChanged: (double value) => settings.setPrefDouble(
                  'player.brightnessSensitivity',
                  value,
                ),
              ),
              _SliderPref(
                keyName: 'player-volume-sensitivity',
                title: 'Volume sensitivity',
                subtitle: 'How far a vertical swipe moves volume',
                value:
                    settings.getPref<double>('player.volumeSensitivity', 0.5),
                min: 0.2,
                max: 1,
                divisions: 8,
                label: (double value) => '${(value * 100).round()}%',
                onChanged: (double value) =>
                    settings.setPrefDouble('player.volumeSensitivity', value),
              ),
            ],
          ),
          SettingsResetButton(
            onReset: () => settings.resetPrefs(_resetKeys),
            message: 'Video player settings return to their defaults.',
          ),
          Text(
            'Wired later: picture-in-picture, background play and source '
            'quality selection need the native player and provider layer.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _SegmentedPref extends StatelessWidget {
  const _SegmentedPref({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppText.rowLabel),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.x3),
          SettingsSegmented<String>(
            key: ValueKey<String>(keyName),
            options: <SettingsSegmentedOption<String>>[
              for (final String option in options)
                SettingsSegmentedOption<String>(option, option),
            ],
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SliderPref extends StatelessWidget {
  const _SliderPref({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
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
              Expanded(child: Text(title, style: AppText.rowLabel)),
              Text(
                label(value),
                style: AppText.rowSubtitle.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
          Slider(
            key: ValueKey<String>(keyName),
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: label(value),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
