import 'dart:async';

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
import '../home/models/home_models.dart';
import '../metadata/data/metadata_service.dart';
import '../metadata/data/tmdb_queries.dart';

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
    this.remote = false,
    this.tmdbChipId,
    this.remoteGenre,
  });

  final String title;
  final List<CatalogueEntry> entries;
  final ContentFilters initialFilters;
  final ContentType? type;

  /// When set, the page shows that rail's own option list.
  final String? railId;

  /// Stable in-memory key so reopening this page restores its filters.
  final String? filterKey;

  /// Batch A6 CR-74: when true, See All queries TMDB through
  /// [MetadataService.browse] and keeps the CR-59 two-pane layout.
  final bool remote;
  final String? tmdbChipId;
  final String? remoteGenre;

  @override
  State<SeeAllScreen> createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  late ContentFilters _filters = _initialFilters();
  late String? _segmentId = _initialSegmentId();

  /// CR-74 remote state. The local path below is unchanged; this list simply
  /// replaces the passed SAMPLE entries when the page was opened live.
  final List<CatalogueEntry> _remoteEntries = <CatalogueEntry>[];
  bool _remoteStarted = false;
  bool _remoteLoading = false;
  bool _remoteLoadingMore = false;
  bool _remoteHasMore = true;
  int _remotePage = 0;
  int _remoteRequest = 0;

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
    if (widget.remote) {
      if (widget.tmdbChipId != null) return widget.tmdbChipId;
      if (widget.railId == null) return null;
    }
    final ContentType? type = _type;
    final String? railId = widget.railId;
    if (type == null || railId == null) return null;
    return RailFilterStore.selectedIdFor(type, railId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.remote && !_remoteStarted) {
      _remoteStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reloadRemote();
      });
    }
  }

  void _setFilters(ContentFilters next) {
    setState(() => _filters = next);
    final String? key = widget.filterKey;
    if (key != null) ContentFilterSession.write(key, next);
    if (widget.remote) _reloadRemote();
  }

  void _resetFilters() => _setFilters(const ContentFilters());

  void _selectOption(_SeeAllOption option) {
    setState(() => _segmentId = option.id);
    final ContentType? type = _type;
    final String? railId = widget.railId;
    if (type != null && railId != null) {
      RailFilterStore.select(type, railId, option.id);
    }
    if (widget.remote) _reloadRemote();
  }

  Future<void> _openFilters(List<CatalogueEntry> entries) async {
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: entries,
      type: _type,
      title: 'Filter ${widget.title}',
      presetKey: 'seeall:${widget.title}',
      remote: widget.remote,
    );
    if (!mounted || result == null) return;
    _setFilters(result);
  }

  /// CR-74: live browsing. Rail pages merge the selected chip with the sheet's
  /// filters; genre pages are a discover query for that genre. Every page is a
  /// real request, and an empty page ends paging.
  Future<void> _reloadRemote() async {
    if (!widget.remote) return;
    final int request = ++_remoteRequest;
    setState(() {
      _remoteEntries.clear();
      _remotePage = 0;
      _remoteHasMore = true;
      _remoteLoading = true;
      _remoteLoadingMore = false;
    });
    await _fetchRemotePage(1, request);
  }

  Future<void> _loadMoreRemote() async {
    if (!widget.remote ||
        _remoteLoading ||
        _remoteLoadingMore ||
        !_remoteHasMore) {
      return;
    }
    final int request = _remoteRequest;
    setState(() => _remoteLoadingMore = true);
    await _fetchRemotePage(_remotePage + 1, request);
  }

  Future<void> _fetchRemotePage(int page, int request) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool kidsMode = settings.profileKidsMode;
    final bool adultMode = settings.showsAdultContent;
    final ContentType type = _type ?? ContentType.movieTv;
    final String? genre = widget.remoteGenre;
    List<MediaTitle> titles;
    if (type == ContentType.movieTv) {
      final TmdbBrowseParams params = TmdbBrowseParams.fromFilters(_filters);
      if (genre != null) {
        titles = await MetadataService.instance.browse(
          type: ContentType.movieTv,
          genres: <String>{...params.genres, genre}.toList(growable: false),
          formats: params.formats,
          countries: params.countries,
          originalLanguages: params.originalLanguages,
          statuses: params.statuses,
          excludedGenres: params.excludedGenres,
          yearFrom: params.yearFrom,
          yearTo: params.yearTo,
          runtimeMin: params.runtimeMin,
          runtimeMax: params.runtimeMax,
          minScore: params.minScore.round(),
          sort: params.sort,
          page: page,
          kidsMode: kidsMode,
          adultMode: adultMode,
        );
      } else {
        titles = await MetadataService.instance.rail(
          widget.railId ?? '',
          chipId: _segmentId ?? 'all',
          page: page,
          kidsMode: kidsMode,
          adultMode: adultMode,
          filters: _filters,
        );
      }
    } else {
      // AniList backs Anime, Manga and Novels. Its GraphQL filters take one
      // format/status/season, so the sheet's values are mapped only when they
      // are unambiguous; unsupported facets are left out instead of guessed.
      final _AniListBrowseParams params =
          _AniListBrowseParams.fromFilters(_filters);
      titles = await MetadataService.instance.browse(
        type: type,
        genres: <String>{
          ...params.genres,
          if (genre != null) genre,
        }.toList(growable: false),
        excludedGenres: params.excludedGenres,
        tags: params.tags,
        format: params.format,
        status: params.status,
        season: params.season,
        minScore: params.minScore,
        sort: params.sort,
        page: page,
        kidsMode: kidsMode,
        adultMode: adultMode,
      );
    }
    if (!mounted || request != _remoteRequest) return;
    setState(() {
      if (page == 1) _remoteEntries.clear();
      _remoteEntries.addAll(<CatalogueEntry>[
        for (final MediaTitle title in titles)
          CatalogueEntry(contentType: type, title: title),
      ]);
      _remotePage = page;
      _remoteHasMore = titles.isNotEmpty && page < 20;
      _remoteLoading = false;
      _remoteLoadingMore = false;
    });
  }

  bool _onRemoteScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        ArtworkCache.atPrefetchPoint(notification.metrics)) {
      _loadMoreRemote();
    }
    return false;
  }

  List<_SeeAllOption> _remoteOptions() {
    final String railId = widget.railId ?? '';
    return <_SeeAllOption>[
      for (final TmdbChipSpec spec in tmdbChipsFor(railId))
        _SeeAllOption(id: spec.id, label: spec.label),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final Set<String> saved =
        settings.libraryEntries.map((entry) => entry.titleId).toSet();
    final bool remote = widget.remote;
    // Any local source (Home row, genre grid) passes through the same
    // Adult/Kids mode gate. Remote results were already gated by the provider.
    final bool adultAllowed = settings.showsAdultContent;
    final List<CatalogueEntry> base = remote
        ? _remoteEntries
        : adultAllowed
            ? widget.entries
            : widget.entries
                .where((CatalogueEntry entry) => !entry.title.adultRated)
                .toList(growable: false);
    final ContentType? type = _type;
    final String? railId = widget.railId;
    final DateTime now = DateTime.now();
    final List<RailChip> chips = remote || type == null || railId == null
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
    final List<_SeeAllOption> options = remote
        ? _remoteOptions()
        : <_SeeAllOption>[
            for (final RailChip chip in chips)
              _SeeAllOption(id: chip.id, label: chip.label),
          ];
    _SeeAllOption? selectedOption;
    if (options.isNotEmpty) {
      selectedOption = options.firstWhere(
        (_SeeAllOption option) => option.id == _segmentId,
        orElse: () => options.first,
      );
    }
    final List<CatalogueEntry> visible;
    final List<CatalogueEntry> filtered;
    if (remote) {
      // The provider already applied the chip and filters server-side;
      // re-filtering here would hide titles whose mapped fields are
      // intentionally partial.
      visible = base;
      filtered = base;
    } else {
      visible = selectedChip == null || selectedChip.isAll
          ? base
          : base
              .where(
                (CatalogueEntry entry) =>
                    selectedChip!.matches(entry.title, now: now),
              )
              .toList(growable: false);
      filtered = applyContentFilters(visible, _filters, now: now);
    }
    final bool usingPane = options.length > 1;
    final bool canOpenFilters = remote
        ? _remoteEntries.isNotEmpty || _filters.isActive
        : visible.isNotEmpty;

    return AppPageScaffold(
      key: const ValueKey<String>('see-all-screen'),
      title: widget.title,
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('see-all-filter'),
          tooltip: 'Filters',
          onPressed: canOpenFilters ? () => _openFilters(visible) : null,
          icon: Badge(
            isLabelVisible: _filters.activeCount > 0,
            label: Text('${_filters.activeCount}'),
            child: const Icon(Icons.tune_rounded),
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
      ],
      body: LocalLoader(
        child: !remote && base.isEmpty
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
                  if (usingPane)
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
                                options: options,
                                selectedId:
                                    selectedOption?.id ?? options.first.id,
                                onSelected: _selectOption,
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
                                remote: remote,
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
                        remote: remote,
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
    required bool remote,
  }) {
    final bool firstLoad = remote && _remoteLoading && filtered.isEmpty;
    final bool empty = !firstLoad && filtered.isEmpty;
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
          child: firstLoad
              ? const ListSkeleton(rows: 3)
              : empty
                  ? AppEmptyView(
                      icon: remote
                          ? Icons.cloud_off_rounded
                          : Icons.filter_alt_off_rounded,
                      title: remote
                          ? 'No live titles match'
                          : 'No titles match these filters',
                      message: remote
                          ? 'The metadata provider returned nothing for this '
                              'option and filter combination. Change the '
                              'filters or pick another option.'
                          : 'Reset the filters to see all '
                              '${visible.length} local '
                              '${visible.length == 1 ? 'title' : 'titles'}.',
                      actionLabel: _filters.isActive ? 'Reset filters' : null,
                      onAction: _filters.isActive ? _resetFilters : null,
                    )
                  : Column(
                      children: <Widget>[
                        Expanded(
                          child: remote
                              ? NotificationListener<ScrollNotification>(
                                  onNotification: _onRemoteScroll,
                                  child: _grid(
                                    context,
                                    settings,
                                    filtered,
                                    saved,
                                    gridHorizontalPadding,
                                  ),
                                )
                              : _grid(
                                  context,
                                  settings,
                                  filtered,
                                  saved,
                                  gridHorizontalPadding,
                                ),
                        ),
                        if (remote && _remoteLoadingMore)
                          const LinearProgressIndicator(minHeight: 2),
                      ],
                    ),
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
  bool remote = false,
  bool kidsMode = false,
  bool adultMode = false,
}) {
  final List<CatalogueEntry> entries = remote
      ? const <CatalogueEntry>[]
      : MockCatalogue.forGenre(
          genre,
          type: type,
          kidsMode: kidsMode,
          adultMode: adultMode,
        );
  return SeeAllScreen(
    title: '$genre · ${type.label}',
    entries: entries,
    initialFilters: filters,
    type: type,
    filterKey: 's11:${type.name}:genre:$genre',
    remote: remote,
    remoteGenre: remote ? genre : null,
  );
}

/// Maps the shared filter sheet onto AniList's GraphQL arguments.
///
/// AniList accepts one format/status/season per query, so a facet is only
/// forwarded when every selected value maps to the same argument. Everything
/// else is dropped rather than approximated.
class _AniListBrowseParams {
  const _AniListBrowseParams({
    this.genres = const <String>[],
    this.excludedGenres = const <String>[],
    this.tags = const <String>[],
    this.format,
    this.status,
    this.season,
    this.minScore,
    this.sort = 'POPULARITY_DESC',
  });

  final List<String> genres;
  final List<String> excludedGenres;
  final List<String> tags;
  final String? format;
  final String? status;
  final String? season;
  final int? minScore;
  final String sort;

  factory _AniListBrowseParams.fromFilters(ContentFilters filters) {
    final double score = filters.minimumScore > 0
        ? filters.minimumScore
        : (filters.rating == RatingPreset.any ? 0 : filters.rating.minimum);
    return _AniListBrowseParams(
      genres: filters.genres.toList(growable: false),
      excludedGenres: filters.excludedGenres.toList(growable: false),
      tags: <String>{
        ...filters.tags,
        for (final String demographic in filters.demographics)
          if (_demographicTags.containsKey(demographic))
            _demographicTags[demographic]!,
      }.toList(growable: false),
      format: _mapSingle(filters.formats, _formats),
      status: _mapSingle(filters.statuses, _statuses),
      season: _mapSingle(filters.seasons, _seasons),
      minScore: score > 0 ? (score * 10).round() : null,
      sort: _sortFor(filters.sort),
    );
  }

  /// Returns the one mapped argument, or null when any selected value is
  /// unknown or the selection expands to more than one argument.
  static String? _mapSingle(
    Set<String> values,
    Map<String, String> mapping,
  ) {
    if (values.isEmpty) return null;
    if (values.any((String value) => !mapping.containsKey(value))) return null;
    final Set<String> mapped = <String>{
      for (final String value in values) mapping[value]!,
    };
    return mapped.length == 1 ? mapped.single : null;
  }

  static const Map<String, String> _formats = <String, String>{
    'TV': 'TV',
    'Movie': 'MOVIE',
    'Special': 'SPECIAL',
  };

  static const Map<String, String> _statuses = <String, String>{
    'Airing': 'RELEASING',
    'Ongoing': 'RELEASING',
    'Finished': 'FINISHED',
    'Completed': 'FINISHED',
    'Upcoming': 'NOT_YET_RELEASED',
    'Cancelled': 'CANCELLED',
    'Hiatus': 'HIATUS',
  };

  static const Map<String, String> _seasons = <String, String>{
    'Winter': 'WINTER',
    'Spring': 'SPRING',
    'Summer': 'SUMMER',
    'Fall': 'FALL',
  };

  static const Map<String, String> _demographicTags = <String, String>{
    'Shonen': 'Shounen',
    'Shojo': 'Shoujo',
    'Seinen': 'Seinen',
    'Josei': 'Josei',
  };

  static String _sortFor(ContentSort sort) {
    switch (sort) {
      case ContentSort.relevance:
      case ContentSort.popular:
        return 'POPULARITY_DESC';
      case ContentSort.trending:
        return 'TRENDING_DESC';
      case ContentSort.newest:
        return 'START_DATE_DESC';
      case ContentSort.rating:
        return 'SCORE_DESC';
      case ContentSort.az:
        return 'TITLE_ROMAJI';
    }
  }
}

/// One option in See All's left pane. Local chips and live TMDB chips share
/// the same quiet row; only their source query differs.
class _SeeAllOption {
  const _SeeAllOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// CR-59: the narrow left pane. Labels wrap to two lines, the selected row
/// keeps a quiet accent indicator, and only the indicator/background animate.
class _SeeAllOptionPane extends StatelessWidget {
  const _SeeAllOptionPane({
    required this.options,
    required this.selectedId,
    required this.onSelected,
  });

  final List<_SeeAllOption> options;
  final String selectedId;
  final ValueChanged<_SeeAllOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.x8),
      itemCount: options.length,
      itemBuilder: (BuildContext context, int index) {
        final _SeeAllOption chip = options[index];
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
