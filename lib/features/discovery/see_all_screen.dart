import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/content/rail_catalogue.dart';
import '../../core/network/artwork_cache.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/prefetching_list.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../detail/title_detail_screen.dart';

/// S11 - See all.
///
/// CR-59: a narrow, vertically scrolling option pane on the left and a lazy
/// result grid on the right. Rails with no chips keep a full-width grid. The
/// chosen option and the universal filters persist for this page while the app
/// runs; the top-right Filters button carries the active count.
class SeeAllScreen extends StatefulWidget {
  const SeeAllScreen({
    super.key,
    required this.title,
    required this.entries,
    this.initialFilters = const ContentFilters(),
    this.type,
    this.railId,
    this.filterKey,
  });

  final String title;
  final List<CatalogueEntry> entries;
  final ContentFilters initialFilters;
  final ContentType? type;

  /// When set, the page shows that rail's own option list.
  final String? railId;

  /// Stable in-memory key so reopening this page restores its filters.
  final String? filterKey;

  @override
  State<SeeAllScreen> createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  late ContentFilters _filters = _initialFilters();
  late String? _segmentId = _initialSegmentId();

  ContentType? get _type {
    if (widget.type != null) return widget.type;
    final Set<ContentType> types =
        widget.entries.map((CatalogueEntry entry) => entry.contentType).toSet();
    return types.length == 1 ? types.single : null;
  }

  ContentFilters _initialFilters() {
    final String? key = widget.filterKey;
    if (key == null) return widget.initialFilters;
    return ContentFilterSession.read(key) ?? widget.initialFilters;
  }

  String? _initialSegmentId() {
    final ContentType? type = _type;
    final String? railId = widget.railId;
    if (type == null || railId == null) return null;
    return RailFilterStore.selectedIdFor(type, railId);
  }

  void _setFilters(ContentFilters next) {
    setState(() => _filters = next);
    final String? key = widget.filterKey;
    if (key != null) ContentFilterSession.write(key, next);
  }

  void _resetFilters() => _setFilters(const ContentFilters());

  void _selectChip(RailChip chip) {
    final ContentType? type = _type;
    final String? railId = widget.railId;
    setState(() => _segmentId = chip.id);
    if (type != null && railId != null) {
      RailFilterStore.select(type, railId, chip.id);
    }
  }

  Future<void> _openFilters(List<CatalogueEntry> entries) async {
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: entries,
      type: _type,
      title: 'Filter ${widget.title}',
      presetKey: 'seeall:${widget.title}',
    );
    if (!mounted || result == null) return;
    _setFilters(result);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final Set<String> saved =
        settings.libraryEntries.map((entry) => entry.titleId).toSet();
    // Any source (Home row, genre grid or a future list) passes through the
    // same Kids Mode gate.
    final List<CatalogueEntry> base = settings.profileKidsMode
        ? widget.entries
            .where((CatalogueEntry entry) => !entry.title.adultRated)
            .toList(growable: false)
        : widget.entries;
    final ContentType? type = _type;
    final String? railId = widget.railId;
    final DateTime now = DateTime.now();
    final List<RailChip> chips = type == null || railId == null
        ? const <RailChip>[]
        : availableRailChipsFor(
            type,
            railId,
            base.map((CatalogueEntry entry) => entry.title),
            now: now,
          );
    RailChip? selectedChip;
    if (chips.isNotEmpty) {
      selectedChip = chips.firstWhere(
        (RailChip chip) => chip.id == _segmentId,
        orElse: () => chips.first,
      );
    }
    final List<CatalogueEntry> visible =
        selectedChip == null || selectedChip.isAll
            ? base
            : base
                .where(
                  (CatalogueEntry entry) =>
                      selectedChip!.matches(entry.title, now: now),
                )
                .toList(growable: false);
    final List<CatalogueEntry> filtered =
        applyContentFilters(visible, _filters, now: now);

    return AppPageScaffold(
      key: const ValueKey<String>('see-all-screen'),
      title: widget.title,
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
      body: LocalLoader(
        child: base.isEmpty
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
                  if (chips.length > 1)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.seeAllSideMargin,
                          0,
                          AppSizes.seeAllSideMargin,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox(
                              width: (MediaQuery.sizeOf(context).width * 0.30)
                                  .clamp(
                                96.0,
                                AppSizes.seeAllOptionPaneWidth,
                              ),
                              child: _SeeAllOptionPane(
                                chips: chips,
                                selectedId: selectedChip?.id ?? chips.first.id,
                                onSelected: _selectChip,
                              ),
                            ),
                            const SizedBox(width: AppSizes.seeAllOptionGap),
                            Expanded(
                              child: _resultsPane(
                                context,
                                settings,
                                visible,
                                filtered,
                                saved,
                                filterBarPadding: EdgeInsets.zero,
                                gridHorizontalPadding: 0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: _resultsPane(
                        context,
                        settings,
                        visible,
                        filtered,
                        saved,
                        filterBarPadding: null,
                        gridHorizontalPadding: AppSizes.seeAllSideMargin,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _resultsPane(
    BuildContext context,
    AppSettingsController settings,
    List<CatalogueEntry> visible,
    List<CatalogueEntry> filtered,
    Set<String> saved, {
    required EdgeInsets? filterBarPadding,
    required double gridHorizontalPadding,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: filterBarPadding ?? EdgeInsets.zero,
          child: ContentFilterBar(
            filters: _filters,
            count: filtered.length,
            onChanged: _setFilters,
            onOpen: () => _openFilters(visible),
            showOpenButton: false,
          ),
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
                  onAction: _resetFilters,
                )
              : _grid(
                  context, settings, filtered, saved, gridHorizontalPadding),
        ),
      ],
    );
  }

  Widget _grid(
    BuildContext context,
    AppSettingsController settings,
    List<CatalogueEntry> entries,
    Set<String> saved,
    double horizontalPadding,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth < 480 ? 2 : 3;
        return PrefetchingList(
          urls: <String?>[
            for (final CatalogueEntry entry in entries) entry.title.posterUrl,
          ],
          cacheWidth: ArtworkCache.decodeWidth(
            context,
            AppSizes.seeAllPosterWidth,
          ),
          cacheHeight: ArtworkCache.decodeWidth(
            context,
            AppSizes.seeAllPosterHeight,
            max: 720,
          ),
          signature: 'see-all-${entries.length}-'
              '${entries.isEmpty ? '' : entries.first.id}-'
              '${entries.isEmpty ? '' : entries.last.id}-$columns',
          child: GridView.builder(
            scrollCacheExtent: ScrollCacheExtent.pixels(600),
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.x2,
              horizontalPadding,
              AppSpacing.x8,
            ),
            itemCount: entries.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSizes.seeAllGap,
              mainAxisSpacing: AppSizes.gridRowSpacing,
              childAspectRatio: 0.47,
            ),
            itemBuilder: (BuildContext context, int index) {
              final CatalogueEntry entry = entries[index];
              final double? progress =
                  settings.progressForTitle(entry.id)?.percent;
              return CataloguePoster(
                key: ValueKey<String>('see-all-${entry.id}'),
                entry: entry,
                saved: saved.contains(entry.id),
                progress:
                    progress != null && progress >= 0.05 && progress <= 0.95
                        ? progress
                        : null,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(name: 's29'),
                      builder: (_) => TitleDetailScreen(
                        entry: entry,
                        resumeProgress: settings.progressForTitle(entry.id),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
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
    type: type,
    filterKey: 's11:${type.name}:genre:$genre',
  );
}

/// CR-59: the narrow left pane. Labels wrap to two lines, the selected row
/// keeps a quiet accent indicator, and only the indicator/background animate.
class _SeeAllOptionPane extends StatelessWidget {
  const _SeeAllOptionPane({
    required this.chips,
    required this.selectedId,
    required this.onSelected,
  });

  final List<RailChip> chips;
  final String selectedId;
  final ValueChanged<RailChip> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.x8),
      itemCount: chips.length,
      itemBuilder: (BuildContext context, int index) {
        final RailChip chip = chips[index];
        final bool selected = chip.id == selectedId;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.x1),
          child: Material(
            color: palette.surface2.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(AppSizes.seeAllRadius),
            child: InkWell(
              key: ValueKey<String>('see-all-option-${chip.id}'),
              borderRadius: BorderRadius.circular(AppSizes.seeAllRadius),
              onTap: () => onSelected(chip),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(
                  minHeight: AppSizes.seeAllOptionRowHeight,
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.x2,
                  horizontal: AppSpacing.x2,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? palette.surface2
                      : palette.surface2.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(AppSizes.seeAllRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      width: 3,
                      height: selected ? 24 : 0,
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.accent
                            : palette.accent.withValues(alpha: 0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Text(
                        chip.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: selected
                              ? palette.textPrimary
                              : palette.textSecondary,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
