import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

/// S54 - Backup & Restore.
///
/// Phase 3 builds the local half only: a schema-1 JSON envelope that keeps the
/// library, history, recent searches and safe theme/content settings. No
/// account, token or cloud request exists in this build.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final DateTime? lastBackupAt = settings.lastBackupAt;
    final bool hasBackup = settings.hasLocalBackup;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.x4,
            AppSpacing.pageInset,
            AppSpacing.x8,
          ),
          children: <Widget>[
            const InfoBanner(
              message: 'Local backup keeps your library, history, recent '
                  'searches and safe settings on this device. No account, '
                  'token or cloud request is involved.',
            ),
            const SettingsSectionLabel('Local'),
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.x4),
              padding: const EdgeInsets.all(AppSpacing.x5),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: palette.divider),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    hasBackup
                        ? Icons.inventory_2_rounded
                        : Icons.inventory_2_outlined,
                    size: AppSpacing.x8,
                    color: hasBackup ? palette.accent : palette.textTertiary,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    hasBackup
                        ? 'Backup ready on this device'
                        : 'No backup found on this device',
                    textAlign: TextAlign.center,
                    style: AppText.headline,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    hasBackup
                        ? '${settings.libraryEntries.length} saved titles, '
                            '${settings.history.length} history entries. '
                            'Created ${_stamp(lastBackupAt)}.'
                        : 'Create a local backup to keep your lists and '
                            'settings recoverable.',
                    textAlign: TextAlign.center,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  key: const ValueKey<String>('backup-create'),
                  icon: Icons.save_alt_rounded,
                  title: 'Create a local backup',
                  subtitle: 'Library, history and safe settings',
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _create(context, settings),
                ),
                SettingsTile(
                  key: const ValueKey<String>('backup-restore'),
                  icon: Icons.restore_rounded,
                  title: 'Restore from a local backup',
                  subtitle: hasBackup
                      ? 'Validates the envelope before applying it'
                      : 'No local backup to restore yet',
                  trailing: hasBackup
                      ? const Icon(Icons.chevron_right_rounded)
                      : const StatusPill(
                          label: 'No backup',
                          configured: false,
                        ),
                  onTap: hasBackup ? () => _restore(context, settings) : null,
                ),
              ],
            ),
            const SettingsSectionLabel('Cloud'),
            ServiceGateInline(
              service: ServiceKind.supabase,
              featureName: 'Cloud backup & restore',
              child: SettingsCard(
                children: <Widget>[
                  SettingsTile(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Backup to cloud',
                    subtitle: 'Supabase is configured',
                    trailing: const ServiceStatusPill(
                      service: ServiceKind.supabase,
                    ),
                    onTap: () {
                      final ScaffoldMessengerState messenger =
                          ScaffoldMessenger.of(context);
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Cloud backup arrives in a later phase.',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              AppConfig.isSupabaseConfigured
                  ? 'Supabase values are configured, but no cloud request is '
                      'made in Phase 3.'
                  : 'Supabase values are placeholders, so the cloud section '
                      'stays disabled and no network call is made.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ),
      ),
    );
  }

  void _create(BuildContext context, AppSettingsController settings) {
    settings.createLocalBackup();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Local backup created on this device.')),
    );
  }

  Future<void> _restore(
    BuildContext context,
    AppSettingsController settings,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: const Text(
          'Your current library, history, recent searches and safe settings '
          'are replaced by the backup. This cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final bool restored = settings.restoreLocalBackup();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          restored
              ? 'Local backup restored.'
              : 'The backup could not be restored. The schema is invalid or '
                  'newer than this build.',
        ),
      ),
    );
  }

  String _stamp(DateTime? value) {
    if (value == null) return 'just now';
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String hour = value.hour.toString().padLeft(2, '0');
    final String minute = value.minute.toString().padLeft(2, '0');
    return '$day/$month/${value.year} $hour:$minute';
  }
}
