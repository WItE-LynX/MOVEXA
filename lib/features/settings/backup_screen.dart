import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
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
              message: 'Local backup is available without an external service. '
                  'Cloud backup is gated separately. Phase 1 does not create '
                  'or restore files.',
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
                    Icons.inventory_2_outlined,
                    size: 40,
                    color: palette.textTertiary,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'No backup found on this device',
                    textAlign: TextAlign.center,
                    style: AppText.headline,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Local backup envelopes and the restore validator arrive '
                    'in a later phase.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            SettingsCard(
              children: const <Widget>[
                SettingsTile(
                  icon: Icons.save_alt_rounded,
                  title: 'Create a local backup',
                  subtitle: 'Library, settings and sources',
                  trailing: StatusPill(label: 'Later phase', configured: false),
                ),
                SettingsTile(
                  icon: Icons.restore_rounded,
                  title: 'Restore from a local backup',
                  subtitle: 'Validates the envelope before applying it',
                  trailing: StatusPill(label: 'Later phase', configured: false),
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
                      'made in Phase 1.'
                  : 'Supabase values are placeholders, so the cloud section '
                      'stays disabled and no network call is made.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
