import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import 'source_library.dart';
import 'source_widgets.dart';

/// S25 - Source settings.
///
/// The page mirrors the reference hierarchy: Providers, Source Priority,
/// Streaming region, Source health and the two update switches. Everything is
/// local; the page never fetches a repository or installs remote code.
class SourceSettingsScreen extends StatefulWidget {
  const SourceSettingsScreen({super.key});

  @override
  State<SourceSettingsScreen> createState() => _SourceSettingsScreenState();
}

class _SourceSettingsScreenState extends State<SourceSettingsScreen> {
  Future<void> _pickRegion(SourceLibrary library) async {
    final String? region = await showSourceRegionSheet(
      context,
      selected: library.region,
    );
    if (region == null || !mounted) return;
    library.setRegion(region);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Streaming region set to $region')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final SourceLibrary library = SourceLibrary(settings);
    final AppPalette palette = AppPalette.of(context);

    return AppPageScaffold(
      title: 'Sources',
      bodyKey: const ValueKey<String>('source-settings-scroll'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Text(
            'Manage providers, Auto Resolve order and source health. '
            'Every choice is stored on this device.',
            style: AppText.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.x4),
          SettingsCard(
            children: <Widget>[
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-providers'),
                icon: Icons.dns_rounded,
                accent: true,
                title: 'Providers',
                subtitle: '${library.readySourceCount} enabled',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s15ProvidersHub),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-priority'),
                icon: Icons.sort_rounded,
                title: 'Source Priority',
                subtitle: 'Order Auto Resolve tries sources in',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s27SourcePriority),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-smart-priority'),
                icon: Icons.auto_awesome_rounded,
                title: 'Smart priority',
                subtitle: 'Put the source with the most audio and subs first',
                trailing: Switch(
                  key: const ValueKey<String>('source-smart-priority-switch'),
                  value: library.smartPriority,
                  onChanged: (bool value) => setState(
                    () => library.setSmartPriority(value),
                  ),
                ),
                onTap: () => setState(
                  () => library.setSmartPriority(!library.smartPriority),
                ),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-auto-resolve'),
                icon: Icons.travel_explore_rounded,
                title: 'Auto Resolve on open',
                subtitle: 'Search installed sources when a title page opens',
                trailing: Switch(
                  key: const ValueKey<String>('source-auto-resolve-switch'),
                  value: library.autoResolveOnOpen,
                  onChanged: (bool value) => setState(
                    () => library.setAutoResolveOnOpen(value),
                  ),
                ),
                onTap: () => setState(
                  () =>
                      library.setAutoResolveOnOpen(!library.autoResolveOnOpen),
                ),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-region'),
                icon: Icons.public_rounded,
                title: 'Streaming region',
                subtitle:
                    "Which country's catalogue to show · ${library.region}",
                onTap: () => _pickRegion(library),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-health'),
                icon: Icons.health_and_safety_outlined,
                title: 'Source health',
                subtitle: 'Test which sources are working',
                onTap: () =>
                    AppNavigator.push(context, AppRoute.s28SourceHealth),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-updates'),
                icon: Icons.sync_rounded,
                title: 'Source updates',
                subtitle: 'Notify when installed sources have updates',
                trailing: Switch(
                  key: const ValueKey<String>('source-updates-switch'),
                  value: library.sourceUpdates,
                  onChanged: (bool value) =>
                      setState(() => library.setSourceUpdates(value)),
                ),
                onTap: () => setState(
                  () => library.setSourceUpdates(!library.sourceUpdates),
                ),
              ),
              _SourceSettingTile(
                key: const ValueKey<String>('source-settings-auto-update'),
                icon: Icons.autorenew_rounded,
                title: 'Auto-update extensions',
                subtitle: 'Update installed sources automatically',
                trailing: Switch(
                  key: const ValueKey<String>('source-auto-update-switch'),
                  value: library.autoUpdateExtensions,
                  onChanged: (bool value) => setState(
                    () => library.setAutoUpdateExtensions(value),
                  ),
                ),
                onTap: () => setState(
                  () => library.setAutoUpdateExtensions(
                    !library.autoUpdateExtensions,
                  ),
                ),
              ),
            ],
          ),
          InfoBanner(
            message: library.autoUpdateExtensions
                ? 'Auto-update is on. Repository manifests are refreshed when '
                    'an ecosystem opens. Installed CloudStream and Mihon '
                    'extensions run locally inside MOVEXA.'
                : 'Repository manifests are fetched to list sources. A '
                    'CloudStream or Mihon extension is downloaded and run '
                    'locally only after you install it.',
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Auto Resolve tries sources in priority order and stops at the '
            'first source that has the title.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(
              color: palette.textTertiary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceSettingTile extends StatelessWidget {
  const _SourceSettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.accent = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = accent ? palette.accent : palette.textSecondary;
    return SettingsTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: accent
              ? palette.accent.withValues(alpha: 0.14)
              : palette.surface2,
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(
            color: accent
                ? palette.accent.withValues(alpha: 0.22)
                : palette.divider,
          ),
        ),
        child: Icon(icon, size: 19, color: tone),
      ),
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      scaleTitleDown: trailing != null,
    );
  }
}
