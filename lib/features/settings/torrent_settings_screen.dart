import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class TorrentSettingsScreen extends StatelessWidget {
  const TorrentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Torrent settings',
      children: <Widget>[
        InfoBanner(
          message: 'The native torrent service is not part of this build, so '
              'the torrent engine is unavailable. No torrent job can be '
              'started and no toggle is shown as if it worked.',
        ),
        const SettingsSectionLabel('Engine'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.power_settings_new_rounded,
              title: 'Torrent engine',
              subtitle: 'Requires the native foreground service',
              trailing: StatusPill(label: 'Unavailable', configured: false),
            ),
            SettingsTile(
              icon: Icons.download_outlined,
              title: 'Sequential download',
              subtitle: 'Shown only when the engine is present',
              trailing: StatusPill(label: 'Unavailable', configured: false),
            ),
            SettingsTile(
              icon: Icons.upload_outlined,
              title: 'Seed after download',
              subtitle: 'Seeding and ratio rules are not proven',
              trailing: StatusPill(label: 'Unavailable', configured: false),
            ),
          ],
        ),
        const SettingsSectionLabel('Status'),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, color: palette.warning),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  'Torrent options will appear here only after the native '
                  'service ships. The app never starts a torrent without it.',
                  style: AppText.body.copyWith(fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
