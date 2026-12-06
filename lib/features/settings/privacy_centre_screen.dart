import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../metadata/data/metadata_service.dart';
import '../profiles/edit_profile_screen.dart';
import 'app_preferences_screen.dart';
import 'content_language_sheet.dart';
import 'import_export_screen.dart';

/// CR-76: regions TMDB returns certifications and release dates for. The
/// device region is preselected; an unusual device region still appears as its
/// two-letter code so the stored value is never rewritten silently.
const List<(String, String)> _metadataRegions = <(String, String)>[
  ('IN', 'India'),
  ('US', 'United States'),
  ('GB', 'United Kingdom'),
  ('CA', 'Canada'),
  ('AU', 'Australia'),
  ('AE', 'United Arab Emirates'),
  ('SA', 'Saudi Arabia'),
  ('SG', 'Singapore'),
  ('MY', 'Malaysia'),
  ('ID', 'Indonesia'),
  ('PH', 'Philippines'),
  ('JP', 'Japan'),
  ('KR', 'South Korea'),
  ('CN', 'China'),
  ('FR', 'France'),
  ('DE', 'Germany'),
  ('IT', 'Italy'),
  ('ES', 'Spain'),
  ('PT', 'Portugal'),
  ('BR', 'Brazil'),
  ('MX', 'Mexico'),
  ('AR', 'Argentina'),
  ('ZA', 'South Africa'),
  ('NG', 'Nigeria'),
  ('NZ', 'New Zealand'),
  ('SE', 'Sweden'),
  ('NO', 'Norway'),
  ('DK', 'Denmark'),
  ('NL', 'Netherlands'),
  ('PL', 'Poland'),
  ('TR', 'Türkiye'),
  ('RU', 'Russia'),
];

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
                'settings live on this device. With Online metadata on, '
                'Movies & Series titles, artwork and details come from TMDB; '
                'no account, analytics or local library data is sent.',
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
                subtitle: '${settings.libraryEntries.length} titles · '
                    '${settings.customLists.length} lists',
              ),
              SettingsTile(
                icon: Icons.history_rounded,
                title: 'History and progress',
                subtitle: '${settings.history.length} history · '
                    '${settings.progressEntries.length} positions',
              ),
              SettingsTile(
                icon: Icons.search_rounded,
                title: 'Recent searches',
                subtitle: '${settings.recentSearches.length} saved queries',
              ),
              const SettingsTile(
                icon: Icons.download_outlined,
                title: 'Downloads',
                subtitle: 'Device-local only; never exported',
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
                title: 'Cache and storage',
                subtitle:
                    'Measure and clear decoded images and temporary files',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AppPreferencesScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SettingsSectionLabel(
            'Metadata and trailers',
            icon: Icons.public_rounded,
          ),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('privacy-online-metadata'),
                icon: Icons.cloud_download_outlined,
                title: 'Online metadata',
                subtitle: settings.onlineMetadata
                    ? 'Titles, artwork and details come from TMDB'
                    : 'Off — the SAMPLE catalogue is used, no TMDB request',
                value: settings.onlineMetadata,
                onChanged: (bool value) => settings.onlineMetadata = value,
              ),
              SettingsTile(
                key: const ValueKey<String>('privacy-metadata-language'),
                icon: Icons.translate_rounded,
                title: 'Metadata language',
                subtitle: settings.metadataLanguage,
                onTap: () => _pickMetadataLanguage(context, settings),
              ),
              SettingsSelectTile<String>(
                key: const ValueKey<String>('privacy-metadata-region'),
                icon: Icons.flag_outlined,
                title: 'Metadata region',
                subtitle: 'Certifications and release dates',
                sheetTitle: 'Metadata region',
                value: settings.metadataRegion,
                options: <SettingsChoiceOption<String>>[
                  for (final (String code, String name) in _metadataRegions)
                    SettingsChoiceOption<String>(
                      value: code,
                      title: '$name ($code)',
                    ),
                  if (!_metadataRegions.any(
                    ((String, String) item) =>
                        item.$1 == settings.metadataRegion,
                  ))
                    SettingsChoiceOption<String>(
                      value: settings.metadataRegion,
                      title: settings.metadataRegion,
                    ),
                ],
                onChanged: (String value) {
                  settings.metadataRegion = value;
                  MetadataService.instance.updateMetadataLocale(
                    language: settings.metadataLanguage,
                    region: settings.metadataRegion,
                  );
                },
              ),
              SettingsSelectTile<ImageLoadPolicy>(
                key: const ValueKey<String>('privacy-load-images'),
                icon: Icons.image_outlined,
                title: 'Load images',
                value: settings.loadImages,
                options: <SettingsChoiceOption<ImageLoadPolicy>>[
                  for (final ImageLoadPolicy policy in ImageLoadPolicy.values)
                    SettingsChoiceOption<ImageLoadPolicy>(
                      value: policy,
                      title: policy.label,
                    ),
                ],
                onChanged: (ImageLoadPolicy value) =>
                    settings.loadImages = value,
              ),
              SettingsSelectTile<TrailerAutoplayPolicy>(
                key: const ValueKey<String>('privacy-autoplay-trailers'),
                icon: Icons.smart_display_outlined,
                title: 'Autoplay trailers',
                value: settings.autoplayTrailers,
                options: <SettingsChoiceOption<TrailerAutoplayPolicy>>[
                  for (final TrailerAutoplayPolicy policy
                      in TrailerAutoplayPolicy.values)
                    SettingsChoiceOption<TrailerAutoplayPolicy>(
                      value: policy,
                      title: policy.label,
                    ),
                ],
                onChanged: (TrailerAutoplayPolicy value) =>
                    settings.autoplayTrailers = value,
              ),
              const _MetadataCacheTile(),
              const SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'Metadata provided by TMDB',
                subtitle: 'No account, analytics or local library data is sent',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x5,
                  AppSpacing.x1,
                  AppSpacing.x5,
                  AppSpacing.x3,
                ),
                child: Text(
                  'This product uses the TMDb API but is not endorsed or '
                  'certified by TMDb.',
                  key: const ValueKey<String>('privacy-tmdb-notice'),
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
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
                key: const ValueKey<String>('privacy-local-export'),
                icon: Icons.ios_share_rounded,
                title: 'Local library export',
                subtitle: 'Copy library, lists and history as a JSON envelope',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: 's84'),
                    builder: (_) => const ImportExportScreen(),
                  ),
                ),
              ),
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

  Future<void> _pickMetadataLanguage(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showAppSheet<void>(
      context,
      title: 'Metadata language',
      glass: true,
      child: Builder(
        builder: (BuildContext sheetContext) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'TMDB titles, overviews, genres and certification text use '
                'this language. Poster artwork is unchanged.',
                style: AppText.caption.copyWith(
                  color: AppPalette.of(sheetContext).textTertiary,
                ),
              ),
              const SizedBox(height: AppSpacing.x2),
              ContentLanguageList(
                selected: settings.metadataLanguage,
                onSelected: (String language) {
                  settings.metadataLanguage = language;
                  MetadataService.instance.updateMetadataLocale(
                    language: language,
                    region: settings.metadataRegion,
                  );
                  Navigator.of(sheetContext).pop();
                },
              ),
              const SizedBox(height: AppSpacing.x2),
            ],
          );
        },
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

class _MetadataCacheTile extends StatefulWidget {
  const _MetadataCacheTile();

  @override
  State<_MetadataCacheTile> createState() => _MetadataCacheTileState();
}

class _MetadataCacheTileState extends State<_MetadataCacheTile> {
  late Future<int> _size = MetadataService.instance.cacheSizeBytes();

  String _label(int bytes) {
    if (bytes <= 0) return 'No saved metadata';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB saved';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB saved';
  }

  Future<void> _clear() async {
    await MetadataService.instance.clearCache();
    if (!mounted) return;
    setState(() {
      _size = MetadataService.instance.cacheSizeBytes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _size,
      builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
        final int bytes = snapshot.data ?? 0;
        return SettingsTile(
          key: const ValueKey<String>('privacy-clear-metadata-cache'),
          icon: Icons.cached_rounded,
          title: 'Clear metadata cache',
          subtitle: snapshot.connectionState == ConnectionState.waiting
              ? 'Measuring cache…'
              : _label(bytes),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: bytes == 0 ? null : _clear,
        );
      },
    );
  }
}
