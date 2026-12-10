import '../../../core/content/content_filters.dart';
import 'tmdb_mapping.dart';

/// Batch A6 CR-74: the documented rail/chip → TMDB query map.
///
/// Every chip listed here has a real TMDB query behind it. Chips that a TV or
/// movie endpoint cannot express (free-text tags, local-only flags) are not
/// listed, so Home can hide them instead of faking a filter. The mapping table
/// in `docs/TMDB_MAPPING.md` mirrors this file.
class TmdbChipSpec {
  const TmdbChipSpec({required this.id, required this.label});

  final String id;
  final String label;
}

/// One chip's query constraints. A null [movie] means "movies and series".
class TmdbChipCriteria {
  const TmdbChipCriteria({
    this.movie,
    this.genres = const <String>{},
    this.countries = const <String>{},
    this.languages = const <String>{},
    this.status,
    this.newRelease = false,
    this.inCinemas = false,
    this.topRated = false,
    this.popular = false,
  });

  final bool? movie;
  final Set<String> genres;
  final Set<String> countries;
  final Set<String> languages;
  final String? status;
  final bool newRelease;
  final bool inCinemas;
  final bool topRated;
  final bool popular;
}

const TmdbChipSpec kTmdbAllChip = TmdbChipSpec(id: 'all', label: 'All');

const Map<String, List<TmdbChipSpec>> _chips = <String, List<TmdbChipSpec>>{
  'recentlyReleased': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'movies', label: 'Movies'),
    TmdbChipSpec(id: 'series', label: 'Series'),
    TmdbChipSpec(id: 'dramas', label: 'All Dramas'),
    TmdbChipSpec(id: 'kdramas', label: 'K-Dramas'),
    TmdbChipSpec(id: 'cdramas', label: 'Chinese Dramas'),
  ],
  'airingNow': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'movies', label: 'Movies'),
    TmdbChipSpec(id: 'series', label: 'Series'),
    TmdbChipSpec(id: 'dramas', label: 'All Dramas'),
    TmdbChipSpec(id: 'kdramas', label: 'K-Dramas'),
    TmdbChipSpec(id: 'cdramas', label: 'Chinese Dramas'),
  ],
  'trendingMovies': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'cinemas', label: 'Cinemas'),
    TmdbChipSpec(id: 'top', label: 'Top Movies'),
    TmdbChipSpec(id: 'popular', label: 'Popular Movies'),
    TmdbChipSpec(id: 'bollywood', label: 'Bollywood'),
    TmdbChipSpec(id: 'south-indian', label: 'South Indian'),
    TmdbChipSpec(id: 'hollywood', label: 'Hollywood'),
    TmdbChipSpec(id: 'new-bengali', label: 'New Bengali'),
    TmdbChipSpec(id: 'new-punjabi', label: 'New Punjabi'),
    TmdbChipSpec(id: 'new-release', label: 'New Release'),
  ],
  'trendingSeries': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'top', label: 'Top Series'),
    TmdbChipSpec(id: 'popular', label: 'Popular Series'),
    TmdbChipSpec(id: 'asian', label: 'Asian Drama'),
    TmdbChipSpec(id: 'indian', label: 'Indian Drama'),
    TmdbChipSpec(id: 'kdrama', label: 'K-Drama'),
    TmdbChipSpec(id: 'cdrama', label: 'C-Drama'),
    TmdbChipSpec(id: 'reality', label: 'Reality TV'),
    TmdbChipSpec(id: 'western', label: 'Western TV'),
    TmdbChipSpec(id: 'pakistani', label: 'Pakistani TV'),
    TmdbChipSpec(id: 'turkish', label: 'Turkish TV'),
    TmdbChipSpec(id: 'new-release', label: 'New Release'),
  ],
  'topRated': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'movies', label: 'Movies'),
    TmdbChipSpec(id: 'series', label: 'TV Series'),
    TmdbChipSpec(id: 'dramas', label: 'All Dramas'),
  ],
  'upcoming': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'movies', label: 'Movies'),
    TmdbChipSpec(id: 'series', label: 'TV Series'),
    TmdbChipSpec(id: 'dramas', label: 'Dramas'),
  ],
  'recommended': <TmdbChipSpec>[
    kTmdbAllChip,
    TmdbChipSpec(id: 'movies', label: 'Movies'),
    TmdbChipSpec(id: 'series', label: 'TV Series'),
    TmdbChipSpec(id: 'dramas', label: 'Dramas'),
  ],
};

List<TmdbChipSpec> tmdbChipsFor(String railId) =>
    _chips[railId] ?? const <TmdbChipSpec>[];

TmdbChipCriteria? tmdbChipCriteria(String railId, String chipId) {
  if (chipId == 'all') {
    return _baseCriteria(railId, const TmdbChipCriteria());
  }
  TmdbChipCriteria? criteria;
  switch (railId) {
    case 'recentlyReleased':
    case 'airingNow':
      criteria = switch (chipId) {
        'movies' => const TmdbChipCriteria(movie: true),
        'series' => const TmdbChipCriteria(movie: false),
        'dramas' => const TmdbChipCriteria(genres: <String>{'Drama'}),
        'kdramas' => const TmdbChipCriteria(
            countries: <String>{'South Korea'},
            genres: <String>{'Drama'},
          ),
        'cdramas' => const TmdbChipCriteria(
            countries: <String>{'China'},
            genres: <String>{'Drama'},
          ),
        _ => null,
      };
    case 'trendingMovies':
      criteria = switch (chipId) {
        'cinemas' => const TmdbChipCriteria(movie: true, inCinemas: true),
        'top' => const TmdbChipCriteria(movie: true, topRated: true),
        'popular' => const TmdbChipCriteria(movie: true, popular: true),
        'bollywood' => const TmdbChipCriteria(
            movie: true,
            countries: <String>{'India'},
            languages: <String>{'Hindi'},
          ),
        'south-indian' => const TmdbChipCriteria(
            movie: true,
            countries: <String>{'India'},
            languages: <String>{'Tamil', 'Telugu', 'Malayalam', 'Kannada'},
          ),
        'hollywood' => const TmdbChipCriteria(
            movie: true,
            countries: <String>{'United States'},
            languages: <String>{'English'},
          ),
        'new-bengali' => const TmdbChipCriteria(
            movie: true,
            countries: <String>{'India'},
            languages: <String>{'Bengali'},
            newRelease: true,
          ),
        'new-punjabi' => const TmdbChipCriteria(
            movie: true,
            countries: <String>{'India'},
            languages: <String>{'Punjabi'},
            newRelease: true,
          ),
        'new-release' =>
          const TmdbChipCriteria(movie: true, newRelease: true),
        _ => null,
      };
    case 'trendingSeries':
      criteria = switch (chipId) {
        'top' => const TmdbChipCriteria(movie: false, topRated: true),
        'popular' => const TmdbChipCriteria(movie: false, popular: true),
        'asian' => const TmdbChipCriteria(
            movie: false,
            genres: <String>{'Drama'},
            countries: <String>{
              'India',
              'Japan',
              'South Korea',
              'China',
              'Thailand',
              'Turkey',
              'Pakistan',
              'Taiwan',
              'Philippines',
              'Indonesia',
            },
          ),
        'indian' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{'India'},
            genres: <String>{'Drama'},
          ),
        'kdrama' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{'South Korea'},
            genres: <String>{'Drama'},
          ),
        'cdrama' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{'China'},
            genres: <String>{'Drama'},
          ),
        'reality' => const TmdbChipCriteria(
            movie: false,
            genres: <String>{'Reality'},
          ),
        'western' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{
              'United States',
              'United Kingdom',
              'Canada',
              'Australia',
              'France',
              'Germany',
            },
          ),
        'pakistani' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{'Pakistan'},
          ),
        'turkish' => const TmdbChipCriteria(
            movie: false,
            countries: <String>{'Turkey'},
          ),
        'new-release' =>
          const TmdbChipCriteria(movie: false, newRelease: true),
        _ => null,
      };
    case 'topRated':
    case 'upcoming':
    case 'recommended':
      criteria = switch (chipId) {
        'movies' => const TmdbChipCriteria(movie: true),
        'series' => const TmdbChipCriteria(movie: false),
        'dramas' => const TmdbChipCriteria(genres: <String>{'Drama'}),
        _ => null,
      };
  }
  if (criteria == null) return null;
  return _baseCriteria(railId, criteria);
}

/// The rail itself constrains every chip: a movie rail never returns TV.
TmdbChipCriteria _baseCriteria(String railId, TmdbChipCriteria chip) {
  switch (railId) {
    case 'trendingMovies':
      return _withMovie(chip, movie: true);
    case 'trendingSeries':
      return _withMovie(chip, movie: false);
    case 'airingNow':
      return chip;
    case 'upcoming':
      return _withStatus(chip, 'Upcoming');
    case 'originalKdrama':
      return _withDrama(chip, country: 'South Korea');
    case 'originalCdrama':
      return _withDrama(chip, country: 'China');
    default:
      return chip;
  }
}

/// The two Original Drama rails are always Korean/Chinese TV dramas,
/// whatever chip is selected.
TmdbChipCriteria _withDrama(TmdbChipCriteria chip, {required String country}) {
  return TmdbChipCriteria(
    movie: false,
    genres: <String>{...chip.genres, 'Drama'},
    countries: <String>{...chip.countries, country},
    languages: chip.languages,
    status: chip.status,
    newRelease: chip.newRelease,
    inCinemas: chip.inCinemas,
    topRated: chip.topRated,
    popular: chip.popular,
  );
}

TmdbChipCriteria _withMovie(TmdbChipCriteria chip, {required bool movie}) {
  return TmdbChipCriteria(
    movie: movie,
    genres: chip.genres,
    countries: chip.countries,
    languages: chip.languages,
    status: chip.status,
    newRelease: chip.newRelease,
    inCinemas: chip.inCinemas,
    topRated: chip.topRated,
    popular: chip.popular,
  );
}

TmdbChipCriteria _withStatus(TmdbChipCriteria chip, String status) {
  return TmdbChipCriteria(
    movie: chip.movie,
    genres: chip.genres,
    countries: chip.countries,
    languages: chip.languages,
    status: chip.status ?? status,
    newRelease: chip.newRelease,
    inCinemas: chip.inCinemas,
    topRated: chip.topRated,
    popular: chip.popular,
  );
}

/// Slot order and query mapping for Filters V3. Season, audio language, kind,
/// colour and demographic are deliberately absent: TMDB has no such data.
class TmdbBrowseParams {
  const TmdbBrowseParams({
    this.genres = const <String>[],
    this.excludedGenres = const <String>[],
    this.formats = const <String>[],
    this.countries = const <String>[],
    this.originalLanguages = const <String>[],
    this.statuses = const <String>[],
    this.yearFrom,
    this.yearTo,
    this.runtimeMin,
    this.runtimeMax,
    this.minScore = 0,
    this.sort = 'popular',
  });

  final List<String> genres;
  final List<String> excludedGenres;
  final List<String> formats;
  final List<String> countries;
  final List<String> originalLanguages;
  final List<String> statuses;
  final int? yearFrom;
  final int? yearTo;
  final int? runtimeMin;
  final int? runtimeMax;
  final double minScore;
  final String sort;

  factory TmdbBrowseParams.fromFilters(
    ContentFilters filters, {
    DateTime? now,
  }) {
    final int currentYear = (now ?? DateTime.now()).year;
    int? from;
    int? to;
    switch (filters.release) {
      case ReleasePreset.any:
        break;
      case ReleasePreset.thisYear:
        from = currentYear;
        to = currentYear;
        break;
      case ReleasePreset.lastFive:
        from = currentYear - 4;
        to = currentYear;
        break;
      case ReleasePreset.y2010s:
        from = 2010;
        to = 2019;
        break;
      case ReleasePreset.y2000s:
        from = 2000;
        to = 2009;
        break;
      case ReleasePreset.older:
        to = 1999;
        break;
      case ReleasePreset.custom:
        from = filters.fromYear;
        to = filters.toYear;
        break;
    }
    int? runtimeMin;
    int? runtimeMax;
    switch (filters.contentLength) {
      case ContentLength.any:
        break;
      case ContentLength.short:
        runtimeMax = 60;
        break;
      case ContentLength.medium:
        runtimeMin = 61;
        runtimeMax = 150;
        break;
      case ContentLength.long:
        runtimeMin = 151;
        break;
    }
    final double score = filters.minimumScore > 0
        ? filters.minimumScore
        : filters.rating.minimum;
    return TmdbBrowseParams(
      genres: filters.genres.toList(growable: false),
      excludedGenres: filters.excludedGenres.toList(growable: false),
      formats: filters.formats.toList(growable: false),
      countries: filters.origins.toList(growable: false),
      originalLanguages: filters.originalLanguages.toList(growable: false),
      statuses: filters.statuses.toList(growable: false),
      yearFrom: from,
      yearTo: to,
      runtimeMin: runtimeMin,
      runtimeMax: runtimeMax,
      minScore: score,
      sort: tmdbSortFor(filters.sort),
    );
  }

  /// See All keeps the selected chip's real constraints and adds the sheet's
  /// filters on top.
  ///
  /// When the sheet sets a field, the sheet wins for that field: applying
  /// "Original language: English" over the Bollywood chip must not silently
  /// keep the Hindi constraint. The rail's movie/series type wins, because a
  /// TV format under "Trending Movies" would otherwise contradict the rail.
  TmdbBrowseParams mergeChip(TmdbChipCriteria chip) {
    final Set<String> mergedGenres =
        genres.isNotEmpty ? genres.toSet() : chip.genres.toSet();
    final Set<String> mergedFormats = <String>{...formats};
    if (chip.movie == true) {
      mergedFormats
        ..clear()
        ..add('Movie');
    } else if (chip.movie == false) {
      mergedFormats.remove('Movie');
      if (mergedFormats.isEmpty) mergedFormats.add('Series');
    }
    final Set<String> mergedCountries =
        countries.isNotEmpty ? countries.toSet() : chip.countries.toSet();
    final Set<String> mergedLanguages = originalLanguages.isNotEmpty
        ? originalLanguages.toSet()
        : chip.languages.toSet();
    final Set<String> mergedStatuses = statuses.isNotEmpty
        ? statuses.toSet()
        : <String>{if (chip.status != null) chip.status!};
    return TmdbBrowseParams(
      genres: mergedGenres.toList(growable: false),
      excludedGenres: excludedGenres,
      formats: mergedFormats.toList(growable: false),
      countries: mergedCountries.toList(growable: false),
      originalLanguages: mergedLanguages.toList(growable: false),
      statuses: mergedStatuses.toList(growable: false),
      yearFrom: yearFrom,
      yearTo: yearTo,
      runtimeMin: runtimeMin,
      runtimeMax: runtimeMax,
      minScore: minScore,
      sort: sort,
    );
  }
}

String tmdbSortFor(ContentSort sort) {
  switch (sort) {
    case ContentSort.relevance:
    case ContentSort.popular:
      return 'popular';
    case ContentSort.trending:
      return 'trending';
    case ContentSort.newest:
      return 'newest';
    case ContentSort.rating:
      return 'rating';
    case ContentSort.az:
      return 'az';
  }
}

/// Helper for tests and diagnostics: the exact language codes a chip sends.
Set<String> tmdbChipLanguages(TmdbChipCriteria criteria) => <String>{
      for (final String name in criteria.languages)
        if (tmdbLanguageCode(name) != null) tmdbLanguageCode(name)!,
    };

/// CR-74: rank the genres saved in the local library. TMDB has no user
/// profiles here, so the Recommended rail only reuses genres the user already
/// saved; unknown labels are ignored and the result is capped at three.
List<String> rankTmdbLibraryGenres(Iterable<List<String>> titleGenres) {
  final Map<String, int> counts = <String, int>{};
  for (final List<String> genres in titleGenres) {
    for (final String genre in genres) {
      if (!kMovieTvGenreNames.contains(genre)) continue;
      counts.update(genre, (int value) => value + 1, ifAbsent: () => 1);
    }
  }
  final List<String> ranked = counts.keys.toList()
    ..sort((String a, String b) {
      final int byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return ranked.take(3).toList(growable: false);
}
