import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../profiles/edit_profile_screen.dart';

/// S80 - Privacy Centre.
///
/// The local half of the privacy story: what exists on this device, the
/// controls that can act on it, and the export/deletion paths that are
/// explicitly deferred by D-TOK-16. No account, cloud sync or network request
/// exists in this build.
class PrivacyCentreScreen extends StatelessWidget {
  const PrivacyCentreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final String cacheSize =
        settings.getPref<String>('app.cacheSize', '512 MB');
    final bool appLock = settings.getPref<bool>('app.appLock', false);

    return AppPageScaffold(
      key: const ValueKey<String>('privacy-centre-screen'),
      title: 'Privacy Centre',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'Your library, lists, history, progress, searches and '
                'settings live on this device. This build has no account, '
                'cloud sync or analytics upload.',
          ),
          const SettingsSectionLabel('What is stored',
              icon: Icons.storage_outlined),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.person_outline_rounded,
                title: 'Local profile',
                subtitle: settings.profileName,
                trailing: const StatusPill(
                  label: 'On device',
                  configured: true,
                ),
              ),
              SettingsTile(
                icon: Icons.video_library_outlined,
                title: 'Library and custom lists',
                trailing: Text(
                  '${settings.libraryEntries.length} titles · '
                  '${settings.customLists.length} lists',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
              SettingsTile(
                icon: Icons.history_rounded,
                title: 'History and progress',
                trailing: Text(
                  '${settings.history.length} history · '
                  '${settings.progressEntries.length} positions',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
              SettingsTile(
                icon: Icons.search_rounded,
                title: 'Recent searches',
                trailing: Text(
                  '${settings.recentSearches.length}',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
              const SettingsTile(
                icon: Icons.download_outlined,
                title: 'Downloads',
                subtitle: 'Device-local and excluded from sync and export',
                trailing: StatusPill(label: 'Excluded', configured: false),
              ),
            ],
          ),
          const SettingsSectionLabel('Local controls',
              icon: Icons.tune_rounded),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('privacy-incognito'),
                icon: Icons.visibility_off_outlined,
                title: 'Incognito',
                subtitle:
                    'Stop writing new history and progress while browsing',
                value: settings.incognito,
                onChanged: settings.setIncognito,
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-clear-history'),
                icon: Icons.delete_sweep_outlined,
                title: 'Clear history',
                subtitle: settings.history.isEmpty
                    ? 'No local history rows'
                    : 'Removes ${settings.history.length} local rows',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: settings.history.isEmpty
                    ? null
                    : () => _clearHistory(context, settings),
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-clear-searches'),
                icon: Icons.manage_search_rounded,
                title: 'Clear recent searches',
                subtitle: settings.recentSearches.isEmpty
                    ? 'No recent searches'
                    : 'Removes ${settings.recentSearches.length} local queries',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: settings.recentSearches.isEmpty
                    ? null
                    : () => _clearSearches(context, settings),
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-kids'),
                icon: Icons.child_care_outlined,
                title: 'Kids Mode',
                subtitle: 'Profile-level filter for adult-rated sample titles',
                trailing: StatusPill(
                  label: settings.profileKidsMode ? 'On' : 'Off',
                  configured: settings.profileKidsMode,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: 'S90'),
                    builder: (_) => const EditProfileScreen(),
                  ),
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-cache'),
                icon: Icons.cleaning_services_outlined,
                title: 'Cache size limit',
                subtitle: '$cacheSize · stored as a local preference',
                trailing: const StatusPill(
                  label: 'Stored',
                  configured: true,
                ),
                onTap: () => _showNote(
                  context,
                  title: 'Cache clearing is wired later',
                  message: 'The limit is stored and shown here. This build '
                      'writes no cache files, so there is nothing to delete '
                      'and no storage permission is requested.',
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-app-lock'),
                icon: Icons.fingerprint_rounded,
                title: 'App lock',
                subtitle: 'Stored flag · biometric unlock is wired later',
                trailing: StatusPill(
                  label: appLock ? 'On' : 'Off',
                  configured: appLock,
                ),
                onTap: () => _showNote(
                  context,
                  title: 'App lock is wired later',
                  message: 'The flag is stored with your settings. This build '
                      'does not request biometrics or lock the app.',
                ),
              ),
            ],
          ),
          const SettingsSectionLabel('Sync status', icon: Icons.sync_rounded),
          SettingsCard(
            children: <Widget>[
              const SettingsTile(
                icon: Icons.cloud_off_outlined,
                title: 'Cloud sync',
                subtitle: 'Supabase and account sync are not configured',
                trailing: StatusPill(
                  label: 'Not configured',
                  configured: false,
                ),
              ),
              const SettingsTile(
                icon: Icons.schedule_rounded,
                title: 'Last sync',
                subtitle: 'Never · no sync request is made',
                trailing: StatusPill(label: 'Local only', configured: false),
              ),
              SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Encryption',
                subtitle: 'Local data is protected by the device; no cloud '
                    'copy exists to encrypt in transit.',
                trailing: const StatusPill(
                  label: 'On device',
                  configured: true,
                ),
              ),
            ],
          ),
          const SettingsSectionLabel(
            'Account data and legal',
            icon: Icons.gavel_outlined,
          ),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('privacy-export'),
                icon: Icons.download_for_offline_outlined,
                title: 'Export my data',
                subtitle: 'Account export is deferred by D-TOK-16',
                trailing: const StatusPill(
                  label: 'Deferred',
                  configured: false,
                ),
                onTap: () => _showNote(
                  context,
                  title: 'Account export is deferred',
                  message: 'Account export and deletion wait for the account '
                      'system. A local library export is available now from '
                      'Settings > Import / export.',
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-delete'),
                icon: Icons.person_remove_outlined,
                title: 'Delete account',
                subtitle: 'No account exists in this build',
                trailing: const StatusPill(
                  label: 'Deferred',
                  configured: false,
                ),
                onTap: () => _showNote(
                  context,
                  title: 'Account deletion is deferred',
                  message: 'There is no account to delete. Local data can be '
                      'cleared from Settings or removed with the app data.',
                ),
              ),
              const SettingsTile(
                icon: Icons.support_agent_rounded,
                title: 'Support and reporting',
                subtitle: 'No general support channel. Legally required '
                    'reporting contacts are published with the release.',
                trailing: StatusPill(label: 'Release', configured: false),
              ),
            ],
          ),
          Text(
            'No analytics, crash upload or advertising SDK is included in '
            'this build.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }

  Future<void> _clearHistory(
    BuildContext context,
    AppSettingsController settings,
  ) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear history?',
      message: 'Every local history row is removed. Your library and lists '
          'are unchanged. This cannot be undone.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed) return;
    settings.clearHistory();
  }

  Future<void> _clearSearches(
    BuildContext context,
    AppSettingsController settings,
  ) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear recent searches?',
      message: 'Recent search queries are removed from this device. Your '
          'library and lists are unchanged.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed) return;
    settings.clearRecentSearches();
  }

  void _showNote(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    showAppDialog(
      context,
      title: title,
      message: message,
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
  }
}
