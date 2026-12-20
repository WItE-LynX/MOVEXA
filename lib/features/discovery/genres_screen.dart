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
import '../home/models/home_models.dart';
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
  bool _genreLoading = false;

  /// Genre-matched poster art. One palette request fills the common genres;
  /// any genre still missing gets a single cached browse request. Values are
  /// TMDB/AniList poster URLs and are only used while images are allowed.
  final Map<String, String> _genreArt = <String, String>{};
  final Set<String> _genreArtRequested = <String>{};
  final Set<String> _usedGenreArt = <String>{};
  final List<String> _artQueue = <String>[];
  ContentType? _artType;
  bool _artAdultMode = false;
  int _artInFlight = 0;
  bool _artPaletteRequested = false;
  bool _adultMode = false;

  void _ensureGenreArt(ContentType type, List<String> genres) {
    if (!MetadataService.instance.canServe(type)) return;
    if (_artType != type || _artAdultMode != _adultMode) {
      _artType = type;
      _artAdultMode = _adultMode;
      _genreArt.clear();
      _genreArtRequested.clear();
      _usedGenreArt.clear();
      _artQueue.clear();
      _artPaletteRequested = false;
    }
    if (!_artPaletteRequested) {
      _artPaletteRequested = true;
      MetadataService.instance
          .browse(type: type, page: 1, adultMode: _adultMode)
          .then(
        (List<MediaTitle> titles) {
          if (!mounted) return;
          setState(() => _absorbArt(titles));
          _pumpArtQueue();
        },
      );
    }
    for (final String genre in genres) {
      if (_genreArt.containsKey(genre) ||
          _genreArtRequested.contains(genre) ||
          _artQueue.contains(genre)) {
        continue;
      }
      _artQueue.add(genre);
    }
    _pumpArtQueue();
  }

  void _absorbArt(List<MediaTitle> titles, {String? onlyGenre}) {
    for (final MediaTitle title in titles) {
      final String? poster = title.posterUrl;
      if (poster == null || poster.isEmpty) continue;
      final Iterable<String> targets =
          onlyGenre == null ? title.genres : <String>[onlyGenre];
      for (final String genre in targets) {
        if (_genreArt.containsKey(genre)) continue;
        // Prefer distinct art across tiles: one poster represents one genre.
        if (_usedGenreArt.contains(poster)) continue;
        _genreArt[genre] = poster;
        _usedGenreArt.add(poster);
      }
    }
    if (onlyGenre != null && !_genreArt.containsKey(onlyGenre)) {
      // Every candidate poster is already on another tile. Accept a repeat so
      // the genre still gets matching art instead of its gradient.
      for (final MediaTitle title in titles) {
        final String? poster = title.posterUrl;
        if (poster == null || poster.isEmpty) continue;
        _genreArt[onlyGenre] = poster;
        _usedGenreArt.add(poster);
        break;
      }
    }
  }

  void _pumpArtQueue() {
    final ContentType? type = _artType;
    if (type == null) return;
    while (_artInFlight < 2 && _artQueue.isNotEmpty) {
      final String genre = _artQueue.removeAt(0);
      if (_genreArt.containsKey(genre) || _genreArtRequested.contains(genre)) {
        continue;
      }
      _genreArtRequested.add(genre);
      _artInFlight++;
      MetadataService.instance
          .browse(
            type: type,
            genres: <String>[genre],
            page: 1,
            adultMode: _adultMode,
          )
          .then((List<MediaTitle> titles) {
        if (!mounted) return;
        setState(() => _absorbArt(titles, onlyGenre: genre));
      }).whenComplete(() {
        _artInFlight--;
        if (mounted) _pumpArtQueue();
      });
    }
  }

  void _loadNetworkGenres(ContentType type, {bool force = false}) {
    // TMDB serves Movies & Series; AniList serves Anime, Manga and Novels.
    // The service picks the right provider for the active section.
    if (_genreRequested && !force) return;
    _genreRequested = true;
    _genreType = type;
    _genreLoading = true;
    MetadataService.instance.genres(type: type).then((List<String> genres) {
      // A section switch can leave an older request in flight; its answer must
      // not populate the new section's vocabulary.
      if (!mounted || _genreType != type) return;
      // Settle the loader even for an empty answer. Previously the screen
      // showed "No genres" from the first frame and had no way to retry, so a
      // slow or failed request looked like the section had been removed.
      setState(() {
        _networkGenres = genres;
        _genreLoading = false;
      });
    }).catchError((Object _) {
      if (!mounted) return;
      setState(() => _genreLoading = false);
    });
  }

  void _retryGenres(ContentType type) {
    setState(() {
      _networkGenres = const <String>[];
      _genreRequested = false;
    });
    _loadNetworkGenres(type, force: true);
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
    _adultMode = settings.showsAdultContent;
    if (_genreType != type) {
      _genreRequested = false;
      _networkGenres = const <String>[];
      _genreLoading = false;
      _genreType = type;
    }
    _loadNetworkGenres(type);
    // TMDB serves Movies & Series and AniList serves Anime, Manga and Novels.
    // Either way the live provider owns the genre vocabulary for its section.
    final bool remote = MetadataService.instance.canServe(type);
    final List<CatalogueEntry> local = MockCatalogue.visibleAll(
      kidsMode: kidsMode,
      adultMode: _adultMode,
    )
            .where((CatalogueEntry entry) => entry.contentType == type)
            .toList(growable: false);
    final List<CatalogueEntry> all = remote ? const <CatalogueEntry>[] : local;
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
    if (genres.isNotEmpty) _ensureGenreArt(type, genres);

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
                  ? remote && _genreLoading
                      ? const AppLoadingView(label: 'Loading genres')
                      : remote
                          ? AppErrorView(
                              title: 'Genres did not load',
                              message: 'The metadata provider did not return '
                                  'a genre list. Check the connection or the '
                                  'metadata setting.',
                              onRetry: () => _retryGenres(type),
                            )
                          : AppEmptyView(
                              icon: Icons.sell_outlined,
                              title: _filters.isActive
                                  ? 'No genres match these filters'
                                  : 'No genres',
                              message: _filters.isActive
                                  ? 'Reset the filters to see the full genre '
                                      'set.'
                                  : 'This section has no local genre metadata '
                                      'yet.',
                              actionLabel:
                                  _filters.isActive ? 'Reset filters' : null,
                              onAction: _filters.isActive
                                  ? () => setState(
                                        () => _filters =
                                            const ContentFilters(),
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
                          imageUrl: _genreArt[genre],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: 's11'),
                                builder: (_) => seeAllForGenre(
                                  genre,
                                  type,
                                  filters: _filters,
                                  remote: remote,
                                  kidsMode: kidsMode,
                                  adultMode: _adultMode,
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
    this.imageUrl,
  });

  final String genre;
  final int count;
  final List<Color> colors;
  final VoidCallback onTap;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool hasImage = (imageUrl ?? '').isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.poster),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Artwork(
            artIndex: 0,
            colors: colors,
            seed: genre,
            imageUrl: imageUrl,
            imageCacheWidth: 480,
            glyphSize: 108,
            glyphOpacity: hasImage ? 0.05 : 0.12,
            glyphAlignment: Alignment.centerRight,
            dim: hasImage ? 0.28 : 0.10,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.scrim.withValues(alpha: hasImage ? 0.32 : 0.18),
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
