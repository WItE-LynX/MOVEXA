import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/navigation/app_route.dart';
import '../../core/navigation/route_stub_screen.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'app_face_screen.dart';
import 'appearance_screen.dart';
import 'backup_screen.dart';
import 'contributors_screen.dart';
import 'customise_home_screen.dart';
import 'discord_settings_screen.dart';
import 'download_location_screen.dart';
import 'navigation_bar_screen.dart';
import 'pair_tv_screen.dart';
import 'player_controls_screen.dart';
import 'poster_cards_screen.dart';
import 'reader_settings_screen.dart';
import 'signing_info_screen.dart';
import 'streaming_services_screen.dart';
import 'tap_zones_screen.dart';
import 'torrent_settings_screen.dart';
import 'tracker_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  void _openRoute(BuildContext context, AppRoute route) {
    _open(context, RouteStubScreen(route: route));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<_SettingsEntry> entries = _entries(context);
    final String query = _query.trim().toLowerCase();
    final List<_SettingsEntry> visible = query.isEmpty
        ? entries
        : entries
            .where(
              (_SettingsEntry entry) =>
                  entry.title.toLowerCase().contains(query) ||
                  entry.subtitle.toLowerCase().contains(query) ||
                  entry.section.toLowerCase().contains(query),
            )
            .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: <Widget>[
          IconButton(
            tooltip: 'About MOVEXA',
            onPressed: () => _open(context, const _AboutScreen()),
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('settings-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.x2,
            AppSpacing.pageInset,
            120,
          ),
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('settings-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (String value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search settings',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: palette.textSecondary,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.x8),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.search_off_rounded,
                      size: 40,
                      color: palette.textTertiary,
                    ),
                    const SizedBox(height: AppSpacing.x3),
                    Text('No settings match “$_query”', style: AppText.title),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      'Try a section name such as appearance, playback or '
                      'connections.',
                      textAlign: TextAlign.center,
                      style: AppText.body,
                    ),
                  ],
                ),
              )
            else
              for (final String section in _sections(visible))
                ...<Widget>[
                  SettingsSectionLabel(section),
                  SettingsCard(
                    children: <Widget>[
                      for (final _SettingsEntry entry in visible.where(
                        (_SettingsEntry entry) => entry.section == section,
                      ))
                        SettingsTile(
                          key: ValueKey<String>('setting-${entry.title}'),
                          icon: entry.icon,
                          title: entry.title,
                          subtitle: entry.subtitle,
                          trailing: entry.trailing,
                          onTap: entry.onTap,
                        ),
                    ],
                  ),
                ],
            const SizedBox(height: AppSpacing.x2),
            Text(
              'Phase 1 stores every preference on this device only. Service '
              'rows stay gated while their credentials are placeholders.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _sections(List<_SettingsEntry> entries) {
    final List<String> sections = <String>[];
    for (final _SettingsEntry entry in entries) {
      if (!sections.contains(entry.section)) sections.add(entry.section);
    }
    return sections;
  }

  List<_SettingsEntry> _entries(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    return <_SettingsEntry>[
      _SettingsEntry(
        section: 'Appearance',
        title: 'Appearance',
        subtitle: 'Theme, accent colour, font and motion',
        icon: Icons.palette_outlined,
        onTap: () => _open(context, const AppearanceScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance',
        title: 'App face',
        subtitle: 'Launcher icon preview · ${settings.appFace.label}',
        icon: Icons.apps_rounded,
        onTap: () => _open(context, const AppFaceScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance',
        title: 'Navigation bar',
        subtitle: 'Dock tabs, order and visibility',
        icon: Icons.space_dashboard_outlined,
        onTap: () => _open(context, const NavigationBarScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance',
        title: 'Customise Home',
        subtitle: 'Home row order and visibility',
        icon: Icons.view_stream_outlined,
        onTap: () => _open(context, const CustomiseHomeScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance',
        title: 'Poster cards',
        subtitle: 'Card style, title and rating labels',
        icon: Icons.grid_view_rounded,
        onTap: () => _open(context, const PosterCardsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Player controls',
        subtitle: 'Choose player controls and their order',
        icon: Icons.tune_rounded,
        onTap: () => _open(context, const PlayerControlsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Reader settings',
        subtitle: 'Manga and novel reading defaults',
        icon: Icons.menu_book_outlined,
        onTap: () => _open(context, const ReaderSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Tap zones',
        subtitle: 'Left, centre and right reader actions',
        icon: Icons.touch_app_outlined,
        onTap: () => _open(context, const TapZonesScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Downloads',
        subtitle: 'Offline video and chapter library',
        icon: Icons.download_outlined,
        onTap: () => _openRoute(context, AppRoute.s07Downloads),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Download location',
        subtitle: settings.downloadLocation,
        icon: Icons.folder_outlined,
        onTap: () => _open(context, const DownloadLocationScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & reading',
        title: 'Torrent settings',
        subtitle: 'Native torrent engine is not part of this build',
        icon: Icons.swap_vert_rounded,
        trailing: const StatusPill(
          label: 'Unavailable',
          configured: false,
        ),
        onTap: () => _open(context, const TorrentSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Library & sources',
        title: 'History',
        subtitle: 'Watch and reading history',
        icon: Icons.history_rounded,
        onTap: () => _openRoute(context, AppRoute.s08History),
      ),
      _SettingsEntry(
        section: 'Library & sources',
        title: 'Providers hub',
        subtitle: 'Source ecosystems and installed providers',
        icon: Icons.layers_outlined,
        trailing: const StatusPill(label: 'Gated', configured: false),
        onTap: () => _openRoute(context, AppRoute.s15ProvidersHub),
      ),
      _SettingsEntry(
        section: 'Library & sources',
        title: 'Sources',
        subtitle: 'Installed sources and browse entries',
        icon: Icons.extension_outlined,
        trailing: const StatusPill(label: 'Gated', configured: false),
        onTap: () => _openRoute(context, AppRoute.s16Sources),
      ),
      _SettingsEntry(
        section: 'Library & sources',
        title: 'Source priority',
        subtitle: 'Order used when Auto Resolve picks a source',
        icon: Icons.sort_rounded,
        onTap: () => _openRoute(context, AppRoute.s27SourcePriority),
      ),
      _SettingsEntry(
        section: 'Library & sources',
        title: 'Source health',
        subtitle: 'Test installed sources',
        icon: Icons.monitor_heart_outlined,
        onTap: () => _openRoute(context, AppRoute.s28SourceHealth),
      ),
      _SettingsEntry(
        section: 'Connections',
        title: 'Tracker settings',
        subtitle: AppConfig.isAniListConfigured
            ? 'AniList is configured'
            : 'Not configured — tracker sign-in is disabled',
        icon: Icons.sync_alt_rounded,
        trailing: const ServiceStatusPill(service: ServiceKind.anilist),
        onTap: () => _open(context, const TrackerSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Connections',
        title: 'Streaming services',
        subtitle: 'Not available in this build',
        icon: Icons.live_tv_outlined,
        trailing: const StatusPill(
          label: 'Not available',
          configured: false,
        ),
        onTap: () => _open(context, const StreamingServicesScreen()),
      ),
      _SettingsEntry(
        section: 'Connections',
        title: 'Discord',
        subtitle: AppConfig.isDiscordConfigured
            ? 'Rich Presence is configured'
            : 'Not configured — Rich Presence is disabled',
        icon: Icons.forum_outlined,
        trailing: const ServiceStatusPill(service: ServiceKind.discord),
        onTap: () => _open(context, const DiscordSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Connections',
        title: 'Pair a TV',
        subtitle: AppConfig.isSupabaseConfigured
            ? 'Link a phone profile to a TV'
            : 'Not configured — TV pairing is disabled',
        icon: Icons.tv_outlined,
        trailing: const ServiceStatusPill(service: ServiceKind.supabase),
        onTap: () => _open(context, const PairTvScreen()),
      ),
      _SettingsEntry(
        section: 'Connections',
        title: 'Backup & Restore',
        subtitle: AppConfig.isSupabaseConfigured
            ? 'Local and cloud backup'
            : 'Local backup only — cloud backup is not configured',
        icon: Icons.backup_outlined,
        trailing: AppConfig.isSupabaseConfigured
            ? const ServiceStatusPill(service: ServiceKind.supabase)
            : const StatusPill(label: 'Local only', configured: false),
        onTap: () => _open(context, const BackupScreen()),
      ),
      _SettingsEntry(
        section: 'About',
        title: 'Contributors',
        subtitle: 'Static credits and bundled licences',
        icon: Icons.groups_outlined,
        onTap: () => _open(context, const ContributorsScreen()),
      ),
      _SettingsEntry(
        section: 'About',
        title: 'Release signing',
        subtitle: 'Read-only signing information',
        icon: Icons.lock_outline_rounded,
        onTap: () => _open(context, const SigningInfoScreen()),
      ),
      _SettingsEntry(
        section: 'About',
        title: 'MOVEXA',
        subtitle: 'Phase 1 · version 0.1.0 (1)',
        icon: Icons.movie_filter_outlined,
        onTap: () => _open(context, const _AboutScreen()),
      ),
    ];
  }
}

class _SettingsEntry {
  const _SettingsEntry({
    required this.section,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.trailing,
  });

  final String section;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? trailing;
}

class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About MOVEXA')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: const <Widget>[
          InfoBanner(
            message: 'MOVEXA Phase 1 is a local-only rebuild shell. It makes no '
                'network request and contains no real service credential.',
          ),
          SettingsSectionLabel('Build'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.tag_rounded,
                title: 'Version',
                subtitle: '0.1.0 (1)',
              ),
              SettingsTile(
                icon: Icons.phone_android_rounded,
                title: 'Platform',
                subtitle: 'Flutter · Android',
              ),
              SettingsTile(
                icon: Icons.storage_rounded,
                title: 'Data',
                subtitle: 'Fictional local catalogue and local preferences',
              ),
            ],
          ),
          SettingsSectionLabel('Phase'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.check_circle_outline_rounded,
                title: 'Phase 1',
                subtitle: 'Shell, complete route tree, Home and Settings',
              ),
              SettingsTile(
                icon: Icons.hourglass_empty_rounded,
                title: 'Later phases',
                subtitle: 'Players, readers, sources, accounts and TV pairing',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
