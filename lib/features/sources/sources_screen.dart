import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';
import 'ecosystem_sources_screen.dart';
import 'source_browse_screen.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';
import 'stremio_addons_screen.dart';

/// S16 - Sources (CR-72).
///
/// The tab is the device's installed source shelf. Every installed extension is
/// grouped under the provider (ecosystem) it came from, with the provider name
/// the extension registered, its version, language and the per-source switch.
class SourcesScreen extends StatefulWidget {
  const SourcesScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<SourcesScreen> createState() => _SourcesScreenState();
}

enum SourceShelfKind { streaming, manga, novel }

enum _SourceFilter { all, pinned }

class _SourcesScreenState extends State<SourcesScreen> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  SourceShelfKind _kind = SourceShelfKind.streaming;
  _SourceFilter _filter = _SourceFilter.all;
  String _query = '';
  late SourceLibrary _library;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    showAppSheet<void>(
      context,
      title: 'Filter sources',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final _SourceFilter filter in _SourceFilter.values)
            ListTile(
              key: ValueKey<String>('sources-filter-${filter.name}'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                filter == _SourceFilter.all ? 'All sources' : 'Pinned only',
              ),
              trailing: _filter == filter
                  ? Icon(
                      Icons.check_rounded,
                      color: AppPalette.of(context).accent,
                    )
                  : null,
              onTap: () {
                setState(() => _filter = filter);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }

  SourceKind get _kindOf => SourceKind.values.byName(_kind.name);

  /// Installed extensions of the selected shelf, grouped by the provider they
  /// came from. Custom repositories are included through [SourceLibrary].
  List<_ProviderGroup> _groups() {
    final String query = _query.trim().toLowerCase();
    final List<_ProviderGroup> groups = <_ProviderGroup>[];
    for (final SourceEcosystem ecosystem in kSourceEcosystems) {
      final List<_InstalledSource> installed = <_InstalledSource>[];
      for (final SourceRepo repo in _library.reposFor(ecosystem)) {
        for (final SourceEntry source in repo.sources) {
          if (!_library.sourceInstalled(source)) continue;
          if (source.kind != _kindOf) continue;
          if (_filter == _SourceFilter.pinned &&
              !_library.sourcePinned(source)) {
            continue;
          }
          if (query.isNotEmpty &&
              !source.name.toLowerCase().contains(query) &&
              !(source.internalName ?? '').toLowerCase().contains(query) &&
              !(source.description ?? '').toLowerCase().contains(query) &&
              !_library
                  .extensionProvider(source)
                  .toLowerCase()
                  .contains(query) &&
              !repo.name.toLowerCase().contains(query)) {
            continue;
          }
          installed.add(_InstalledSource(source: source, repo: repo));
        }
      }
      if (installed.isNotEmpty) {
        groups.add(_ProviderGroup(ecosystem: ecosystem, sources: installed));
      }
    }
    return groups;
  }

  void _openProvider(_ProviderGroup group) {
    final SourceEcosystem ecosystem = group.ecosystem;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'source-ecosystem-${ecosystem.id}'),
        builder: (_) => ecosystem.addonStyle
            ? StremioAddonsScreen(ecosystemId: ecosystem.id)
            : EcosystemSourcesScreen(ecosystemId: ecosystem.id),
      ),
    );
  }

  void _openSource(SourceEntry source) {
    final String? path = _library.extensionPath(source);
    // Installed executable extensions always open the source browser, even if
    // the recorded plugin path is missing (older builds marked a source
    // installed without downloading its file). The browser self-heals by
    // downloading the plugin from the repository on open. Only local preview
    // placeholders, which have no extension binary, fall through to the
    // preferences sheet.
    if ((path != null && path.isNotEmpty) || !source.preview) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SourceBrowseScreen(source: source),
        ),
      );
      return;
    }
    showSourcePrefsSheet(context, library: _library, source: source);
  }

  void _toggleSource(SourceEntry source, bool value) {
    setState(() => _library.setSourceEnabled(source, value));
  }

  void _togglePin(SourceEntry source) {
    final bool pinned = !_library.sourcePinned(source);
    setState(() => _library.setSourcePinned(source, pinned));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            pinned ? 'Pinned ${source.name}' : 'Unpinned ${source.name}',
          ),
          duration: const Duration(milliseconds: 1200),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool reduceMotion = settings?.motionDisabled ?? false;
    final Duration duration = reduceMotion ? Duration.zero : AppDurations.fast;
    final List<_ProviderGroup> groups = _groups();
    final int total = groups.fold<int>(
      0,
      (int sum, _ProviderGroup group) => sum + group.sources.length,
    );
    final bool hasInstalled = total > 0;

    return Scaffold(
      key: const ValueKey<String>('sources-screen'),
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          key: const ValueKey<String>('sources-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x4,
                  AppSpacing.x3,
                  0,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Sources',
                        key: const ValueKey<String>('sources-title'),
                        style: AppText.largeTitle,
                      ),
                    ),
                    _HeaderAction(
                      key: const ValueKey<String>('sources-filter-button'),
                      icon: Icons.tune_rounded,
                      tooltip: 'Filter sources',
                      onTap: _openFilterSheet,
                    ),
                    const SizedBox(width: AppSpacing.x1),
                    _HeaderAction(
                      key: const ValueKey<String>('sources-search-button'),
                      icon: Icons.search_rounded,
                      tooltip: 'Search sources',
                      onTap: () => _searchFocus.requestFocus(),
                    ),
                    const SizedBox(width: AppSpacing.x1),
                    _HeaderAction(
                      key: const ValueKey<String>('sources-settings-button'),
                      icon: Icons.settings_outlined,
                      tooltip: 'Source settings',
                      onTap: () => AppNavigator.push(
                          context, AppRoute.s25SourceSettings),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x5,
                  AppSpacing.pageInset,
                  0,
                ),
                child: _ShelfTabs(
                  selected: _kind,
                  duration: duration,
                  onSelected: (SourceShelfKind kind) {
                    setState(() => _kind = kind);
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x4,
                  AppSpacing.pageInset,
                  0,
                ),
                child: TextField(
                  key: const ValueKey<String>('sources-search'),
                  controller: _search,
                  focusNode: _searchFocus,
                  textInputAction: TextInputAction.search,
                  onChanged: (String value) =>
                      setState(() => _query = value.trim()),
                  style: AppText.body.copyWith(color: palette.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Search sources',
                    hintStyle:
                        AppText.body.copyWith(color: palette.textTertiary),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: palette.textTertiary,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: palette.textTertiary,
                            ),
                          ),
                    filled: true,
                    fillColor: palette.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x4,
                      vertical: AppSpacing.x3,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: BorderSide(color: palette.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: BorderSide(color: palette.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: BorderSide(color: palette.accent),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x6,
                  AppSpacing.pageInset,
                  0,
                ),
                child: Row(
                  children: <Widget>[
                    Text(
                      'INSTALLED',
                      key: const ValueKey<String>('sources-installed-header'),
                      style: AppText.sectionOverline.copyWith(
                        color: palette.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$total ${total == 1 ? 'source' : 'sources'}',
                      key: const ValueKey<String>('sources-count'),
                      style: AppText.caption.copyWith(
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!hasInstalled)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    AppSpacing.x4,
                    AppSpacing.pageInset,
                    AppSizes.shellBottomInset,
                  ),
                  child: _EmptyShelf(
                    query: _query,
                    filter: _filter,
                  ),
                ),
              )
            else ...<Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x4,
                  AppSpacing.pageInset,
                  0,
                ),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (BuildContext context, int index) {
                    final _ProviderGroup group = groups[index];
                    return _ProviderGroupCard(
                      key: ValueKey<String>(
                        'sources-provider-${group.ecosystem.id}',
                      ),
                      group: group,
                      library: _library,
                      onOpenProvider: () => _openProvider(group),
                      onOpenSource: _openSource,
                      onToggle: _toggleSource,
                      onPin: _togglePin,
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSizes.shellBottomInset),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProviderGroup {
  const _ProviderGroup({required this.ecosystem, required this.sources});

  final SourceEcosystem ecosystem;
  final List<_InstalledSource> sources;
}

class _InstalledSource {
  const _InstalledSource({required this.source, required this.repo});

  final SourceEntry source;
  final SourceRepo repo;
}

class _ProviderGroupCard extends StatelessWidget {
  const _ProviderGroupCard({
    super.key,
    required this.group,
    required this.library,
    required this.onOpenProvider,
    required this.onOpenSource,
    required this.onToggle,
    required this.onPin,
  });

  final _ProviderGroup group;
  final SourceLibrary library;
  final VoidCallback onOpenProvider;
  final ValueChanged<SourceEntry> onOpenSource;
  final void Function(SourceEntry source, bool value) onToggle;
  final ValueChanged<SourceEntry> onPin;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final SourceEcosystem ecosystem = group.ecosystem;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: onOpenProvider,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x3,
                AppSpacing.x2,
                AppSpacing.x3,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.surface2,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Icon(
                      ecosystem.icon,
                      size: 21,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          ecosystem.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${group.sources.length} installed · '
                          '${ecosystem.description}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: palette.textTertiary,
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: palette.divider),
          for (int index = 0;
              index < group.sources.length;
              index++) ...<Widget>[
            if (index > 0)
              Divider(
                height: 1,
                indent: 64,
                endIndent: AppSpacing.x4,
                color: palette.divider,
              ),
            _InstalledSourceRow(
              installed: group.sources[index],
              library: library,
              onOpen: () => onOpenSource(group.sources[index].source),
              onToggle: (bool value) =>
                  onToggle(group.sources[index].source, value),
              onPin: () => onPin(group.sources[index].source),
            ),
          ],
        ],
      ),
    );
  }
}

class _InstalledSourceRow extends StatelessWidget {
  const _InstalledSourceRow({
    required this.installed,
    required this.library,
    required this.onOpen,
    required this.onToggle,
    required this.onPin,
  });

  final _InstalledSource installed;
  final SourceLibrary library;
  final VoidCallback onOpen;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final SourceEntry source = installed.source;
    final bool enabled = library.sourceEnabled(source);
    final bool pinned = library.sourcePinned(source);
    final String provider = library.extensionProvider(source);
    final bool needsSetup = source.kind == SourceKind.streaming &&
        (library.extensionPath(source) ?? '').isEmpty;
    final String version = library.sourceVersion(source);
    final List<String> meta = <String>[
      if (provider.isNotEmpty && provider != source.name) provider,
      installed.repo.name,
      source.kindLabel,
      version.startsWith('v') ? version : 'v$version',
      if (source.language.trim().isNotEmpty) source.language.toUpperCase(),
    ];

    return InkWell(
      key: ValueKey<String>('sources-installed-${source.id}'),
      onTap: onOpen,
      onLongPress: onPin,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x3,
          AppSpacing.x2,
          AppSpacing.x3,
        ),
        child: Row(
          children: <Widget>[
            SourceAvatar(
              name: source.name,
              size: 38,
              icon: source.preview ? Icons.science_outlined : null,
              iconUrl: source.iconUrl,
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          source.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (needsSetup) ...<Widget>[
                        const SizedBox(width: AppSpacing.x2),
                        SourcePill(label: 'Setup', color: palette.warning),
                      ] else if (!enabled) ...<Widget>[
                        const SizedBox(width: AppSpacing.x2),
                        SourcePill(label: 'Off', color: palette.textTertiary),
                      ],
                      if (pinned) ...<Widget>[
                        const SizedBox(width: AppSpacing.x1),
                        Icon(
                          Icons.push_pin_rounded,
                          size: 14,
                          color: palette.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    meta.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.x1),
            IconButton(
              key: ValueKey<String>('sources-installed-pin-${source.id}'),
              tooltip: pinned ? 'Unpin source' : 'Pin source',
              visualDensity: VisualDensity.compact,
              onPressed: onPin,
              icon: Icon(
                pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                size: 19,
                color: pinned ? palette.accent : palette.textTertiary,
              ),
            ),
            Transform.scale(
              scale: 0.76,
              child: Switch(
                key: ValueKey<String>('sources-installed-toggle-${source.id}'),
                value: enabled,
                onChanged: onToggle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfTabs extends StatelessWidget {
  const _ShelfTabs({
    required this.selected,
    required this.duration,
    required this.onSelected,
  });

  final SourceShelfKind selected;
  final Duration duration;
  final ValueChanged<SourceShelfKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      key: const ValueKey<String>('sources-tabs'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: <Widget>[
          for (final SourceShelfKind kind in SourceShelfKind.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: kind == selected,
                child: InkWell(
                  key: ValueKey<String>('sources-tab-${kind.name}'),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => onSelected(kind),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: AppCurves.standard,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.x2,
                    ),
                    decoration: BoxDecoration(
                      color: kind == selected
                          ? palette.accent
                          : AppColors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      switch (kind) {
                        SourceShelfKind.streaming => 'Streaming',
                        SourceShelfKind.manga => 'Manga',
                        SourceShelfKind.novel => 'Novel',
                      },
                      textAlign: TextAlign.center,
                      style: AppText.rowLabel.copyWith(
                        color: kind == selected
                            ? palette.onAccent
                            : palette.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: palette.textPrimary,
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf({required this.query, required this.filter});

  final String query;
  final _SourceFilter filter;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool searching = query.isNotEmpty;
    final String title = searching
        ? 'No matching sources'
        : filter == _SourceFilter.pinned
            ? 'No enabled sources'
            : 'No sources installed';
    final String message = searching
        ? 'Try a different search.'
        : filter == _SourceFilter.pinned
            ? 'Turn a source back on and it will appear here again.'
            : 'Install an extension from Providers and it will appear here.';

    return Center(
      key: const ValueKey<String>('sources-empty'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.surface,
              border: Border.all(color: palette.divider),
            ),
            child: Icon(
              searching ? Icons.search_off_rounded : Icons.hub_outlined,
              size: 30,
              color: palette.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.headline.copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            message,
            key: const ValueKey<String>('sources-empty-message'),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: palette.textSecondary),
          ),
          if (!searching) ...<Widget>[
            const SizedBox(height: AppSpacing.x4),
            FilledButton.tonalIcon(
              key: const ValueKey<String>('sources-open-providers'),
              onPressed: () =>
                  AppNavigator.push(context, AppRoute.s15ProvidersHub),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Open Providers'),
            ),
          ],
        ],
      ),
    );
  }
}
