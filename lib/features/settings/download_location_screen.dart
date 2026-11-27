import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/settings_widgets.dart';

class DownloadLocationScreen extends StatelessWidget {
  const DownloadLocationScreen({super.key});

  static const String _defaultLocation = 'Download/MOVEXA';
  static const List<String> _presets = <String>[
    'Download/MOVEXA',
    'Movies/MOVEXA',
    'Documents/MOVEXA',
  ];

  Future<void> _changeLocation(
    BuildContext context,
    AppSettingsController settings,
  ) async {
    final AppPalette palette = AppPalette.of(context);
    final String? choice = await showAppSheet<String>(
      context,
      title: 'Download location',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Choose a folder preset. A system folder picker and storage '
            'permissions arrive in a later phase; only the path is saved now.',
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.x4),
          for (final String path in _presets)
            Semantics(
              button: true,
              selected: settings.downloadLocation == path,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  settings.downloadLocation == path
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: settings.downloadLocation == path
                      ? palette.accent
                      : palette.textTertiary,
                ),
                title: Text(path, style: AppText.rowLabel),
                subtitle: Text(
                  path == _defaultLocation ? 'Default MOVEXA folder' : 'Preset',
                  style: AppText.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(path),
              ),
            ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    settings.setDownloadLocation(choice);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Download location set to $choice')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Download location',
      onReset: settings.resetDownloads,
      resetMessage:
          'The folder returns to Download/MOVEXA, private downloads turn on, '
          'and performance returns to one download and one connection.',
      children: <Widget>[
        const InfoBanner(
          message: 'Downloads stay inside the selected MOVEXA folder and '
              'belong to the selected local profile. No folder is created and '
              'no file is written in this build.',
        ),
        const SettingsSectionLabel('Ownership'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.person_outline_rounded,
              title: 'Profile-owned downloads',
              subtitle: 'Downloads from another profile stay on disk but are '
                  'not playable here',
            ),
            SettingsTile(
              icon: Icons.sd_storage_outlined,
              title: 'Free space',
              subtitle: 'Not queried in this build · storage access arrives '
                  'with downloads',
              trailing: StatusPill(label: 'Not queried', configured: false),
            ),
          ],
        ),
        const SettingsSectionLabel('Folder'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Icon(
                      Icons.folder_outlined,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Current location',
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.downloadLocation,
                          style: AppText.headline.copyWith(
                            fontSize: AppText.rowLabel.fontSize!,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Wrap(
                          spacing: AppSpacing.x2,
                          children: <Widget>[
                            OutlinedButton(
                              onPressed: () => _changeLocation(
                                context,
                                settings,
                              ),
                              child: const Text('Change'),
                            ),
                            if (settings.downloadLocation != _defaultLocation)
                              TextButton(
                                onPressed: () =>
                                    settings.setDownloadLocation(
                                      _defaultLocation,
                                    ),
                                child: const Text('Use default'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Privacy'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              icon: Icons.visibility_off_outlined,
              title: 'Keep downloads private',
              subtitle: 'Exclude the MOVEXA folder from media scanners',
              value: settings.keepDownloadsPrivate,
              onChanged: settings.setKeepDownloadsPrivate,
            ),
          ],
        ),
        const SettingsSectionLabel('Performance'),
        SettingsCard(
          children: <Widget>[
            SettingsStepperTile(
              icon: Icons.download_for_offline_outlined,
              title: 'Parallel downloads',
              subtitle: 'Episodes downloading at the same time',
              valueLabel: '${settings.parallelDownloads}',
              onDecrement: () => settings.setParallelDownloads(
                settings.parallelDownloads - 1,
              ),
              onIncrement: () => settings.setParallelDownloads(
                settings.parallelDownloads + 1,
              ),
              decrementEnabled: settings.parallelDownloads > 1,
              incrementEnabled: settings.parallelDownloads < 4,
            ),
            SettingsStepperTile(
              icon: Icons.router_outlined,
              title: 'Connections per download',
              subtitle: 'Parallel connections used by each download',
              valueLabel: '${settings.connectionsPerDownload}',
              onDecrement: () => settings.setConnectionsPerDownload(
                settings.connectionsPerDownload - 1,
              ),
              onIncrement: () => settings.setConnectionsPerDownload(
                settings.connectionsPerDownload + 1,
              ),
              decrementEnabled: settings.connectionsPerDownload > 1,
              incrementEnabled: settings.connectionsPerDownload < 8,
            ),
          ],
        ),
        Text(
          'Defaults: Download/MOVEXA, private downloads on, one parallel '
          'download and one connection.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
