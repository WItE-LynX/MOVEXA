import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../player/player_settings.dart';

/// S41 - Local video player settings (CR-43).
///
/// Every row here is read by the local player. The player also opens resolved
/// extension links, so the quality ladder, audio preference, MegaSkip and
/// close confirmation are real controls. Picture-in-picture, background play
/// and libass styling remain absent because this build cannot provide them.
class PlayerSettingsScreen extends StatelessWidget {
  const PlayerSettingsScreen({super.key});

  static const List<String> _resetKeys = <String>[
    'player.orientation',
    'player.lock',
    'player.gestures',
    'player.seekStep',
    'player.defaultSpeed',
    'player.speedList',
    'player.quality',
    'player.audioLanguage',
    'player.autoplayNext',
    'player.closeConfirmation',
    'player.megaSkip',
    'player.resumePrompt',
    'player.subtitleSize',
    'player.subtitleColour',
    'player.subtitleOutline',
    'player.subtitleBackground',
    'player.subtitlePosition',
    'player.subtitleDelay',
    'player.aspect',
    'player.controlsHide',
    'player.showClock',
    'player.showBattery',
    'player.showRemaining',
    'player.keepScreenOn',
    'player.swipeSeek',
    'player.hold2x',
    'player.showQualityLabel',
    'player.aiUpscale',
    'player.decoder',
    'player.infoOverlay',
    'player.renderProfile',
    'player.brightnessSensitivity',
    'player.volumeSensitivity',
    'player.controlsTop',
    'player.controlsLeft',
    'player.controlsRight',
    'player.seekButtons',
    'player.nextEpisodePopup',
    'player.nextEpisodeCountdown',
    'player.info.source',
    'player.info.format',
    'player.info.speed',
    'player.info.sleep',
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
            message: 'These values apply to the player: local files you pick '
                'with the Android picker, and stream links resolved by an '
                'installed extension.',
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
                value: pref('player.orientation', 'Landscape'),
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
              _SegmentedPref(
                keyName: 'player-quality',
                title: 'Default quality',
                subtitle: 'Auto-resolve and “Play best source” target',
                options: const <String>[
                  'Auto',
                  '1080p',
                  '720p',
                  '480p',
                  '360p',
                ],
                value: pref('player.quality', 'Auto'),
                onChanged: (String value) =>
                    settings.setPrefString('player.quality', value),
              ),
              _SegmentedPref(
                keyName: 'player-audio-language',
                title: 'Default audio',
                subtitle: 'Preferred language for extension sources',
                options: const <String>[
                  'Auto',
                  'Original',
                  'English',
                  'Hindi',
                  'Japanese',
                ],
                value: pref('player.audioLanguage', 'Auto'),
                onChanged: (String value) =>
                    settings.setPrefString('player.audioLanguage', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-autoplay-next'),
                icon: Icons.skip_next_rounded,
                title: 'Autoplay next episode',
                subtitle: 'Start the next episode when one is available',
                value: flag('player.autoplayNext', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.autoplayNext', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-next-popup'),
                icon: Icons.upcoming_outlined,
                title: 'Up Next countdown',
                subtitle: 'Show the next episode card before it starts',
                value: flag('player.nextEpisodePopup', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.nextEpisodePopup', value),
              ),
              _SliderPref(
                keyName: 'player-next-countdown',
                title: 'Up Next wait',
                subtitle: 'Seconds before the next episode starts',
                value: settings
                    .getPref<double>('player.nextEpisodeCountdown', 6)
                    .clamp(3, 30),
                min: 3,
                max: 30,
                divisions: 27,
                label: (double value) => '${value.round()} s',
                onChanged: (double value) => settings.setPrefDouble(
                  'player.nextEpisodeCountdown',
                  value,
                ),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-close-confirmation'),
                icon: Icons.exit_to_app_rounded,
                title: 'Close confirmation',
                subtitle: 'Press back twice to leave the player',
                value: flag('player.closeConfirmation', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.closeConfirmation', value),
              ),
              _SliderPref(
                keyName: 'player-mega-skip',
                title: 'MegaSkip duration',
                subtitle: 'Jump distance of the + button in the player',
                value: settings.getPref<double>('player.megaSkip', 90),
                min: 5,
                max: 180,
                divisions: 35,
                label: (double value) => '+${value.round()} s',
                onChanged: (double value) =>
                    settings.setPrefDouble('player.megaSkip', value),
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
              _SubtitlePreview(settings: settings),
            ],
          ),
          const SettingsSectionLabel('Picture & controls'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('player-controls-editor'),
                icon: Icons.tune_rounded,
                title: 'Player controls',
                subtitle: 'Arrange the top, left and right buttons',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s46PlayerControls),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-seek-buttons'),
                icon: Icons.replay_10_rounded,
                title: 'Skip buttons',
                subtitle: '10-second back and forward around Play',
                value: flag('player.seekButtons', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.seekButtons', value),
              ),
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
                key: const ValueKey<String>('player-show-quality-label'),
                icon: Icons.hd_outlined,
                title: 'Show quality label',
                subtitle: 'Resolution on the player Quality button',
                value: flag('player.showQualityLabel', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.showQualityLabel', value),
              ),
              _SegmentedPref(
                keyName: 'player-ai-upscale',
                title: 'AI 4K Enhancer',
                subtitle: 'Anime4K shaders applied by the media engine',
                options: const <String>['Off', 'Fast', 'High quality'],
                value: PlayerSettings.aiUpscaleLabel(
                  PlayerSettings.aiUpscale(settings),
                ),
                onChanged: (String value) =>
                    settings.setPrefString('player.aiUpscale', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-info-overlay'),
                icon: Icons.info_outline_rounded,
                title: 'Player info overlay',
                subtitle: 'Source, format, audio and speed while playing',
                value: flag('player.infoOverlay', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.infoOverlay', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-info-source'),
                icon: Icons.dns_outlined,
                title: 'Overlay · source name',
                subtitle: 'Which mirror is playing',
                value: flag('player.info.source', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.info.source', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-info-format'),
                icon: Icons.memory_rounded,
                title: 'Overlay · format & audio',
                subtitle: 'Container, quality and audio track',
                value: flag('player.info.format', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.info.format', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-info-speed'),
                icon: Icons.speed_rounded,
                title: 'Overlay · speed',
                subtitle: 'Current playback speed',
                value: flag('player.info.speed', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.info.speed', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-info-sleep'),
                icon: Icons.bedtime_outlined,
                title: 'Overlay · sleep timer',
                subtitle: 'Remaining sleep time while armed',
                value: flag('player.info.sleep', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.info.sleep', value),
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
            ],
          ),
          const SettingsSectionLabel('Gestures'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('player-swipe-seek'),
                icon: Icons.swap_horiz_rounded,
                title: 'Swipe to seek',
                subtitle: 'Drag sideways to scrub through the video',
                value: flag('player.swipeSeek', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.swipeSeek', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('player-hold-2x'),
                icon: Icons.fast_forward_rounded,
                title: 'Hold for 2× speed',
                subtitle: 'Keep a finger on the picture to speed up',
                value: flag('player.hold2x', true),
                onChanged: (bool value) =>
                    settings.setPrefBool('player.hold2x', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Gesture sensitivity'),
          SettingsCard(
            children: <Widget>[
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
            'Playback runs on the media_kit/libmpv engine with a texture '
            'surface. The AI 4K Enhancer applies bundled Anime4K shaders in '
            'real time: Fast is aimed at 1080p anime, High quality restores '
            'more detail but needs a stronger GPU. Picture-in-picture, '
            'background audio and styled ASS subtitles are not part of this '
            'build. OpenSubtitles search needs a free API key in '
            'env/dev.json.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _SubtitlePreview extends StatelessWidget {
  const _SubtitlePreview({required this.settings});

  final AppSettingsController settings;

  @override
  Widget build(BuildContext context) {
    final Color colour = PlayerSettings.subtitleColour(settings);
    final SubtitleBackground background =
        PlayerSettings.subtitleBackground(settings);
    final SubtitleOutline outline = PlayerSettings.subtitleOutline(settings);
    return Container(
      key: const ValueKey<String>('player-subtitle-preview'),
      margin: const EdgeInsets.all(AppSpacing.x4),
      height: 108,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF2A1830), Color(0xFF101013)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      alignment: PlayerSettings.subtitlePosition(settings) ==
              SubtitlePosition.top
          ? Alignment.topCenter
          : PlayerSettings.subtitlePosition(settings) == SubtitlePosition.lower
              ? Alignment.bottomCenter
              : Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Container(
        padding: background == SubtitleBackground.off
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: background == SubtitleBackground.off
            ? null
            : BoxDecoration(
                color: Colors.black.withValues(
                  alpha: background == SubtitleBackground.solid ? 0.82 : 0.48,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
        child: Text(
          'Local subtitles preview',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colour,
            fontSize: PlayerSettings.subtitleSize(settings),
            fontWeight: FontWeight.w600,
            shadows: switch (outline) {
              SubtitleOutline.none => null,
              SubtitleOutline.shadow => const <Shadow>[
                  Shadow(blurRadius: 4, color: Colors.black),
                ],
              SubtitleOutline.outline => const <Shadow>[
                  Shadow(offset: Offset(-1.4, -1.4), color: Colors.black),
                  Shadow(offset: Offset(1.4, -1.4), color: Colors.black),
                  Shadow(offset: Offset(-1.4, 1.4), color: Colors.black),
                  Shadow(offset: Offset(1.4, 1.4), color: Colors.black),
                ],
            },
          ),
        ),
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
