import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/provider_tile.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_providers.dart';
import '../catalogue/data/provider_tmdb_profiles.dart';
import '../detail/title_detail_screen.dart';
import '../home/models/home_models.dart';
import '../metadata/data/metadata_service.dart';

/// S91 - Streaming provider (CR-27).
///
/// Browsing only. Titles are filtered to the provider's own types, and the
/// page is an intentional exception to per-type scoping: an anime title can
/// appear while Movies & Series is active. Tapping opens its own detail type.
class StreamingProviderScreen extends StatefulWidget {
  const StreamingProviderScreen({
    super.key,
    required this.provider,
    this.loadingDelay = const Duration(milliseconds: 280),
  });

  final StreamingProvider provider;
  final Duration loadingDelay;

  @override
  State<StreamingProviderScreen> createState() =>
      _StreamingProviderScreenState();
}

class _StreamingProviderScreenState extends State<StreamingProviderScreen> {
  ContentFilters _filters = const ContentFilters();
  ContentType? _type;
  bool _loading = true;
  List<CatalogueEntry> _liveEntries = const <CatalogueEntry>[];
  bool _liveLoading = false;
  bool _liveLoaded = false;
  ContentType? _liveType;
  bool _liveKidsMode = false;
  bool _liveAdultMode = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.loadingDelay, () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_type != null) return;
    final ContentType active = AppSettingsScope.of(context).contentType;
    _type = widget.provider.carries(active)
        ? active
        : (widget.provider.types.toList()
              ..sort((ContentType a, ContentType b) => a.index - b.index))
            .first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadLive();
    });
  }

  /// Loads TMDB titles that fit the service's identity. A failed or genuinely
  /// empty query leaves [_liveEntries] empty, which keeps the bundled local
  /// catalogue visible as the placeholder.
  Future<void> _loadLive({bool force = false}) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool kids = settings.profileKidsMode;
    final bool adult = settings.showsAdultContent;
    final ContentType? selected = _type;
    if (selected == null || _liveLoading) return;
    if (!force &&
        _liveLoaded &&
        _liveType == selected &&
        _liveKidsMode == kids &&
        _liveAdultMode == adult) {
      return;
    }
    final bool live = MetadataService.instance.moviesOnline;
    if (!live) {
      if (!mounted) return;
      setState(() {
        _liveEntries = const <CatalogueEntry>[];
        _liveLoading = false;
        _liveLoaded = true;
        _liveType = selected;
        _liveKidsMode = kids;
        _liveAdultMode = adult;
      });
      return;
    }
    final bool anime = selected == ContentType.anime;
    final ProviderTmdbProfile profile =
        anime ? kAnimeProviderProfile : providerTmdbProfile(widget.provider.id);
    setState(() {
      _liveLoading = true;
      _liveType = selected;
      _liveKidsMode = kids;
      _liveAdultMode = adult;
    });
    List<MediaTitle> titles = const <MediaTitle>[];
    try {
      titles = await MetadataService.instance.browse(
        type: ContentType.movieTv,
        genres: profile.genres,
        originalLanguages: profile.originalLanguages,
        countries: profile.countries,
        formats: profile.formats,
        sort: profile.sort,
        kidsMode: kids,
        adultMode: adult,
      );
      if (titles.isEmpty && profile.isSpecific && !anime) {
        titles = await MetadataService.instance.browse(
          type: ContentType.movieTv,
          formats: kGenericProviderProfile.formats,
          kidsMode: kids,
          adultMode: adult,
        );
      }
    } on Object {
      titles = const <MediaTitle>[];
    }
    if (!mounted || _type != selected) return;
    setState(() {
      _liveEntries = <CatalogueEntry>[
        for (final MediaTitle title in titles)
          CatalogueEntry(contentType: selected, title: title),
      ];
      _liveLoading = false;
      _liveLoaded = true;
    });
  }

  bool get _usingLive =>
      _liveEntries.any((CatalogueEntry entry) => entry.contentType == _type);

  List<CatalogueEntry> get _allForType {
    final List<CatalogueEntry> live = _liveEntries
        .where((CatalogueEntry entry) => entry.contentType == _type)
        .toList(growable: false);
    if (live.isNotEmpty) return live;
    final AppSettingsController settings = AppSettingsScope.of(context);
    return titlesForProvider(
      widget.provider,
      kidsMode: settings.profileKidsMode,
      adultMode: settings.showsAdultContent,
    )
        .where((CatalogueEntry entry) => entry.contentType == _type)
        .toList(growable: false);
  }

  Future<void> _openFilters() async {
    final List<CatalogueEntry> entries = _allForType;
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: entries,
      type: _type,
      title: 'Filter ${widget.provider.name}',
      presetKey: 'provider:${widget.provider.id}',
    );
    if (!mounted || result == null) return;
    setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<CatalogueEntry> all = _allForType;
    final List<CatalogueEntry> filtered =
        applyContentFilters(all, _filters, now: DateTime.now());
    final int total = all.length;

    return AppPageScaffold(
      key: const ValueKey<String>('streaming-provider-screen'),
      title: widget.provider.name,
      titleSpacing: 0,
      titleWidget: Row(
        children: <Widget>[
          ProviderTile(provider: widget.provider, size: 34),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              widget.provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('provider-filter'),
          tooltip: 'Filters',
          onPressed: _openFilters,
          icon: Badge(
            isLabelVisible: _filters.activeCount > 0,
            label: Text('${_filters.activeCount}'),
            child: const Icon(Icons.tune_rounded),
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x1,
              AppSpacing.pageInset,
              0,
            ),
            child: Row(
              children: <Widget>[
                Text(
                  '$total ${total == 1 ? 'title' : 'titles'}',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
                if (_usingLive) ...<Widget>[
                  const SizedBox(width: AppSpacing.x2),
                  MetaPill(
                    key: const ValueKey<String>('provider-tmdb-badge'),
                    label: 'TMDB',
                    color: palette.accent,
                  ),
                ] else if (kDebugMode) ...<Widget>[
                  const SizedBox(width: AppSpacing.x2),
                  MetaPill(
                    key: const ValueKey<String>('provider-sample-badge'),
                    label: 'SAMPLE',
                    color: palette.accent,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
            ),
            child: Row(
              children: <Widget>[
                for (final ContentType type in widget.provider.types.toList()
                  ..sort(
                    (ContentType a, ContentType b) => a.index - b.index,
                  )) ...<Widget>[
                  ChoiceChip(
                    key: ValueKey<String>('provider-type-${type.name}'),
                    label: Text(type.shortLabel),
                    selected: _type == type,
                    onSelected: (_) {
                      setState(() {
                        _type = type;
                        _filters = _filters.cleared();
                        _liveEntries = const <CatalogueEntry>[];
                        _liveLoaded = false;
                      });
                      _loadLive(force: true);
                    },
                  ),
                  const SizedBox(width: AppSpacing.x2),
                ],
              ],
            ),
          ),
          ContentFilterBar(
            filters: _filters,
            count: filtered.length,
            onChanged: (ContentFilters next) => setState(() => _filters = next),
            onOpen: _openFilters,
          ),
          Expanded(
            child: _loading || _liveLoading
                ? const ListSkeleton(rows: 5)
                : filtered.isEmpty
                    ? AppEmptyView(
                        icon: Icons.grid_off_rounded,
                        title: 'Nothing here yet',
                        message: _filters.isActive
                            ? 'No ${widget.provider.name} title matches '
                                'these filters.'
                            : 'This provider has no local titles in this '
                                'build.',
                        actionLabel: _filters.isActive ? 'Reset filters' : null,
                        onAction: _filters.isActive
                            ? () => setState(
                                  () => _filters = const ContentFilters(),
                                )
                            : null,
                      )
                    : _ProviderGrid(
                        entries: filtered,
                        provider: widget.provider,
                        settings: settings,
                        onReset: () => setState(
                          () => _filters = const ContentFilters(),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ProviderGrid extends StatelessWidget {
  const _ProviderGrid({
    required this.entries,
    required this.provider,
    required this.settings,
    required this.onReset,
  });

  final List<CatalogueEntry> entries;
  final StreamingProvider provider;
  final AppSettingsController settings;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<CatalogueEntry> releases = providerNewReleases(entries);
    final List<CatalogueEntry> more = providerMore(entries);
    final Set<String> saved =
        settings.libraryEntries.map((entry) => entry.titleId).toSet();

    Widget grid(List<CatalogueEntry> items) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: AppSizes.seeAllGap,
          mainAxisSpacing: AppSizes.gridRowSpacing,
          childAspectRatio: 0.47,
        ),
        itemBuilder: (BuildContext context, int index) {
          final CatalogueEntry entry = items[index];
          final double? progress = settings.progressForTitle(entry.id)?.percent;
          return CataloguePoster(
            key: ValueKey<String>('provider-title-${entry.id}'),
            entry: entry,
            saved: saved.contains(entry.id),
            progress: progress != null && progress >= 0.05 && progress <= 0.95
                ? progress
                : null,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  settings: const RouteSettings(name: 's29'),
                  builder: (_) => TitleDetailScreen(entry: entry),
                ),
              );
            },
          );
        },
      );
    }

    Widget heading(String label) {
      return Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.x3,
          bottom: AppSpacing.x2,
        ),
        child: Text(label, style: AppText.railTitle),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x8,
      ),
      children: <Widget>[
        heading('New releases'),
        grid(releases),
        if (more.isNotEmpty) ...<Widget>[
          heading('More from ${provider.name}'),
          grid(more),
        ],
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.x5),
          child: Text(
            'That is everything from ${provider.name}',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ),
      ],
    );
  }
}
