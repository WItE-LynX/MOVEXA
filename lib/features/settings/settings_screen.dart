import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';
import 'account_sync_screen.dart';
import 'backup_screen.dart';
import 'discord_settings_screen.dart';
import 'pair_tv_screen.dart';
import 'signing_info_screen.dart';
import 'tracker_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          const SettingsSectionLabel('Account & sync'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.person_outline,
                title: 'Profiles & account',
                subtitle: AppConfig.isSupabaseConfigured
                    ? 'Supabase account and profile sync'
                    : 'Not configured — Supabase credentials required',
                trailing: const ServiceStatusPill(
                  service: ServiceKind.supabase,
                ),
                onTap: () => _open(context, const AccountSyncScreen()),
              ),
              SettingsTile(
                icon: Icons.cloud_outlined,
                title: 'Sync library to cloud',
                subtitle: AppConfig.isSupabaseConfigured
                    ? 'Save your list and continue watching anywhere'
                    : 'Not configured — cloud sync is disabled',
                trailing: const ServiceStatusPill(
                  service: ServiceKind.supabase,
                ),
                onTap: () => _open(context, const AccountSyncScreen()),
              ),
              SettingsTile(
                icon: Icons.tv_outlined,
                title: 'Pair a TV',
                subtitle: AppConfig.isSupabaseConfigured
                    ? 'Link a phone profile to a TV'
                    : 'Not configured — TV pairing is disabled',
                trailing: const ServiceStatusPill(
                  service: ServiceKind.supabase,
                ),
                onTap: () => _open(context, const PairTvScreen()),
              ),
              SettingsTile(
                icon: Icons.backup_outlined,
                title: 'Backup & Restore',
                subtitle: AppConfig.isSupabaseConfigured
                    ? 'Local and cloud backup'
                    : 'Local backup only — cloud backup is not configured',
                trailing: AppConfig.isSupabaseConfigured
                    ? const ServiceStatusPill(
                        service: ServiceKind.supabase,
                      )
                    : const StatusPill(
                        label: 'Local only',
                        configured: false,
                      ),
                onTap: () => _open(context, const BackupScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('Connections'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.forum_outlined,
                title: 'Discord',
                subtitle: AppConfig.isDiscordConfigured
                    ? 'Rich Presence is configured'
                    : 'Not configured — Discord Rich Presence is disabled',
                trailing: const ServiceStatusPill(
                  service: ServiceKind.discord,
                ),
                onTap: () => _open(context, const DiscordSettingsScreen()),
              ),
              SettingsTile(
                icon: Icons.sync_alt,
                title: 'Tracker settings',
                subtitle: AppConfig.isAniListConfigured
                    ? 'AniList is configured'
                    : 'Not configured — AniList tracker is disabled',
                trailing: const ServiceStatusPill(
                  service: ServiceKind.anilist,
                ),
                onTap: () => _open(context, const TrackerSettingsScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('About'),
          SettingsCard(
            children: <Widget>[
              const SettingsTile(
                icon: Icons.info_outline,
                title: 'MOVEXA',
                subtitle: 'Phase 0 scaffold · version 0.1.0',
              ),
              SettingsTile(
                icon: Icons.lock_outline,
                title: 'Release signing',
                subtitle: 'Read from android/key.properties',
                onTap: () => _open(context, const SigningInfoScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
