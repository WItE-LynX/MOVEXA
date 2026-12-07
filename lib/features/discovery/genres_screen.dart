import 'package:flutter/material.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../metadata/data/metadata_service.dart';
import 'see_all_screen.dart';

/// S10 - Genres (CR-05) with the shared CR-29 filter sheet.
///
/// The active content section selects a distinct original art set. Every tile
/// is a local gradient placeholder; the `colors` override on [Artwork] is the
/// drop-in point for owned genre images later. No third-party image is used.
/// Filters narrow the titles behind the genre counts and carry into the
/// genre's See All grid.
class GenresScreen extends StatefulWidget {
  const GenresScreen({super.key});

  static List<Color> artFor(ContentType type, int index) {
    final List<List<Color>> set =
        AppColors.genreArtSets[type] ?? AppColors.posterGradients;
    return set[index % set.length];
  }

  @override
  State<GenresScreen> createState() => _GenresScreenState();
}

class _GenresScreenState extends State<GenresScreen> {
  ContentFilters _filters = const ContentFilters();
  List<String> _networkGenres = const <String>[];
  ContentType? _genreType;
  bool _genreRequested = false;

  void _loadNetworkGenres(ContentType type) {
    // TMDB serves Movies & Series; AniList serves Anime, Manga and Novels.
    // The service picks the right provider for the active section.
    if (_genreRequested) return;
    _genreRequested = true;
    _genreType = type;
    MetadataService.instance.genres(type: type).then((List<String> genres) {
      if (!mounted || genres.isEmpty) return;
      setState(() => _networkGenres = genres);
    });
  }

  Future<void> _openFilters(
    List<CatalogueEntry> entries, {
    required bool remote,
  }) async {
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: entries,
      type: AppSettingsScope.of(context).contentType,
      title: 'Filter genres',
      presetKey: 'genres:${AppSettingsScope.of(context).contentType.name}',
      remote: remote,
    );
    if (!mounted || result == null) return;
    setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final ContentType type = settings.contentType;
    final bool kidsMode = settings.profileKidsMode;
    if (_genreType != type) {
      _genreRequested = false;
      _networkGenres = const <String>[];
      _genreType = type;
    }
    _loadNetworkGenres(type);
    // TMDB serves Movies & Series and AniList serves Anime, Manga and Novels.
    // Either way the live provider owns the genre vocabulary for its section.
    final bool remote = MetadataService.instance.canServe(type);
    final List<CatalogueEntry> local =
        MockCatalogue.visibleAll(kidsMode: kidsMode)
            .where((CatalogueEntry entry) => entry.contentType == type)
            .toList(growable: false);
    final List<CatalogueEntry> all =
        remote ? const <CatalogueEntry>[] : local;
    final List<CatalogueEntry> filtered =
        applyContentFilters(all, _filters, now: DateTime.now());
    final Set<String> localGenres = <String>{
      for (final CatalogueEntry entry in remote ? local : filtered)
        ...entry.title.genres,
    };
    // A failed AniList genre collection must not blank the section; the local
    // vocabulary stays tappable and the browse request still uses the live
    // provider. Movies & Series keep the provider-only rule from A6.
    final List<String> genres = (remote
            ? <String>{
                ..._networkGenres,
                if (_networkGenres.isEmpty && type != ContentType.movieTv)
                  ...localGenres,
              }
            : <String>{...localGenres, ..._networkGenres})
        .toSet()
        .toList()
      ..sort();
    if (kidsMode) {
      genres.removeWhere(
        (String genre) =>
            genre.toLowerCase() == 'hentai' || genre.toLowerCase() == 'ecchi',
      );
    }

    return AppPageScaffold(
      key: const ValueKey<String>('genres-screen'),
      title: 'Genres',
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('genres-filter'),
          tooltip: 'Filters',
          onPressed: () => _openFilters(all, remote: remote),
          icon: Badge(
            isLabelVisible: _filters.activeCount > 0,
            label: Text('${_filters.activeCount}'),
            child: const Icon(Icons.tune_rounded),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.x4),
          child: Center(
            child: MetaPill(
              label: type.label,
              color: palette.accent,
              icon: type.icon,
            ),
          ),
        ),
      ],
      body: LocalLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: AppSpacing.x2),
            ContentFilterBar(
              filters: _filters,
              count: remote ? null : filtered.length,
              onChanged: (ContentFilters next) =>
                  setState(() => _filters = next),
              onOpen: () => _openFilters(all, remote: remote),
            ),
            Expanded(
              child: genres.isEmpty
                  ? AppEmptyView(
                      icon: Icons.sell_outlined,
                      title: _filters.isActive
                          ? 'No genres match these filters'
                          : 'No genres',
                      message: _filters.isActive
                          ? 'Reset the filters to see the full genre set.'
                          : remote
                              ? 'The metadata provider did not return a genre '
                                  'list. Check the connection or the metadata '
                                  'setting.'
                              : 'This section has no local genre metadata yet.',
                      actionLabel: _filters.isActive ? 'Reset filters' : null,
                      onAction: _filters.isActive
                          ? () => setState(
                                () => _filters = const ContentFilters(),
                              )
                          : null,
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageInset,
                        AppSpacing.x2,
                        AppSpacing.pageInset,
                        AppSpacing.x8,
                      ),
                      itemCount: genres.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSizes.gridSpacing,
                        mainAxisSpacing: AppSizes.gridSpacing,
                        childAspectRatio: 1.25,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final String genre = genres[index];
                        final int count = remote
                            ? -1
                            : filtered
                                .where(
                                  (CatalogueEntry entry) =>
                                      entry.title.genres.contains(genre),
                                )
                                .length;
                        final List<Color> art = GenresScreen.artFor(
                          type,
                          index,
                        );
                        return _GenreTile(
                          key: ValueKey<String>('genre-$genre'),
                          genre: genre,
                          count: count,
                          colors: art,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: 's11'),
                                builder: (_) => seeAllForGenre(
                                  genre,
                                  type,
                                  filters: _filters,
                                  remote: remote,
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

class _GenreTile extends StatelessWidget {
  const _GenreTile({
    super.key,
    required this.genre,
    required this.count,
    required this.colors,
    required this.onTap,
  });

  final String genre;
  final int count;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.poster),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Artwork(
            artIndex: 0,
            colors: colors,
            seed: genre,
            glyphSize: 108,
            glyphOpacity: 0.12,
            glyphAlignment: Alignment.centerRight,
            dim: 0.10,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  colors.first.withValues(alpha: 0.18),
                  AppColors.scrim,
                ],
              ),
              border: Border.all(color: palette.divider),
              borderRadius: BorderRadius.circular(AppRadius.poster),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      genre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline,
                    ),
                    Text(
                      count < 0
                          ? 'Browse titles'
                          : '$count ${count == 1 ? 'title' : 'titles'}',
                      style: AppText.pill.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
