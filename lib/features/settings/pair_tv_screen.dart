import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';

class PairTvScreen extends StatelessWidget {
  const PairTvScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.supabase,
      title: 'Pair a TV',
      child: Scaffold(
        appBar: AppBar(title: const Text('Pair a TV')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: const <Widget>[
            InfoBanner(
              message: 'Supabase credentials are configured. Pairing codes and '
                  'tracker relay will be implemented in a later phase.',
            ),
            SettingsSectionLabel('Status'),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.tv_outlined,
                  title: 'TV pairing',
                  subtitle: 'Configured — implementation lands in a later phase',
                  trailing: ServiceStatusPill(
                    service: ServiceKind.supabase,
                  ),
                ),
              ],
            ),
            InfoBanner(
              message: 'This screen is gated by AppConfig.isSupabaseConfigured. '
                  'It is unreachable while the Supabase values are REPLACE_ME.',
            ),
          ],
        ),
      ),
    );
  }
}
