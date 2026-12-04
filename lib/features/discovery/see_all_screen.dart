import 'package:flutter/material.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/content/rail_catalogue.dart';
import '../../core/network/artwork_cache.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/prefetching_list.dart';
import '../../core/ui/rail_segment_bar.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../detail/title_detail_screen.dart';

/// S11 - See all.
///
/// Full 3-column grid for a Home row or a genre selection. The originating
/// title stays in the app bar. CR-39 adds the type-aware facet sheet,
/// removable active chips, Reset and an explicit filtered empty state. CR-40
/// adds the rail's own segment chips and remembers them in session memory.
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

  /// When set, the page shows the same segment chips as the Home rail.
  final String? railId;

  /// Stable in-memory key so reopening this page restores its filters.
  final String? filterKey;

  @override
  State<SeeAllScreen> createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  late ContentFilters _filters = _initialFilters();
  late String _segmentId = _initialSegmentId();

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

  String _initialSegmentId() {
    final ContentType? type = _type;
    final String? railId = widget.railId;
    if (type == null || railId == null) return 'mix';
    return RailFilterStore.segmentIdFor(type, railId);
  }

  void _setFilters(ContentFilters next) {
    setState(() => _filters = next);
    final String? key = widget.filterKey;
    if (key != null) ContentFilterSession.write(key, next);
  }

  void _resetFilters() => _setFilters(const ContentFilters());

  void _selectSegment(RailSegment segment) {
    final ContentType? type = _type;
    final String? railId = widget.railId;
    setState(() => _segmentId = segment.id);
    if (type != null && railId != null) {
      RailFilterStore.select(type, railId, segment.id);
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
    final List<RailSegment> segments = type == null || railId == null
        ? const <RailSegment>[]
        : railSegmentsFor(type)
            .where(
              (RailSegment segment) => base.any(
                (CatalogueEntry entry) => segment.matches(entry.title),
              ),
            )
            .toList(growable: false);
    RailSegment? segment;
    if (segments.isNotEmpty) {
      segment = segments.firstWhere(
        (RailSegment value) => value.id == _segmentId,
        orElse: () => segments.first,
      );
    }
    final List<CatalogueEntry> visible = segment == null || segment.isMix
        ? base
        : base
            .where(
              (CatalogueEntry entry) => segment!.matches(entry.title),
            )
            .toList(growable: false);
    final List<CatalogueEntry> filtered =
        applyContentFilters(visible, _filters, now: DateTime.now());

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
                  if (segments.length > 1) ...<Widget>[
                    RailSegmentBar(
                      segments: segments,
                      selectedId: segment!.id,
                      onSelected: _selectSegment,
                      keyPrefix: 'see-all-segment',
                    ),
                    const SizedBox(height: AppSpacing.x1),
                  ],
                  ContentFilterBar(
                    filters: _filters,
                    count: filtered.length,
                    onChanged: _setFilters,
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
                            onAction: _resetFilters,
                          )
                        : PrefetchingList(
                            urls: <String?>[
                              for (final CatalogueEntry entry in filtered)
                                entry.title.posterUrl,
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
                            signature: 'see-all-${filtered.length}-'
                                '${filtered.isEmpty ? '' : filtered.first.id}-'
                                '${filtered.isEmpty ? '' : filtered.last.id}',
                            child: GridView.builder(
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
                              itemBuilder: (BuildContext context, int index) {
                                final CatalogueEntry entry = filtered[index];
                                final double? progress = settings
                                    .progressForTitle(entry.id)
                                    ?.percent;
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
    type: type,
    filterKey: 's11:${type.name}:genre:$genre',
  );
}
