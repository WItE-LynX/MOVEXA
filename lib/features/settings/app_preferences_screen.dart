import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import 'appearance_screen.dart';
import 'content_language_screen.dart';

/// S41 — App preferences (CR-34).
///
/// Startup, accessibility, sounds, storage and privacy switches that are not
/// owned by a more specific page. Every value persists; platform-level items
/// are stored and labelled “wired later” where the platform hook is absent.
class AppPreferencesScreen extends StatelessWidget {
  const AppPreferencesScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: screen.runtimeType.toString()),
        builder: (_) => screen,
      ),
    );
  }

  static const List<String> _keys = <String>[
    'app.startupType',
    'app.startTab',
    'app.kidsDefault',
    'app.sounds',
    'app.uiLanguage',
    'app.largeTapTargets',
    'app.highContrast',
    'app.boldText',
    'app.appLock',
    'app.cacheSize',
  ];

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
              _SegmentedPref(
                keyName: 'app-startup-type',
                title: 'Default content type',
                subtitle: 'What opens after Who’s watching',
                options: const <String>[
                  'Remember last',
                  'Movies & Series',
                  'Anime',
                  'Manga',
                  'Novels',
                ],
                value: pref('app.startupType', 'Remember last'),
                onChanged: (String value) =>
                    settings.setPrefString('app.startupType', value),
              ),
              _SegmentedPref(
                keyName: 'app-start-tab',
                title: 'Default tab',
                subtitle: 'Dock tab selected on launch',
                options: const <String>[
                  'Remember last',
                  'Home',
                  'Search',
                  'My List',
                  'Profile',
                ],
                value: pref('app.startTab', 'Remember last'),
                onChanged: (String value) =>
                    settings.setPrefString('app.startTab', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-kids-default'),
                icon: Icons.child_care_rounded,
                title: 'Kids Mode by default',
                subtitle: 'Applies to newly created profiles only',
                value: flag('app.kidsDefault', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.kidsDefault', value),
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
                subtitle: 'Adds breathing room around small controls',
                value: flag('app.largeTapTargets', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.largeTapTargets', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-high-contrast'),
                icon: Icons.contrast_rounded,
                title: 'High contrast',
                subtitle: 'Stronger text and divider contrast',
                value: flag('app.highContrast', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.highContrast', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-bold-text'),
                icon: Icons.format_bold_rounded,
                title: 'Bold text',
                subtitle: 'Heavier body text throughout the app',
                value: flag('app.boldText', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.boldText', value),
              ),
              SettingsTile(
                icon: Icons.accessibility_new_rounded,
                title: 'Reduce motion and text scale',
                subtitle:
                    '${settings.reduceMotion ? 'Reduced motion' : 'Motion on'} '
                    '· Text ${(settings.textScale * 100).round()}%',
                onTap: () => _push(context, const AppearanceScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('Sounds & privacy'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('app-sounds'),
                icon: Icons.volume_up_outlined,
                title: 'Interface sounds',
                subtitle: 'Off by default · stored now, wired later',
                value: flag('app.sounds', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.sounds', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-lock'),
                icon: Icons.fingerprint_rounded,
                title: 'App lock on exit',
                subtitle:
                    'Stored now · needs platform biometrics (wired later)',
                value: flag('app.appLock', false),
                onChanged: (bool value) =>
                    settings.setPrefBool('app.appLock', value),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('app-incognito'),
                icon: Icons.visibility_off_outlined,
                title: 'Incognito',
                subtitle: 'Do not write history while browsing',
                value: settings.incognito,
                onChanged: settings.setIncognito,
              ),
            ],
          ),
          const SettingsSectionLabel('Storage'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'app-cache-size',
                title: 'Cache limit',
                subtitle: 'Local image and metadata cache',
                options: const <String>['256 MB', '512 MB', '1 GB', '2 GB'],
                value: pref('app.cacheSize', '512 MB'),
                onChanged: (String value) =>
                    settings.setPrefString('app.cacheSize', value),
              ),
              SettingsTile(
                icon: Icons.cleaning_services_outlined,
                title: 'Clear cache',
                subtitle: 'Settings-only counter · no files are deleted here',
                onTap: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(content: Text('Cache cleared (local UI)')),
                    );
                },
              ),
              SettingsTile(
                icon: Icons.delete_sweep_outlined,
                title: 'Clear search history',
                subtitle: '${settings.recentSearches.length} recent searches',
                onTap: () => settings.clearRecentSearches(),
              ),
            ],
          ),
          const SettingsSectionLabel('Language'),
          SettingsCard(
            children: <Widget>[
              _SegmentedPref(
                keyName: 'app-ui-language',
                title: 'App UI language',
                subtitle: 'Spec only · English is the only bundled UI language',
                options: const <String>['English'],
                value: pref('app.uiLanguage', 'English'),
                onChanged: (String value) =>
                    settings.setPrefString('app.uiLanguage', value),
              ),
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
            'Wired later: interface sounds, biometric app lock and real cache '
            'clearing need platform hooks that are not part of this build.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Current type: ${settings.contentType.label}',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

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
