import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';

class AccountSyncScreen extends StatelessWidget {
  const AccountSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.supabase,
      title: 'Account & sync',
      child: Scaffold(
        appBar: AppBar(title: const Text('Account & sync')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: const <Widget>[
            InfoBanner(
              message: 'Supabase credentials are configured. Sign-in, cloud '
                  'sync, profile locks and TV pairing will be implemented in a '
                  'later phase.',
            ),
            SettingsSectionLabel('Configured service'),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.cloud_done_outlined,
                  title: 'Supabase',
                  subtitle: 'URL and anon key are set',
                  trailing: ServiceStatusPill(
                    service: ServiceKind.supabase,
                  ),
                ),
              ],
            ),
            InfoBanner(
              message: 'This screen is gated by AppConfig.isSupabaseConfigured. '
                  'It is unreachable while either Supabase value is '
                  'REPLACE_ME.',
            ),
          ],
        ),
      ),
    );
  }
}
