import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/services/app_cache.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import 'appearance_screen.dart';
import 'content_language_screen.dart';

/// S41 - App preferences (CR-43).
///
/// Startup, accessibility, storage and privacy switches that are not owned by
/// a more specific page. No row is stored-only: startup is applied after
/// Who's watching, the accessibility switches rebuild the theme, and cache
/// clear measures real decoded-image and temporary bytes.
class AppPreferencesScreen extends StatefulWidget {
  const AppPreferencesScreen({super.key});

  @override
  State<AppPreferencesScreen> createState() => _AppPreferencesScreenState();
}

class _AppPreferencesScreenState extends State<AppPreferencesScreen> {
  static const List<String> _keys = <String>[
    'app.startupType',
    'app.startTab',
    'app.startTab.last',
    'app.largeTapTargets',
    'app.highContrast',
    'app.boldText',
    'app.cacheSize',
  ];

  late Future<int> _cacheFuture;

  @override
  void initState() {
    super.initState();
    _cacheFuture = AppCache.totalBytes();
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: screen.runtimeType.toString()),
        builder: (_) => screen,
      ),
    );
  }

  Future<void> _clearCache() async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear cache?',
      message: 'Decoded images and this app\'s temporary files are removed. '
          'Library, lists, history and settings are unchanged.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed) return;
    final int freed = await AppCache.clear();
    if (!mounted) return;
    setState(() => _cacheFuture = AppCache.totalBytes());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Freed ${AppCache.formatBytes(freed)}')),
      );
  }

  Future<void> _clearSearches(AppSettingsController settings) async {
    final int count = settings.recentSearches.length;
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear recent searches?',
      message: count == 0
          ? 'There are no recent searches on this device.'
          : '$count recent ${count == 1 ? 'search' : 'searches'} are removed '
              'from this device. Your library and lists are unchanged.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed) return;
    settings.clearRecentSearches();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Recent searches cleared')));
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    String pref(String key, String fallback) =>
        settings.getPref<String>(key, fallback);
    bool flag(String key, bool fallback) =>
        settings.getPref<bool>(key, fallback);

    return AppPageScaffold(
      title: 'App preferences',
      body: ListView(
        key: const ValueKey<String>('app-preferences-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const SettingsSectionLabel('Startup'),
          SettingsCard(
            children: <Widget>[
              SettingsSelectTile<String>(
                key: const ValueKey<String>('app-startup-type'),
                icon: Icons.category_outlined,
                title: 'Default content type',
                subtitle: 'Applied after Who’s watching on a cold start',
                sheetTitle: 'Default content type',
                options: const <SettingsChoiceOption<String>>[
                  SettingsChoiceOption<String>(
                    value: 'Remember last',
                    title: 'Remember last',
                    subtitle: 'Keep the type used on the previous launch',
                  ),
                  SettingsChoiceOption<String>(
                    value: 'Movies & Series',
                    title: 'Movies & Series',
                  ),
                  SettingsChoiceOption<String>(value: 'Anime', title: 'Anime'),
                  SettingsChoiceOption<String>(value: 'Manga', title: 'Manga'),
                  SettingsChoiceOption<String>(
                    value: 'Novels',
                    title: 'Novels',
                  ),
                ],
                value: pref('app.startupType', 'Remember last'),
                onChanged: (String value) =>
                    settings.setPrefString('app.startupType', value),
              ),
              SettingsSelectTile<String>(
                key: const ValueKey<String>('app-start-tab'),
                icon: Icons.space_dashboard_outlined,
                title: 'Default tab',
                subtitle: 'Dock tab selected on launch',
                sheetTitle: 'Default tab',
                options: const <SettingsChoiceOption<String>>[
                  SettingsChoiceOption<String>(
                    value: 'Remember last',
                    title: 'Remember last',
                    subtitle: 'Keep the tab used on the previous launch',
                  ),
                  SettingsChoiceOption<String>(value: 'Home', title: 'Home'),
                  SettingsChoiceOption<String>(
                    value: 'My List',
                    title: 'My List',
                  ),
                  SettingsChoiceOption<String>(
                    value: 'Sources',
                    title: 'Sources',
                  ),
                  SettingsChoiceOption<String>(
                    value: 'Profile',
                    title: 'Profile',
                  ),
                ],
                value: pref('app.startTab', 'Remember last'),
                onChanged: (String value) =>
                    settings.setPrefString('app.startTab', value),
              ),
            ],
          ),
          const SettingsSectionLabel('Accessibility'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('app-large-tap-targets'),
                icon: Icons.touch_app_outlined,
                title: 'Larger tap targets',
                subtitle: 'Adds padding to buttons and list rows',
                value: flag('app.largeTapTargets', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.largeTapTargets', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-high-contrast'),
                icon: Icons.contrast_rounded,
                title: 'High contrast',
                subtitle: 'Stronger secondary text and dividers',
                value: flag('app.highContrast', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.highContrast', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-bold-text'),
                icon: Icons.format_bold_rounded,
                title: 'Bold text',
                subtitle: 'Heavier text throughout the app',
                value: flag('app.boldText', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.boldText', value),
              ),
              SettingsTile(
                icon: Icons.accessibility_new_rounded,
                title: 'Motion and text size',
                subtitle:
                    '${settings.reduceMotion ? 'Reduced motion' : 'Motion on'} '
                    '· Text ${(settings.textScale * 100).round()}%',
                onTap: () => _push(context, const AppearanceScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('Privacy'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('app-incognito'),
                icon: Icons.visibility_off_outlined,
                title: 'Incognito',
                subtitle: 'Do not write history while browsing',
                value: settings.incognito,
                onChanged: settings.setIncognito,
              ),
              SettingsTile(
                key: const ValueKey<String>('app-clear-searches'),
                icon: Icons.delete_sweep_outlined,
                title: 'Clear search history',
                subtitle: '${settings.recentSearches.length} recent searches',
                onTap: () => _clearSearches(settings),
              ),
            ],
          ),
          const SettingsSectionLabel('Storage'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'app-cache-size',
                title: 'Cache limit',
                subtitle: 'Decoded image cache budget',
                options: const <String>['256 MB', '512 MB', '1 GB', '2 GB'],
                value: pref('app.cacheSize', '512 MB'),
                onChanged: (String value) =>
                    settings.setPrefString('app.cacheSize', value),
              ),
              FutureBuilder<int>(
                future: _cacheFuture,
                builder: (
                  BuildContext context,
                  AsyncSnapshot<int> snapshot,
                ) {
                  final String size = snapshot.hasData
                      ? AppCache.formatBytes(snapshot.data!)
                      : 'Measuring…';
                  return SettingsTile(
                    key: const ValueKey<String>('app-clear-cache'),
                    icon: Icons.cleaning_services_outlined,
                    title: 'Clear cache',
                    subtitle: '$size on this device',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _clearCache,
                  );
                },
              ),
            ],
          ),
          const SettingsSectionLabel('Language'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.translate_rounded,
                title: 'Content language',
                subtitle: '${settings.contentLanguage} · badges and suffixes',
                onTap: () => _push(context, const ContentLanguageScreen()),
              ),
            ],
          ),
          SettingsResetButton(
            onReset: () => settings.resetPrefs(_keys),
            message: 'App preferences return to their defaults.',
          ),
          Text(
            'Current type: ${settings.contentType.label}. Interface sounds, '
            'app lock and extra UI languages are not included in this build.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x2),
        ],
      ),
    );
  }
}

/// Four-option cache budget. Four labels fit the segmented control at the
/// phone width; the startup choices use [SettingsSelectTile] instead.
class _SegmentedPref extends StatelessWidget {
  const _SegmentedPref({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppText.rowLabel),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.x3),
          SettingsSegmented<String>(
            key: ValueKey<String>(keyName),
            options: <SettingsSegmentedOption<String>>[
              for (final String option in options)
                SettingsSegmentedOption<String>(option, option),
            ],
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
