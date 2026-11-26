import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  void _showPlaceholder(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          const InfoBanner(
            message: 'Local backup is available without any external service. '
                'Cloud backup is gated separately.',
          ),
          const SettingsSectionLabel('Local'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.save_alt,
                title: 'Backup to this device',
                subtitle: 'Local backup — no service required',
                onTap: () => _showPlaceholder(
                  context,
                  'Local backup will be implemented in a later phase.',
                ),
              ),
              SettingsTile(
                icon: Icons.restore,
                title: 'Restore from this device',
                subtitle: 'Local restore — no service required',
                onTap: () => _showPlaceholder(
                  context,
                  'Local restore will be implemented in a later phase.',
                ),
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
                  onTap: () => _showPlaceholder(
                    context,
                    'Cloud backup will be implemented in a later phase.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const InfoBanner(
            message: 'When Supabase is not configured, the cloud section shows '
                'a disabled “Not configured” card and no network call is made.',
          ),
        ],
      ),
    );
  }
}
