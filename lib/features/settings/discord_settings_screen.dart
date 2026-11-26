import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';

class DiscordSettingsScreen extends StatelessWidget {
  const DiscordSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.discord,
      title: 'Discord',
      child: Scaffold(
        appBar: AppBar(title: const Text('Discord')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: const <Widget>[
            InfoBanner(
              message: 'Discord Rich Presence is configured. Presence updates '
                  'will be implemented in a later phase.',
            ),
            SettingsSectionLabel('Rich Presence'),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.forum_outlined,
                  title: 'Rich Presence',
                  subtitle: 'Show what you are watching on MOVEXA',
                  trailing: ServiceStatusPill(
                    service: ServiceKind.discord,
                  ),
                ),
              ],
            ),
            InfoBanner(
              message: 'This screen is gated by AppConfig.isDiscordConfigured. '
                  'It is unreachable while DISCORD_CLIENT_ID is REPLACE_ME.',
            ),
          ],
        ),
      ),
    );
  }
}
