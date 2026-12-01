import 'package:flutter/material.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../detail/title_detail_screen.dart';

/// S11 - See all.
///
/// Full 3-column grid for a Home row or a genre selection. The originating
/// title stays in the app bar. CR-29 adds the shared filter sheet, removable
/// active chips, Reset and an explicit filtered empty state.
class SeeAllScreen extends StatefulWidget {
  const SeeAllScreen({
    super.key,
    required this.title,
    required this.entries,
    this.initialFilters = const ContentFilters(),
  });

  final String title;
  final List<CatalogueEntry> entries;
  final ContentFilters initialFilters;

  @override
  State<SeeAllScreen> createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  late ContentFilters _filters = widget.initialFilters;

  Future<void> _openFilters(List<CatalogueEntry> entries) async {
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: entries,
      title: 'Filter ${widget.title}',
    );
    if (!mounted || result == null) return;
    setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Set<String> saved =
        settings.libraryEntries.map((entry) => entry.titleId).toSet();
    // Any source (Home row, genre grid or a future list) passes through the
    // same Kids Mode gate.
    final List<CatalogueEntry> visible = settings.profileKidsMode
        ? widget.entries
            .where((CatalogueEntry entry) => !entry.title.adultRated)
            .toList(growable: false)
        : widget.entries;
    final List<CatalogueEntry> filtered =
        applyContentFilters(visible, _filters, now: DateTime.now());

    return Scaffold(
      key: const ValueKey<String>('see-all-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: Text(widget.title),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('see-all-filter'),
            tooltip: 'Filters',
            onPressed: visible.isEmpty ? null : () => _openFilters(visible),
            icon: Badge(
              isLabelVisible: _filters.activeCount > 0,
              label: Text('${_filters.activeCount}'),
              child: const Icon(Icons.tune_rounded),
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
        ],
      ),
      body: LocalLoader(
        child: visible.isEmpty
            ? const AppEmptyView(
                icon: Icons.grid_off_rounded,
                title: 'Nothing to show',
                message: 'This local row has no titles. Try another row or '
                    'switch the content type.',
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: AppSpacing.x2),
                  ContentFilterBar(
                    filters: _filters,
                    count: filtered.length,
                    onChanged: (ContentFilters next) =>
                        setState(() => _filters = next),
                    onOpen: () => _openFilters(visible),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? AppEmptyView(
                            icon: Icons.filter_alt_off_rounded,
                            title: 'No titles match these filters',
                            message: 'Reset the filters to see all '
                                '${visible.length} local '
                                '${visible.length == 1 ? 'title' : 'titles'}.',
                            actionLabel: 'Reset filters',
                            onAction: () =>
                                setState(() => _filters = const ContentFilters()),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              AppSizes.seeAllSideMargin,
                              AppSpacing.x2,
                              AppSizes.seeAllSideMargin,
                              AppSpacing.x8,
                            ),
                            itemCount: filtered.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: AppSizes.seeAllGap,
                              mainAxisSpacing: AppSizes.gridRowSpacing,
                              childAspectRatio: 0.47,
                            ),
                            itemBuilder:
                                (BuildContext context, int index) {
                              final CatalogueEntry entry = filtered[index];
                              final double? progress =
                                  settings.progressForTitle(entry.id)?.percent;
                              return CataloguePoster(
                                key: ValueKey<String>(
                                  'see-all-${entry.id}',
                                ),
                                entry: entry,
                                saved: saved.contains(entry.id),
                                progress: progress != null &&
                                        progress >= 0.05 &&
                                        progress <= 0.95
                                    ? progress
                                    : null,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      settings:
                                          const RouteSettings(name: 's29'),
                                      builder: (_) => TitleDetailScreen(
                                        entry: entry,
                                        resumeProgress: settings
                                            .progressForTitle(entry.id),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Builds a See-all grid for a genre inside one content type.
SeeAllScreen seeAllForGenre(
  String genre,
  ContentType type, {
  ContentFilters filters = const ContentFilters(),
}) {
  final List<CatalogueEntry> entries =
      MockCatalogue.forGenre(genre, type: type);
  return SeeAllScreen(
    title: '$genre · ${type.label}',
    entries: entries,
    initialFilters: filters,
  );
}
