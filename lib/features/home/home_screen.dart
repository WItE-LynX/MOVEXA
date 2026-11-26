import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MOVEXA'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: <Widget>[
          Text(
            'Your Gateway to Endless Fantasies',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Phase 0 scaffold — service configuration and release signing are '
            'wired. Service-backed features stay disabled until credentials are '
            'added.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          const SettingsSectionLabel('Service status'),
          const SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.cloud_outlined,
                title: 'Supabase',
                subtitle: 'Accounts, cloud sync, backups, TV pairing',
                trailing: ServiceStatusPill(service: ServiceKind.supabase),
              ),
              SettingsTile(
                icon: Icons.forum_outlined,
                title: 'Discord',
                subtitle: 'Rich Presence',
                trailing: ServiceStatusPill(service: ServiceKind.discord),
              ),
              SettingsTile(
                icon: Icons.sync_alt,
                title: 'AniList',
                subtitle: 'Tracker, OAuth and tracker-powered rows',
                trailing: ServiceStatusPill(service: ServiceKind.anilist),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const SettingsSectionLabel('Home rows'),
          ServiceGateInline(
            service: ServiceKind.anilist,
            featureName: 'Tracker-powered home rows',
            child: SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.playlist_add_check,
                  title: 'Tracker rows',
                  subtitle: 'AniList is configured',
                  trailing: const ServiceStatusPill(
                    service: ServiceKind.anilist,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.settings_outlined,
                title: 'Open settings',
                subtitle: 'Manage connections and service status',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'No real secret is stored in this build.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
