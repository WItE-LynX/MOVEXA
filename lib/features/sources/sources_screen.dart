import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';

/// S16 - Sources (CR-72).
///
/// The tab is a visual shell for the user's own source library. No
/// repository, provider, extension or network catalogue is bundled, so the
/// pinned list is intentionally empty until the user adds a source in a
/// future build. Streaming, Manga and Novel share the same local shelf.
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

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool reduceMotion = settings?.motionDisabled ?? false;
    final Duration duration = reduceMotion ? Duration.zero : AppDurations.fast;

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
                      onTap: () =>
                          AppNavigator.push(context, AppRoute.s25SourceSettings),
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
                      'PINNED',
                      key: const ValueKey<String>('sources-pinned-header'),
                      style: AppText.sectionOverline.copyWith(
                        color: palette.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '0 sources',
                      style: AppText.caption.copyWith(
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
            ? 'No pinned sources'
            : 'No sources yet';
    final String message = searching
        ? 'Try a different search.'
        : 'More ways to add your own sources are coming.';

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
        ],
      ),
    );
  }
}
