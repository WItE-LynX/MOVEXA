import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class PlayerControlsScreen extends StatelessWidget {
  const PlayerControlsScreen({super.key});

  static const List<SettingsOrderItem> _controls = <SettingsOrderItem>[
    SettingsOrderItem(
      id: 'playPause',
      title: 'Play / pause',
      subtitle: 'Primary transport control',
      icon: Icons.play_arrow_rounded,
    ),
    SettingsOrderItem(
      id: 'seek',
      title: 'Seek bar',
      subtitle: 'Scrub through the current episode',
      icon: Icons.linear_scale_rounded,
    ),
    SettingsOrderItem(
      id: 'speed',
      title: 'Speed',
      subtitle: 'Playback rate',
      icon: Icons.speed_rounded,
    ),
    SettingsOrderItem(
      id: 'subtitles',
      title: 'Subtitles',
      subtitle: 'Subtitle track and language',
      icon: Icons.subtitles_outlined,
    ),
    SettingsOrderItem(
      id: 'audio',
      title: 'Audio',
      subtitle: 'Audio track selection',
      icon: Icons.audiotrack_outlined,
    ),
    SettingsOrderItem(
      id: 'quality',
      title: 'Quality',
      subtitle: 'Resolution and source quality',
      icon: Icons.high_quality_outlined,
    ),
    SettingsOrderItem(
      id: 'episodes',
      title: 'Episodes',
      subtitle: 'Episode list shortcut',
      icon: Icons.video_library_outlined,
    ),
    SettingsOrderItem(
      id: 'sleepTimer',
      title: 'Sleep timer',
      subtitle: 'Stop playback after a delay',
      icon: Icons.bedtime_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Map<String, SettingsOrderItem> byId = <String, SettingsOrderItem>{
      for (final SettingsOrderItem item in _controls) item.id: item,
    };
    final List<SettingsOrderItem> items = settings.playerControls
        .map((String id) => byId[id])
        .whereType<SettingsOrderItem>()
        .toList(growable: false);

    void reject() {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Keep at least one player control visible.'),
        ),
      );
    }

    return SettingsPage(
      title: 'Player controls',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose which controls appear in the video player and in '
              'what order. The player itself arrives in a later phase; these '
              'preferences are saved now.',
        ),
        const SettingsSectionLabel('Controls'),
        SettingsOrderList(
          items: items,
          hidden: settings.playerControlsHidden,
          onToggle: (String id) {
            final bool changed = settings.togglePlayerControlHidden(id);
            if (!changed) reject();
            return changed;
          },
          onMove: settings.movePlayerControl,
          onReset: settings.resetPlayerControls,
        ),
        Text(
          'Default order: play/pause, seek, speed, subtitles, audio, quality, '
          'episodes, sleep timer.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
