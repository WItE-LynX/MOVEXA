import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

class TrackerSettingsScreen extends StatelessWidget {
  const TrackerSettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Sign out of AniList?',
      message: 'This clears the local tracker session. No network request is '
          'made in this build, and your local list stays on the device.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Local tracker session cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.anilist,
      title: 'Tracker settings',
      child: Builder(
        builder: (BuildContext context) {
          final AppSettingsController settings = AppSettingsScope.of(context);
          final AppPalette palette = AppPalette.of(context);
          return AppPageScaffold(
            title: 'Tracker settings',
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x4,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                const InfoBanner(
                  message: 'AniList credentials are configured. OAuth sign-in '
                      'and tracker sync are not part of Phase 1, so this screen '
                      'never contacts AniList.',
                ),
                const SettingsSectionLabel('Connected'),
                SettingsCard(
                  children: <Widget>[
                    SettingsTile(
                      leading: Image.asset(
                        'assets/providers/anilist.png',
                        width: 30,
                        height: 30,
                      ),
                      title: 'AniList',
                      subtitle: 'Local session · not signed in',
                      trailing: const StatusPill(
                        label: 'Configured',
                        configured: true,
                      ),
                    ),
                    SettingsTile(
                      icon: Icons.logout_rounded,
                      title: 'Sign out of AniList',
                      subtitle: 'Clears the local tracker session only',
                      onTap: () => _signOut(context),
                    ),
                  ],
                ),
                const SettingsSectionLabel('Sync'),
                SettingsCard(
                  children: <Widget>[
                    SettingsSwitchTile(
                      icon: Icons.sync_rounded,
                      title: 'Sync on app start',
                      subtitle: 'Refresh tracker progress when the app opens',
                      value: settings.trackerSyncOnStart,
                      onChanged: settings.setTrackerSyncOnStart,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.playlist_add_check_rounded,
                      title: 'Sync progress while watching',
                      subtitle: 'Send progress after playback ends',
                      value: settings.trackerSyncProgress,
                      onChanged: settings.setTrackerSyncProgress,
                    ),
                  ],
                ),
                const SettingsSectionLabel('Other trackers'),
                SettingsCard(
                  children: <Widget>[
                    _OtherTrackerTile(
                      asset: 'assets/providers/mal.png',
                      name: 'MyAnimeList',
                    ),
                    _OtherTrackerTile(
                      asset: 'assets/providers/simkl.png',
                      name: 'Simkl',
                    ),
                    const SettingsTile(
                      leading: Icon(Icons.menu_book_outlined),
                      title: 'MangaBaka',
                      subtitle: 'Not configured — no OAuth registration',
                      trailing: StatusPill(
                        label: 'Not configured',
                        configured: false,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Only AniList has a Phase 0 config entry. The other tracker '
                  'rows stay inert until their OAuth registrations exist.',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OtherTrackerTile extends StatelessWidget {
  const _OtherTrackerTile({required this.asset, required this.name});

  final String asset;
  final String name;

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      leading: Image.asset(asset, width: 30, height: 30),
      title: name,
      subtitle: 'Not configured — no OAuth registration',
      trailing: const StatusPill(
        label: 'Not configured',
        configured: false,
      ),
    );
  }
}
