import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../core/auth/auth_service.dart';
import '../../core/build_info.dart';
import '../../core/content/content_type.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/update/update_dialogs.dart';
import '../metadata/data/metadata_service.dart';
import '../profiles/profile_picker_screen.dart';
import 'about_screen.dart';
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
import 'donate_screen.dart';
import 'download_location_screen.dart';
import 'how_it_works_screen.dart';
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

  void _openRoute(BuildContext context, AppRoute route) {
    AppNavigator.push(context, route);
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

  void _openLicences(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'MOVEXA',
      applicationVersion: BuildInfo.version,
      applicationLegalese: 'MOVEXA · GPL-3.0',
    );
  }

  void _launchRepo() {
    launchUrl(
      Uri.parse(movexaRepoUrl),
      mode: LaunchMode.externalApplication,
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

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return ValueListenableBuilder<MovexaAccount?>(
      valueListenable: MovexaAuth.instance.account,
      builder: (BuildContext context, MovexaAccount? account, _) {
        final List<_SettingsGroup> groups =
            _groups(context, settings, account);
        final String trimmed = _query.trim();
        final String query = trimmed.toLowerCase();
        final List<_SearchBucket> results =
            query.isEmpty ? const <_SearchBucket>[] : _searchGroups(groups, query);
        return AppPageScaffold(
          title: 'Settings',
          body: ListView(
            key: const ValueKey<String>('settings-scroll'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x2,
              AppSpacing.pageInset,
              AppSpacing.x8,
            ),
            children: <Widget>[
              _buildTitle(context),
              const SizedBox(height: AppSpacing.x4),
              _buildSearchField(palette),
              const SizedBox(height: AppSpacing.x4),
              if (query.isEmpty)
                ..._buildRoot(context, palette, settings, account, groups)
              else if (results.isEmpty)
                _buildEmpty(palette)
              else
                ..._buildSearchResults(context, results),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTitle(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(
          'Settings',
          style: AppText.largeTitle.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 5, bottom: 7),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(AppPalette palette) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: palette.divider),
    );
    return SizedBox(
      height: AppSizes.searchFieldHeight,
      child: TextField(
        key: const ValueKey<String>('settings-search'),
        controller: _search,
        textInputAction: TextInputAction.search,
        style: AppText.body,
        onChanged: (String value) => setState(() => _query = value),
        decoration: InputDecoration(
          hintText: 'Search settings',
          hintStyle: AppText.body.copyWith(color: palette.textTertiary),
          filled: true,
          fillColor: palette.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 13, right: 9),
            child: Icon(
              Icons.search_rounded,
              size: 20,
              color: palette.textSecondary,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  onPressed: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: palette.textSecondary,
                  ),
                ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: palette.accent, width: 1.4),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRoot(
    BuildContext context,
    AppPalette palette,
    AppSettingsController settings,
    MovexaAccount? account,
    List<_SettingsGroup> groups,
  ) {
    final String email = account?.email.trim().isNotEmpty == true
        ? account!.email.trim()
        : 'Guest profile';
    return <Widget>[
      SettingsCard(
        children: <Widget>[
          InkWell(
            key: const ValueKey<String>('settings-profiles-card'),
            onTap: () => _open(context, const ProfilePickerScreen()),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x3,
                AppSpacing.x3,
                AppSpacing.x3,
              ),
              child: Row(
                children: <Widget>[
                  _ProfileAvatar(settings: settings, palette: palette),
                  const SizedBox(width: AppSpacing.x4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          settings.profileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Watching as ${settings.profileName} · $email',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowSubtitle.copyWith(
                            fontSize: 13,
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 24,
                    color: palette.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SettingsSectionLabel(
        'Preferences',
        icon: Icons.tune_rounded,
      ),
      SettingsCard(
        children: <Widget>[
          for (final _SettingsGroup group in groups)
            SettingsTile(
              key: ValueKey<String>('settings-group-${group.slug}'),
              leading: _GroupIconBox(icon: group.icon, palette: palette),
              title: group.title,
              subtitle: group.subtitle,
              onTap: group.onTap != null
                  ? () => group.onTap!(context)
                  : () => _open(
                        context,
                        _SettingsGroupScreen(
                          group: group,
                          entries: group.entries,
                        ),
                      ),
            ),
        ],
      ),
      const SettingsSectionLabel(
        'Reset',
        icon: Icons.restart_alt_rounded,
      ),
      SettingsCard(
        children: <Widget>[
          _resetAllTile(context, palette),
        ],
      ),
    ];
  }

  Widget _resetAllTile(BuildContext context, AppPalette palette) {
    return SettingsTile(
      key: const ValueKey<String>('settings-reset-all'),
      icon: Icons.restart_alt_rounded,
      title: 'Reset all settings',
      subtitle: 'Settings only · library, lists, profiles, history and '
          'downloads stay untouched',
      trailing: SettingsTrailing(
        chevron: false,
        child: Icon(
          Icons.warning_amber_rounded,
          size: 20,
          color: palette.warning,
        ),
      ),
      onTap: () => _confirmResetAll(context),
    );
  }

  Widget _buildEmpty(AppPalette palette) {
    return Padding(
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
            'Try a group name such as playback or interface.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSearchResults(
    BuildContext context,
    List<_SearchBucket> results,
  ) {
    final List<Widget> children = <Widget>[];
    for (final _SearchBucket bucket in results) {
      children.add(
        SettingsSectionLabel(
          bucket.group.title,
          icon: bucket.group.icon,
        ),
      );
      children.add(
        SettingsCard(
          children: <Widget>[
            for (final _SettingsEntry entry in bucket.entries)
              SettingsTile(
                key: ValueKey<String>('setting-${entry.title}'),
                icon: entry.icon,
                title: entry.title,
                subtitle: entry.subtitle,
                trailing: entry.trailing,
                onTap: entry.onTap == null
                    ? null
                    : () => entry.onTap!(context),
              ),
          ],
        ),
      );
    }
    return children;
  }

  List<_SearchBucket> _searchGroups(
    List<_SettingsGroup> groups,
    String query,
  ) {
    bool matches(_SettingsEntry entry) =>
        entry.title.toLowerCase().contains(query) ||
        entry.subtitle.toLowerCase().contains(query);
    final List<_SearchBucket> buckets = <_SearchBucket>[];
    for (final _SettingsGroup group in groups) {
      final bool groupMatches =
          group.title.toLowerCase().contains(query) ||
              group.subtitle.toLowerCase().contains(query);
      final _SearchBucket bucket = _SearchBucket(group);
      if (group.onTap != null) {
        if (groupMatches) bucket.add(group.directEntry);
      } else if (groupMatches) {
        for (final _SettingsEntry entry in group.entries) {
          bucket.add(entry);
        }
      } else {
        for (final _SettingsEntry entry in group.entries) {
          if (matches(entry)) bucket.add(entry);
        }
      }
      for (final _SettingsEntry entry in group.searchExtras) {
        if (matches(entry)) bucket.add(entry);
      }
      if (bucket.entries.isNotEmpty) buckets.add(bucket);
    }
    return buckets;
  }

  List<_SettingsGroup> _groups(
    BuildContext context,
    AppSettingsController settings,
    MovexaAccount? account,
  ) {
    void open(Widget screen) => _open(context, screen);
    void openRoute(AppRoute route) => _openRoute(context, route);
    void openLicences() => _openLicences(context);
    void openUpdates() {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const CheckUpdatesDialog(),
      );
    }

    final String accountSubtitle = account == null
        ? 'Sign in to sync your list across devices'
        : 'Signed in as ${account.displayName}';
    final String metadataSubtitle = MetadataService.instance.isConfigured
        ? 'TMDB for Movies & TV · AniList for Anime'
        : 'SAMPLE catalogue · no online provider configured';

    return <_SettingsGroup>[
      _SettingsGroup(
        slug: 'account-sync',
        title: 'Account & sync',
        subtitle: 'Trackers, Discord, backup, sync',
        icon: Icons.manage_accounts_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            subtitle: 'Local profile, Kids Mode and profile limits',
            onTap: (_) => open(const ProfilePickerScreen()),
          ),
          _SettingsEntry(
            icon: Icons.login_rounded,
            title: 'Account & sign-in',
            subtitle: accountSubtitle,
            onTap: (_) => openRoute(AppRoute.s77Account),
          ),
          _SettingsEntry(
            icon: Icons.sync_alt_rounded,
            title: 'Tracker settings',
            subtitle: AppConfig.isAniListConfigured
                ? 'AniList is configured'
                : 'Not configured — tracker sign-in is disabled',
            trailing: const ServiceStatusPill(service: ServiceKind.anilist),
            onTap: (_) => open(const TrackerSettingsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.forum_outlined,
            title: 'Discord',
            subtitle: AppConfig.isDiscordConfigured
                ? 'Rich Presence is configured'
                : 'Not configured — Rich Presence is disabled',
            trailing: const ServiceStatusPill(service: ServiceKind.discord),
            onTap: (_) => open(const DiscordSettingsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.backup_outlined,
            title: 'Backup & Restore',
            subtitle: AppConfig.isSupabaseConfigured
                ? 'Local and cloud backup'
                : 'Local backup only — cloud backup is not configured',
            trailing: AppConfig.isSupabaseConfigured
                ? const ServiceStatusPill(service: ServiceKind.supabase)
                : const StatusPill(label: 'Local only', configured: false),
            onTap: (_) => open(const BackupScreen()),
          ),
          _SettingsEntry(
            icon: Icons.tv_outlined,
            title: 'Pair a TV',
            subtitle: AppConfig.isSupabaseConfigured
                ? 'Link a phone profile to a TV'
                : 'Not configured — TV pairing is disabled',
            trailing: const ServiceStatusPill(service: ServiceKind.supabase),
            onTap: (_) => open(const PairTvScreen()),
          ),
          _SettingsEntry(
            icon: Icons.swap_horiz_rounded,
            title: 'Import / export',
            subtitle: 'Local JSON transfer between devices',
            onTap: (_) => openRoute(AppRoute.s84ImportExport),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'sources',
        title: 'Sources',
        subtitle: 'Providers, active source, updates',
        icon: Icons.layers_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.layers_outlined,
            title: 'Sources',
            subtitle: 'Providers, source priority, health and updates',
            onTap: (_) => openRoute(AppRoute.s25SourceSettings),
          ),
          _SettingsEntry(
            icon: Icons.auto_awesome_outlined,
            title: 'Metadata',
            subtitle: metadataSubtitle,
            onTap: (_) => open(const MetadataSettingsScreen()),
          ),
          if (settings.contentType == ContentType.movieTv)
            _SettingsEntry(
              icon: Icons.live_tv_outlined,
              title: 'Streaming services',
              subtitle: 'Browse local provider catalogues · Movies & Series',
              trailing: const StatusPill(label: 'Local', configured: true),
              onTap: (_) => open(const StreamingServicesScreen()),
            ),
        ],
      ),
      _SettingsGroup(
        slug: 'playback',
        title: 'Playback',
        subtitle: 'Quality, autoplay, speed',
        icon: Icons.play_circle_outline_rounded,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.play_circle_outline_rounded,
            title: 'Video player',
            subtitle: 'Orientation, gestures and subtitles · '
                '${settings.getPref<String>('player.defaultSpeed', '1×')}',
            onTap: (_) => open(const PlayerSettingsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.tune_rounded,
            title: 'Player controls',
            subtitle: 'Arrange the top bar and both button groups',
            onTap: (_) => open(const PlayerControlsScreen()),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'reading',
        title: 'Reading',
        subtitle: 'Manga & novel reader defaults',
        icon: Icons.menu_book_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.menu_book_outlined,
            title: 'Reader settings',
            subtitle: 'Manga ${_directionLabel(settings.mangaDirection)} · '
                'novel ${_readerThemeLabel(settings.novelTheme)} · '
                '${settings.novelFontSize.round()} sp',
            onTap: (_) => open(const ReaderSettingsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.touch_app_outlined,
            title: 'Tap zones',
            subtitle: 'Left, centre and right reader actions',
            onTap: (_) => open(const TapZonesScreen()),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'history',
        title: 'History',
        subtitle: "Shows you've watched",
        icon: Icons.history_rounded,
        onTap: (_) => openRoute(AppRoute.s08History),
      ),
      _SettingsGroup(
        slug: 'downloads',
        title: 'Downloads',
        subtitle: 'Downloads, storage, torrents',
        icon: Icons.download_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.folder_outlined,
            title: 'Download location',
            subtitle: settings.downloadLocation,
            onTap: (_) => open(const DownloadLocationScreen()),
          ),
          _SettingsEntry(
            icon: Icons.download_outlined,
            title: 'Downloads',
            subtitle: 'Offline video and chapter library',
            onTap: (_) => openRoute(AppRoute.s07Downloads),
          ),
          _SettingsEntry(
            icon: Icons.swap_vert_rounded,
            title: 'Torrent settings',
            subtitle: 'Engine, seeding and queue options',
            onTap: (_) => open(const TorrentSettingsScreen()),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'interface',
        title: 'Interface',
        subtitle: 'Appearance, language, search layout',
        icon: Icons.palette_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.palette_outlined,
            title: 'Appearance',
            subtitle: 'Theme, accent colour, font and motion · '
                '${settings.accentLabel}',
            onTap: (_) => open(const AppearanceScreen()),
          ),
          _SettingsEntry(
            icon: Icons.apps_rounded,
            title: 'App face',
            subtitle:
                'Icon design and launch animation · ${settings.appFace.label}',
            onTap: (_) => open(const AppFaceScreen()),
          ),
          _SettingsEntry(
            icon: Icons.space_dashboard_outlined,
            title: 'Navigation bar',
            subtitle: 'Four fixed tabs and dock preview',
            onTap: (_) => open(const NavigationBarScreen()),
          ),
          _SettingsEntry(
            icon: Icons.translate_rounded,
            title: 'Content language',
            subtitle: '${settings.contentLanguage} · poster badges',
            onTap: (_) => open(const ContentLanguageScreen()),
          ),
          _SettingsEntry(
            icon: Icons.view_stream_outlined,
            title: 'Customise Home',
            subtitle: 'Per-type Home rail order and visibility',
            onTap: (_) => open(const CustomiseHomeScreen()),
          ),
          _SettingsEntry(
            icon: Icons.grid_view_rounded,
            title: 'Poster cards',
            subtitle: '${settings.posterStyle.name} · title '
                '${settings.showPosterTitle ? 'on' : 'off'} · rating '
                '${settings.showPosterRating ? 'on' : 'off'}',
            onTap: (_) => open(const PosterCardsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.auto_awesome_outlined,
            title: 'Companion & artwork',
            subtitle: 'Companion ${settings.companionEnabled ? 'on' : 'off'} · '
                'Artwork ${settings.decorativeArtwork ? 'on' : 'off'}',
            onTap: (_) => open(const CompanionArtworkScreen()),
          ),
          _SettingsEntry(
            icon: Icons.accessibility_new_rounded,
            title: 'Accessibility',
            subtitle: 'Reduced motion, text scaling and screen-reader status',
            onTap: (_) => open(const AccessibilityScreen()),
          ),
          _SettingsEntry(
            icon: Icons.settings_suggest_outlined,
            title: 'App preferences',
            subtitle: 'Startup '
                '${settings.getPref<String>('app.startupType', 'Remember last')}'
                ' · tab ${settings.getPref<String>('app.startTab', 'Remember last')}',
            onTap: (_) => open(const AppPreferencesScreen()),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'notifications',
        title: 'Notifications',
        subtitle: 'New-episode alerts',
        icon: Icons.notifications_outlined,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.notifications_outlined,
            title: 'Notification settings',
            subtitle: 'Nine local categories · Account & security always on',
            onTap: (_) => open(const NotificationSettingsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications inbox',
            subtitle: 'Local fixture inbox — no push permission requested',
            onTap: (_) => openRoute(AppRoute.s14Subscriptions),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'advanced',
        title: 'Advanced',
        subtitle: 'DNS, privacy, logs',
        icon: Icons.tune_rounded,
        entries: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Centre',
            subtitle: 'What is stored, incognito and local clearing',
            onTap: (_) => openRoute(AppRoute.s80PrivacyCentre),
          ),
          _SettingsEntry(
            icon: Icons.block_outlined,
            title: 'Blocked accounts',
            subtitle: 'Managed in Privacy Centre',
            onTap: (_) => openRoute(AppRoute.s80PrivacyCentre),
          ),
          _SettingsEntry(
            icon: Icons.restart_alt_rounded,
            title: 'Reset all settings',
            subtitle: 'Settings only · library, lists, profiles, history and '
                'downloads stay untouched',
            onTap: (BuildContext inner) => _confirmResetAll(inner),
          ),
        ],
      ),
      _SettingsGroup(
        slug: 'about',
        title: 'About',
        subtitle: 'Updates, support, version',
        icon: Icons.info_outline_rounded,
        onTap: (_) => open(const AboutScreen()),
        searchExtras: <_SettingsEntry>[
          _SettingsEntry(
            icon: Icons.people_outline_rounded,
            title: 'Contributors',
            subtitle: 'Team and open-source credits',
            onTap: (_) => open(const ContributorsScreen()),
          ),
          _SettingsEntry(
            icon: Icons.menu_book_outlined,
            title: 'How it works',
            subtitle: 'New here? A quick guide',
            onTap: (_) => open(const HowItWorksScreen()),
          ),
          _SettingsEntry(
            icon: Icons.system_update_alt_rounded,
            title: 'Check for updates',
            subtitle: 'Get the latest version from GitHub',
            onTap: (_) => openUpdates(),
          ),
          _SettingsEntry(
            icon: Icons.science_outlined,
            title: 'Beta updates',
            subtitle: 'Get pre-release builds early — may be unstable',
            onTap: (_) => open(const AboutScreen()),
          ),
          _SettingsEntry(
            icon: Icons.favorite_border_rounded,
            title: 'Support the app',
            subtitle: 'Buy me a coffee',
            onTap: (_) => open(const DonateScreen()),
          ),
          _SettingsEntry(
            icon: Icons.description_outlined,
            title: 'Open-source licences',
            subtitle: 'GPL-3.0, third-party notices and bundled fonts',
            onTap: (_) => openLicences(),
          ),
          _SettingsEntry(
            icon: Icons.lock_outline_rounded,
            title: 'Release signing',
            subtitle: 'Read-only signing information',
            onTap: (_) => open(const SigningInfoScreen()),
          ),
          _SettingsEntry(
            icon: Icons.code_rounded,
            title: 'Source code',
            subtitle: 'GPL-3.0 · github.com/WItE-LynX/MOVEXA',
            onTap: (_) => _launchRepo(),
          ),
        ],
      ),
    ];
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.settings, required this.palette});

  final AppSettingsController settings;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final String? path = settings.profileAvatarPath;
    final File? file =
        path != null && path.isNotEmpty && File(path).existsSync()
            ? File(path)
            : null;
    final Widget fallback = Text(
      settings.profileInitials,
      maxLines: 1,
      style: AppText.rowTitle.copyWith(
        color: palette.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface2,
        border: Border.all(color: palette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: file == null
          ? fallback
          : Image.file(
              file,
              width: 52,
              height: 52,
              cacheWidth: 156,
              fit: BoxFit.cover,
              errorBuilder: (
                BuildContext context,
                Object error,
                StackTrace? stackTrace,
              ) =>
                  fallback,
            ),
    );
  }
}

class _GroupIconBox extends StatelessWidget {
  const _GroupIconBox({required this.icon, required this.palette});

  final IconData icon;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.divider),
      ),
      child: Icon(icon, size: 20, color: palette.textPrimary),
    );
  }
}

class _SettingsGroup {
  const _SettingsGroup({
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.entries = const <_SettingsEntry>[],
    this.searchExtras = const <_SettingsEntry>[],
  });

  final String slug;
  final String title;
  final String subtitle;
  final IconData icon;
  final void Function(BuildContext context)? onTap;
  final List<_SettingsEntry> entries;
  final List<_SettingsEntry> searchExtras;

  _SettingsEntry get directEntry => _SettingsEntry(
        icon: icon,
        title: title,
        subtitle: subtitle,
        onTap: onTap!,
      );
}

class _SettingsEntry {
  const _SettingsEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final void Function(BuildContext context)? onTap;
  final Widget? trailing;
}

class _SearchBucket {
  _SearchBucket(this.group);

  final _SettingsGroup group;
  final List<_SettingsEntry> entries = <_SettingsEntry>[];
  final Set<String> _seen = <String>{};

  void add(_SettingsEntry entry) {
    if (_seen.add('${entry.title}\u0000${entry.subtitle}')) {
      entries.add(entry);
    }
  }
}

class _SettingsGroupScreen extends StatelessWidget {
  const _SettingsGroupScreen({required this.group, required this.entries});

  final _SettingsGroup group;
  final List<_SettingsEntry> entries;

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: group.title,
      body: ListView(
        key: ValueKey<String>('settings-page-${group.slug}'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          SettingsSectionLabel(group.title, icon: group.icon),
          SettingsCard(
            children: <Widget>[
              for (final _SettingsEntry entry in entries)
                SettingsTile(
                  key: ValueKey<String>('setting-${entry.title}'),
                  icon: entry.icon,
                  title: entry.title,
                  subtitle: entry.subtitle,
                  trailing: entry.trailing,
                  onTap: entry.onTap == null
                      ? null
                      : () => entry.onTap!(context),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
