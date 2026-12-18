import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../core/build_info.dart';
import '../../core/update/update_service.dart';
import '../../core/content/content_type.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/disclaimer.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../metadata/data/metadata_service.dart';
import '../profiles/profile_picker_screen.dart';
import 'accessibility_screen.dart';
import 'app_face_screen.dart';
import 'app_preferences_screen.dart';
import 'appearance_screen.dart';
import 'backup_screen.dart';
import 'companion_artwork_screen.dart';
import 'content_language_screen.dart';
import 'contributors_screen.dart';
import 'customise_home_screen.dart';
import 'discord_settings_screen.dart';
import 'download_location_screen.dart';
import 'metadata_settings_screen.dart';
import 'navigation_bar_screen.dart';
import 'notification_settings_screen.dart';
import 'pair_tv_screen.dart';
import 'player_controls_screen.dart';
import 'player_settings_screen.dart';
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
  static const Map<String, IconData> _sectionIcons = <String, IconData>{
    'Account & profile': Icons.person_outline_rounded,
    'Appearance & navigation': Icons.palette_outlined,
    'Playback & downloads': Icons.play_circle_outline_rounded,
    'Notifications & privacy': Icons.notifications_outlined,
    'Services & trackers': Icons.layers_outlined,
    'About, legal & import/export': Icons.info_outline_rounded,
  };

  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: screen.runtimeType.toString()),
        builder: (_) => screen,
      ),
    );
  }

  Future<void> _confirmResetAll(BuildContext context) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool confirmed = await showAppDialog(
      context,
      title: 'Reset all settings?',
      message: 'Theme, playback, reading, Home, notifications and app '
          'preferences return to their defaults. Your library, custom lists, '
          'profiles, history, progress and downloads are not touched.',
      confirmLabel: 'Reset all',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    settings.resetAllSettings();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
          content: Text('All settings reset · local data untouched')),
    );
  }

  static String _directionLabel(MangaDirection direction) {
    switch (direction) {
      case MangaDirection.vertical:
        return 'vertical';
      case MangaDirection.leftToRight:
        return 'left to right';
      case MangaDirection.rightToLeft:
        return 'right to left';
      case MangaDirection.longStrip:
        return 'long strip';
      case MangaDirection.longStripGaps:
        return 'long strip with gaps';
    }
  }

  static String _readerThemeLabel(ReaderTheme theme) {
    switch (theme) {
      case ReaderTheme.dark:
        return 'dark';
      case ReaderTheme.black:
        return 'black';
      case ReaderTheme.sepia:
        return 'sepia';
      case ReaderTheme.gray:
        return 'gray';
      case ReaderTheme.paper:
        return 'paper';
      case ReaderTheme.light:
        return 'light';
    }
  }

  void _openRoute(BuildContext context, AppRoute route) {
    AppNavigator.push(context, route);
  }

  void _openLicences(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'MOVEXA',
      applicationVersion: '0.1.0 (1)',
      applicationLegalese: 'MOVEXA Phase 2 · local-only build',
    );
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

    return AppPageScaffold(
      title: 'Settings',
      actions: <Widget>[
        IconButton(
          tooltip: 'About MOVEXA',
          onPressed: () => _open(context, const _AboutScreen()),
          icon: const Icon(Icons.info_outline_rounded),
        ),
      ],
      body: ListView(
        key: const ValueKey<String>('settings-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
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
                    size: AppSizes.statusIcon,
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
            for (final String section in _sections(visible)) ...<Widget>[
              SettingsSectionLabel(
                section,
                icon: _sectionIcons[section],
              ),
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
          if (query.isEmpty) ...<Widget>[
            const SettingsSectionLabel(
              'Reset',
              icon: Icons.restart_alt_rounded,
            ),
            SettingsCard(
              children: <Widget>[
                SettingsTile(
                  key: const ValueKey<String>('settings-reset-all'),
                  icon: Icons.restart_alt_rounded,
                  title: 'Reset all settings',
                  subtitle: 'Settings only · library, lists, profiles, history '
                      'and downloads stay untouched',
                  trailing: SettingsTrailing(
                    chevron: false,
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: palette.warning,
                    ),
                  ),
                  onTap: () => _confirmResetAll(context),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Phase 2 stores every preference on this device only. Service '
            'rows stay gated while their credentials are placeholders. '
            'Content language changes poster badges only; titles keep their '
            'original names.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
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
        section: 'Account & profile',
        title: 'Profile',
        subtitle: 'Local profile, Kids Mode and profile limits',
        icon: Icons.person_outline_rounded,
        onTap: () => _open(context, const ProfilePickerScreen()),
      ),
      _SettingsEntry(
        section: 'Account & profile',
        title: 'Account & sign-in',
        subtitle: 'Google sign-in is not configured in this build',
        icon: Icons.login_rounded,
        trailing: const StatusPill(label: 'Later', configured: false),
        onTap: () => _openRoute(context, AppRoute.s77Account),
      ),
      _SettingsEntry(
        section: 'Account & profile',
        title: 'Privacy Centre',
        subtitle: 'What is stored, incognito and local clearing',
        icon: Icons.privacy_tip_outlined,
        onTap: () => _openRoute(context, AppRoute.s80PrivacyCentre),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Appearance',
        subtitle: 'Theme, accent colour, font and motion · '
            '${settings.accentLabel}',
        icon: Icons.palette_outlined,
        onTap: () => _open(context, const AppearanceScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'App face',
        subtitle:
            'Icon design and launch animation · ${settings.appFace.label}',
        icon: Icons.apps_rounded,
        onTap: () => _open(context, const AppFaceScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Navigation bar',
        subtitle: 'Four fixed tabs and dock preview',
        icon: Icons.space_dashboard_outlined,
        onTap: () => _open(context, const NavigationBarScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Content language',
        subtitle: '${settings.contentLanguage} · poster badges',
        icon: Icons.translate_rounded,
        onTap: () => _open(context, const ContentLanguageScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Customise Home',
        subtitle: 'Per-type Home rail order and visibility',
        icon: Icons.view_stream_outlined,
        onTap: () => _open(context, const CustomiseHomeScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Poster cards',
        subtitle: '${settings.posterStyle.name} · title '
            '${settings.showPosterTitle ? 'on' : 'off'} · rating '
            '${settings.showPosterRating ? 'on' : 'off'}',
        icon: Icons.grid_view_rounded,
        onTap: () => _open(context, const PosterCardsScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Companion & artwork',
        subtitle: 'Companion ${settings.companionEnabled ? 'on' : 'off'} · '
            'Artwork ${settings.decorativeArtwork ? 'on' : 'off'}',
        icon: Icons.auto_awesome_outlined,
        onTap: () => _open(context, const CompanionArtworkScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'Accessibility',
        subtitle: 'Reduced motion, text scaling and screen-reader status',
        icon: Icons.accessibility_new_rounded,
        onTap: () => _open(context, const AccessibilityScreen()),
      ),
      _SettingsEntry(
        section: 'Appearance & navigation',
        title: 'App preferences',
        subtitle:
            'Startup ${settings.getPref<String>('app.startupType', 'Remember last')} · '
            'tab ${settings.getPref<String>('app.startTab', 'Remember last')}',
        icon: Icons.settings_suggest_outlined,
        onTap: () => _open(context, const AppPreferencesScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Video player',
        subtitle: 'Orientation, gestures and subtitles · '
            '${settings.getPref<String>('player.defaultSpeed', '1×')}',
        icon: Icons.play_circle_outline_rounded,
        onTap: () => _open(context, const PlayerSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Player controls',
        subtitle: 'Arrange the top bar and both button groups',
        icon: Icons.tune_rounded,
        onTap: () => _open(context, const PlayerControlsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Reader settings',
        subtitle: 'Manga ${_directionLabel(settings.mangaDirection)} · '
            'novel ${_readerThemeLabel(settings.novelTheme)} · '
            '${settings.novelFontSize.round()} sp',
        icon: Icons.menu_book_outlined,
        onTap: () => _open(context, const ReaderSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Tap zones',
        subtitle: 'Left, centre and right reader actions',
        icon: Icons.touch_app_outlined,
        onTap: () => _open(context, const TapZonesScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Download location',
        subtitle: settings.downloadLocation,
        icon: Icons.folder_outlined,
        onTap: () => _open(context, const DownloadLocationScreen()),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
        title: 'Downloads',
        subtitle: 'Offline video and chapter library · later phase',
        icon: Icons.download_outlined,
        trailing: const StatusPill(label: 'Later', configured: false),
        onTap: () => _openRoute(context, AppRoute.s07Downloads),
      ),
      _SettingsEntry(
        section: 'Playback & downloads',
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
        section: 'Notifications & privacy',
        title: 'Notification settings',
        subtitle: 'Nine local categories · Account & security always on',
        icon: Icons.notifications_outlined,
        onTap: () => _open(context, const NotificationSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Notifications & privacy',
        title: 'Notifications inbox',
        subtitle: 'Local fixture inbox — no push permission requested',
        icon: Icons.notifications_none_rounded,
        onTap: () => _openRoute(context, AppRoute.s14Subscriptions),
      ),
      _SettingsEntry(
        section: 'Notifications & privacy',
        title: 'Blocked accounts',
        subtitle: 'Managed with accounts · later phase',
        icon: Icons.block_outlined,
        trailing: const StatusPill(label: 'Later', configured: false),
        onTap: () => _openRoute(context, AppRoute.s80PrivacyCentre),
      ),
      _SettingsEntry(
        section: 'Services & trackers',
        title: 'Metadata',
        subtitle: MetadataService.instance.isConfigured
            ? 'TMDB for Movies & TV · AniList for Anime'
            : 'SAMPLE catalogue · no online provider configured',
        icon: Icons.auto_awesome_outlined,
        onTap: () => _open(context, const MetadataSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Services & trackers',
        title: 'Sources',
        subtitle: 'Providers, source priority, health and updates',
        icon: Icons.layers_outlined,
        onTap: () => _openRoute(context, AppRoute.s25SourceSettings),
      ),
      _SettingsEntry(
        section: 'Services & trackers',
        title: 'Tracker settings',
        subtitle: AppConfig.isAniListConfigured
            ? 'AniList is configured'
            : 'Not configured — tracker sign-in is disabled',
        icon: Icons.sync_alt_rounded,
        trailing: const ServiceStatusPill(service: ServiceKind.anilist),
        onTap: () => _open(context, const TrackerSettingsScreen()),
      ),
      // CR-72: provider browsing only exists in Movies & Series mode.
      if (settings.contentType == ContentType.movieTv)
        _SettingsEntry(
          section: 'Services & trackers',
          title: 'Streaming services',
          subtitle: 'Browse local provider catalogues A� Movies & Series',
          icon: Icons.live_tv_outlined,
          trailing: const StatusPill(label: 'Local', configured: true),
          onTap: () => _open(context, const StreamingServicesScreen()),
        ),
      _SettingsEntry(
        section: 'Services & trackers',
        title: 'Discord',
        subtitle: AppConfig.isDiscordConfigured
            ? 'Rich Presence is configured'
            : 'Not configured — Rich Presence is disabled',
        icon: Icons.forum_outlined,
        trailing: const ServiceStatusPill(service: ServiceKind.discord),
        onTap: () => _open(context, const DiscordSettingsScreen()),
      ),
      _SettingsEntry(
        section: 'Services & trackers',
        title: 'Pair a TV',
        subtitle: AppConfig.isSupabaseConfigured
            ? 'Link a phone profile to a TV'
            : 'Not configured — TV pairing is disabled',
        icon: Icons.tv_outlined,
        trailing: const ServiceStatusPill(service: ServiceKind.supabase),
        onTap: () => _open(context, const PairTvScreen()),
      ),
      _SettingsEntry(
        section: 'About, legal & import/export',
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
        section: 'About, legal & import/export',
        title: 'Import / export',
        subtitle: 'Local JSON transfer — MAL and AniList stay later',
        icon: Icons.swap_horiz_rounded,
        onTap: () => _openRoute(context, AppRoute.s84ImportExport),
      ),
      _SettingsEntry(
        section: 'About, legal & import/export',
        title: 'Open-source licences',
        subtitle: 'Bundled packages and fonts',
        icon: Icons.description_outlined,
        onTap: () => _openLicences(context),
      ),
      _SettingsEntry(
        section: 'About, legal & import/export',
        title: 'Contributors',
        subtitle: 'Static credits and bundled licences',
        icon: Icons.groups_outlined,
        onTap: () => _open(context, const ContributorsScreen()),
      ),
      _SettingsEntry(
        section: 'About, legal & import/export',
        title: 'Release signing',
        subtitle: 'Read-only signing information',
        icon: Icons.lock_outline_rounded,
        onTap: () => _open(context, const SigningInfoScreen()),
      ),
      _SettingsEntry(
        section: 'About, legal & import/export',
        title: 'MOVEXA',
        subtitle: '${BuildInfo.phase} · version ${BuildInfo.version}',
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
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      title: 'About MOVEXA',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const MovexaDisclaimer(
            key: ValueKey<String>('about-disclaimer'),
          ),
          const InfoBanner(
            message: 'MOVEXA keeps your library, lists and playback on this '
                'device. With Online metadata on, Movies & Series titles, '
                'artwork and details come from TMDB; Anime, Manga and Novel '
                'keep the local SAMPLE catalogue. No account, analytics or '
                'local library data is sent.',
          ),
          const SettingsSectionLabel('Metadata'),
          SettingsCard(
            children: <Widget>[
              const SettingsTile(
                key: ValueKey<String>('about-tmdb'),
                icon: Icons.public_rounded,
                title: 'Metadata provided by TMDB',
                subtitle: 'Movies & Series · api.themoviedb.org',
              ),
              const SettingsTile(
                icon: Icons.image_outlined,
                title: 'Artwork provided by TMDB',
                subtitle: 'image.tmdb.org · posters, backdrops and stills',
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
                  key: const ValueKey<String>('about-tmdb-notice'),
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('about-licences'),
                icon: Icons.description_outlined,
                title: 'Open-source licences',
                subtitle: 'GPL-3.0, third-party notices and bundled fonts',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'MOVEXA',
                  applicationVersion: '0.1.0 (1)',
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('about-source-code'),
                icon: Icons.code_rounded,
                title: 'Source code',
                subtitle: 'GPL-3.0 · github.com/WItE-LynX/MOVEXA',
                onTap: () {
                  launchUrl(
                    Uri.parse('https://github.com/WItE-LynX/MOVEXA'),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
            ],
          ),
          const SettingsSectionLabel('Build'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('about-check-updates'),
                icon: Icons.system_update_alt_rounded,
                title: 'Check for updates',
                subtitle: 'GitHub Releases · current ${UpdateService.currentVersion}',
                onTap: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const _CheckUpdatesDialog(),
                ),
              ),
              SettingsTile(
                icon: Icons.tag_rounded,
                title: 'Version',
                subtitle: BuildInfo.version,
              ),
              SettingsTile(
                icon: Icons.schedule_rounded,
                title: 'Build stamp',
                subtitle: BuildInfo.stamp,
              ),
              SettingsTile(
                icon: Icons.phone_android_rounded,
                title: 'Platform',
                subtitle: 'Flutter · Android',
              ),
              SettingsTile(
                icon: Icons.storage_rounded,
                title: 'Data',
                subtitle: 'TMDB metadata with a local SAMPLE fallback, plus '
                    'local preferences',
              ),
            ],
          ),
          SettingsSectionLabel('Phase'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.check_circle_outline_rounded,
                title: BuildInfo.phase,
                subtitle: 'Four-type discovery, title detail, library, search '
                    'and readers',
              ),
              SettingsTile(
                icon: Icons.hourglass_empty_rounded,
                title: 'Later phases',
                subtitle: 'Players, sources, accounts and TV pairing',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _UpdatePhase {
  checking,
  upToDate,
  available,
  downloading,
  installing,
  installed,
  error,
}

/// Checks GitHub Releases (Codeberg fallback) for a newer APK, downloads it
/// with progress, and hands it to the Android package installer.
class _CheckUpdatesDialog extends StatefulWidget {
  const _CheckUpdatesDialog();

  @override
  State<_CheckUpdatesDialog> createState() => _CheckUpdatesDialogState();
}

class _CheckUpdatesDialogState extends State<_CheckUpdatesDialog> {
  final UpdateService _service = UpdateService();
  _UpdatePhase _phase = _UpdatePhase.checking;
  UpdateInfo? _info;
  File? _downloaded;
  double _progress = 0;
  String? _error;

  bool get _busy =>
      _phase == _UpdatePhase.checking ||
      _phase == _UpdatePhase.downloading ||
      _phase == _UpdatePhase.installing;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _phase = _UpdatePhase.checking;
      _error = null;
    });
    final UpdateInfo? info = await _service.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _info = info;
      _phase = info == null ? _UpdatePhase.upToDate : _UpdatePhase.available;
    });
  }

  Future<void> _downloadAndInstall() async {
    final UpdateInfo? info = _info;
    if (info == null) return;
    File? file = _downloaded;
    if (file == null || !await file.exists()) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.downloading;
        _progress = 0;
        _error = null;
      });
      try {
        file = await _service.downloadApk(
          info.apkUrl,
          expectedSize: info.apkSize,
          expectedSha256: info.apkSha256,
          onProgress: (double value) {
            if (!mounted) return;
            setState(() => _progress = value);
          },
        );
        _downloaded = file;
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _phase = _UpdatePhase.error;
          _error = _messageFor(error);
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _phase = _UpdatePhase.installing;
      _error = null;
    });
    final bool opened = await _service.installApk(file);
    if (!mounted) return;
    setState(() {
      if (opened) {
        _phase = _UpdatePhase.installed;
      } else {
        _phase = _UpdatePhase.available;
        _error = 'Allow MOVEXA to install unknown apps in Settings, then '
            'tap Install again.';
      }
    });
  }

  String _messageFor(Object error) {
    String text = '$error';
    if (text.startsWith('Exception: ')) {
      text = text.substring('Exception: '.length);
    }
    return text.trim().isEmpty ? 'Something went wrong.' : text;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Check for updates'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(child: _body(palette)),
        ),
        actions: _actions(),
      ),
    );
  }

  Widget _body(AppPalette palette) {
    final UpdateInfo? info = _info;
    switch (_phase) {
      case _UpdatePhase.checking:
        return Row(
          children: <Widget>[
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Checking GitHub Releases…',
                style: AppText.body,
              ),
            ),
          ],
        );
      case _UpdatePhase.upToDate:
        return Text(
          'You are running MOVEXA ${UpdateService.currentVersion}. No newer '
          'release was found right now. If you are offline, try again later.',
          style: AppText.body.copyWith(height: 1.45),
        );
      case _UpdatePhase.available:
      case _UpdatePhase.installing:
      case _UpdatePhase.installed:
      case _UpdatePhase.downloading:
      case _UpdatePhase.error:
        if (_phase == _UpdatePhase.error && info == null) {
          return Text(
            _error ?? 'Could not check for updates.',
            style: AppText.body.copyWith(height: 1.45),
          );
        }
        if (info == null) {
          return Text(
            'Could not check for updates right now.',
            style: AppText.body.copyWith(height: 1.45),
          );
        }
        final String sizeLabel = _formatBytes(info.apkSize);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'MOVEXA ${info.version} is available',
              style: AppText.title.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 4),
            Text(
              'You have ${UpdateService.currentVersion} · '
              '${info.assetName}${sizeLabel.isEmpty ? '' : ' · $sizeLabel'}',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
            if (info.notes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Text(
                    info.notes,
                    style: AppText.body.copyWith(height: 1.45),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (_phase == _UpdatePhase.downloading) ...<Widget>[
              LinearProgressIndicator(value: _progress > 0 ? _progress : null),
              const SizedBox(height: 8),
              Text(
                'Downloading… ${(_progress * 100).clamp(0, 100).round()}%',
                style: AppText.caption,
              ),
            ] else if (_phase == _UpdatePhase.installing) ...<Widget>[
              Row(
                children: <Widget>[
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Opening installer…', style: AppText.body),
                  ),
                ],
              ),
            ] else if (_phase == _UpdatePhase.installed) ...<Widget>[
              Text(
                'Installer opened. Follow the system prompt to finish '
                'updating; MOVEXA restarts after installation.',
                style: AppText.body.copyWith(height: 1.45),
              ),
            ] else if (_phase == _UpdatePhase.error) ...<Widget>[
              Text(
                _error ?? 'Update failed.',
                style: AppText.body.copyWith(color: palette.danger),
              ),
            ] else if (_error != null) ...<Widget>[
              Text(
                _error!,
                style: AppText.body.copyWith(color: palette.danger),
              ),
            ],
          ],
        );
    }
  }

  List<Widget> _actions() {
    switch (_phase) {
      case _UpdatePhase.checking:
      case _UpdatePhase.downloading:
      case _UpdatePhase.installing:
        return const <Widget>[];
      case _UpdatePhase.upToDate:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: _check,
            child: const Text('Check again'),
          ),
        ];
      case _UpdatePhase.available:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
          FilledButton(
            key: const ValueKey<String>('update-install'),
            onPressed: _downloadAndInstall,
            child: Text(_downloaded == null ? 'Download & install' : 'Install'),
          ),
        ];
      case _UpdatePhase.installed:
        return <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ];
      case _UpdatePhase.error:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            key: const ValueKey<String>('update-retry'),
            onPressed: _info == null ? _check : _downloadAndInstall,
            child: const Text('Retry'),
          ),
        ];
    }
  }
}
