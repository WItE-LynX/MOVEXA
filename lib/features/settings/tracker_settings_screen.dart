import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/ui/settings_widgets.dart';

class TrackerSettingsScreen extends StatelessWidget {
  const TrackerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.anilist,
      title: 'Tracker settings',
      child: Scaffold(
        appBar: AppBar(title: const Text('Tracker settings')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: const <Widget>[
            InfoBanner(
              message: 'AniList credentials are configured. OAuth login and '
                  'progress sync will be implemented in a later phase.',
            ),
            SettingsSectionLabel('AniList'),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.sync_alt,
                  title: 'AniList',
                  subtitle: 'Configured — sign-in lands in a later phase',
                  trailing: ServiceStatusPill(
                    service: ServiceKind.anilist,
                  ),
                ),
              ],
            ),
            SettingsSectionLabel('Other trackers'),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  icon: Icons.playlist_add_check,
                  title: 'MyAnimeList',
                  subtitle: 'Not configured — no Phase 0 credentials',
                  trailing: StatusPill(
                    label: 'Not configured',
                    configured: false,
                  ),
                ),
                SettingsTile(
                  icon: Icons.playlist_add_check,
                  title: 'Simkl',
                  subtitle: 'Not configured — no Phase 0 credentials',
                  trailing: StatusPill(
                    label: 'Not configured',
                    configured: false,
                  ),
                ),
                SettingsTile(
                  icon: Icons.playlist_add_check,
                  title: 'MangaBaka',
                  subtitle: 'Not configured — no Phase 0 credentials',
                  trailing: StatusPill(
                    label: 'Not configured',
                    configured: false,
                  ),
                ),
              ],
            ),
            InfoBanner(
              message: 'Only AniList is part of the Phase 0 central config. '
                  'MyAnimeList, Simkl and MangaBaka remain disabled until their '
                  'credentials are added in a later phase.',
            ),
            InfoBanner(
              message: 'This screen is gated by AppConfig.isAniListConfigured. '
                  'It is unreachable while ANILIST_CLIENT_ID or '
                  'ANILIST_REDIRECT_URL is REPLACE_ME.',
            ),
          ],
        ),
      ),
    );
  }
}
