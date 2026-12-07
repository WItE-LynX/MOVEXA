import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';
import '../../core/ui/page_scaffold.dart';
import 'ecosystem_sources_screen.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';
import 'stremio_addons_screen.dart';

/// S15 - Providers hub.
///
/// The hub lists the built-in MOVEXA metadata providers plus the external
/// ecosystems. External ecosystems start empty: repositories only appear after
/// the user adds one on the ecosystem page.
class ProvidersHubScreen extends StatelessWidget {
  const ProvidersHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final SourceLibrary library = SourceLibrary(settings);
    final AppPalette palette = AppPalette.of(context);
    final List<SourceEntry> enabled = library.installedSources
        .where(library.sourceEnabled)
        .toList(growable: false);
    final String activeName = enabled.isEmpty ? 'None' : enabled.first.name;

    return AppPageScaffold(
      title: 'Providers',
      bodyKey: const ValueKey<String>('providers-hub-scroll'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          _HubSummary(
            sourcesReady: library.readySourceCount,
            ecosystems: library.readyEcosystemCount,
            activeName: activeName,
            updates: library.totalUpdates,
          ),
          const SizedBox(height: AppSpacing.x5),
          for (final EcosystemGroup group in EcosystemGroup.values) ...<Widget>[
            if (_groupEcosystems(group).isNotEmpty) ...<Widget>[
              _HubSectionLabel(
                switch (group) {
                  EcosystemGroup.all => 'All',
                  EcosystemGroup.streaming => 'Streaming',
                  EcosystemGroup.mangaNovel => 'Manga & Novel',
                },
              ),
              for (final SourceEcosystem ecosystem
                  in _groupEcosystems(group))
                _EcosystemCard(
                  ecosystem: ecosystem,
                  library: library,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: RouteSettings(
                        name: 'source-ecosystem-${ecosystem.id}',
                      ),
                      builder: (_) => ecosystem.addonStyle
                          ? StremioAddonsScreen(ecosystemId: ecosystem.id)
                          : EcosystemSourcesScreen(ecosystemId: ecosystem.id),
                    ),
                  ),
                ),
            ],
          ],
          const SizedBox(height: AppSpacing.x2),
          Text(
            'External repositories are added by you. This build stores the '
            'URL locally and never fetches or installs remote code.',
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

  List<SourceEcosystem> _groupEcosystems(EcosystemGroup group) {
    return kSourceEcosystems
        .where((SourceEcosystem ecosystem) => ecosystem.group == group)
        .toList(growable: false);
  }
}

class _HubSummary extends StatelessWidget {
  const _HubSummary({
    required this.sourcesReady,
    required this.ecosystems,
    required this.activeName,
    required this.updates,
  });

  final int sourcesReady;
  final int ecosystems;
  final String activeName;
  final int updates;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          alignment: Alignment.center,
          child: const BrandMark(size: 40),
        ),
        const SizedBox(width: AppSpacing.x4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '$sourcesReady ${sourcesReady == 1 ? 'source' : 'sources'} ready',
                key: const ValueKey<String>('providers-ready-count'),
                style: AppText.headline,
              ),
              const SizedBox(height: 2),
              Text(
                '$ecosystems ${ecosystems == 1 ? 'ecosystem' : 'ecosystems'} · '
                'Active: $activeName',
                style: AppText.rowSubtitle,
              ),
              if (updates > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.x1),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.arrow_downward_rounded,
                      size: 14,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$updates ${updates == 1 ? 'update' : 'updates'} available',
                      style: AppText.caption.copyWith(
                        color: palette.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HubSectionLabel extends StatelessWidget {
  const _HubSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x1,
        AppSpacing.x3,
        AppSpacing.x1,
        AppSpacing.x2,
      ),
      child: Text(
        label.toUpperCase(),
        style: AppText.overline.copyWith(
          color: palette.textTertiary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _EcosystemCard extends StatelessWidget {
  const _EcosystemCard({
    required this.ecosystem,
    required this.library,
    required this.onTap,
  });

  final SourceEcosystem ecosystem;
  final SourceLibrary library;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int sources = ecosystem.addonStyle
        ? library.customRepoCount(ecosystem.id)
        : library.installedSourceCount(ecosystem);
    final int repos = ecosystem.addonStyle
        ? sources
        : library.installedRepoCount(ecosystem);
    final int updates = library.updateCount(ecosystem);
    final bool active = ecosystem.active && sources > 0;

    final String stats = ecosystem.addonStyle
        ? '$sources ${sources == 1 ? 'addon' : 'addons'}'
        : '$sources ${sources == 1 ? 'source' : 'sources'} · '
            '$repos ${repos == 1 ? 'repo' : 'repos'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x3),
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('provider-row-${ecosystem.id}'),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x4,
              AppSpacing.x3,
              AppSpacing.x4,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: palette.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Icon(
                    ecosystem.icon,
                    size: 26,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              ecosystem.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.rowTitle.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (active) ...<Widget>[
                            const SizedBox(width: AppSpacing.x2),
                            const SourcePill(label: 'Active'),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ecosystem.description,
                        style: AppText.rowSubtitle,
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              stats,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: palette.textTertiary,
                              ),
                            ),
                          ),
                          if (updates > 0) ...<Widget>[
                            Text(
                              ' · ',
                              style: AppText.caption.copyWith(
                                color: palette.textTertiary,
                              ),
                            ),
                            Text(
                              '$updates updates',
                              style: AppText.caption.copyWith(
                                color: palette.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.x3),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 24,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
