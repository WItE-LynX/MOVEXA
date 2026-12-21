import 'package:flutter/material.dart';

import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// CR-57/58: one selectable option under a Home rail.
///
/// Every field is a real predicate over [MediaTitle]. An empty field means
/// "do not constrain on this". [isAll] is explicit so an "All" chip can never
/// be mistaken for a chip with no criteria (which would silently match
/// everything after a typo).
class RailChip {
  const RailChip({
    required this.id,
    required this.label,
    this.isAll = false,
    this.formats = const <String>{},
    this.kinds = const <String>{},
    this.origins = const <String>{},
    this.regions = const <String>{},
    this.genres = const <String>{},
    this.tags = const <String>{},
    this.statuses = const <String>{},
    this.orInCinemas = false,
    this.colours = const <String>{},
    this.demographics = const <String>{},
    this.audio = const <String>{},
    this.minYear,
    this.maxYear,
    this.minEpisodes,
    this.maxEpisodes,
    this.withinDays,
    this.futureDays,
    this.thisYear = false,
    this.inCinemas,
    this.newRelease,
  });

  final String id;
  final String label;
  final bool isAll;
  final Set<String> formats;
  final Set<String> kinds;
  final Set<String> origins;
  final Set<String> regions;
  final Set<String> genres;
  final Set<String> tags;
  final Set<String> statuses;

  /// A movie currently in cinemas counts as "airing" for the Airing Now rail
  /// even though its release status is Released.
  final bool orInCinemas;

  final Set<String> colours;
  final Set<String> demographics;
  final Set<String> audio;
  final int? minYear;
  final int? maxYear;
  final int? minEpisodes;
  final int? maxEpisodes;

  /// Released within this many days before [now]. 0 means today only.
  final int? withinDays;

  /// Releases up to this many days after [now].
  final int? futureDays;

  /// Matches the current calendar year.
  final bool thisYear;

  final bool? inCinemas;
  final bool? newRelease;

  bool matches(MediaTitle title, {DateTime? now}) {
    if (isAll) return true;
    if (formats.isNotEmpty && !formats.contains(title.format)) return false;
    if (kinds.isNotEmpty && !kinds.contains(title.kind)) return false;
    if (origins.isNotEmpty && !origins.contains(title.origin)) return false;
    if (regions.isNotEmpty && !regions.contains(title.region)) return false;
    if (genres.isNotEmpty &&
        !title.genres.any((String genre) => genres.contains(genre))) {
      return false;
    }
    if (tags.isNotEmpty &&
        !title.tags.any((String tag) => tags.contains(tag))) {
      return false;
    }
    if (statuses.isNotEmpty &&
        !statuses.contains(title.status) &&
        !(orInCinemas && title.inCinemas)) {
      return false;
    }
    if (colours.isNotEmpty && !colours.contains(title.colour)) return false;
    if (demographics.isNotEmpty && !demographics.contains(title.demographic)) {
      return false;
    }
    if (audio.isNotEmpty &&
        !audio.contains(title.audio) &&
        !audio.contains(title.originalLanguage) &&
        !title.dubLanguages.any(audio.contains)) {
      return false;
    }
    final int year = title.releaseYear;
    if (minYear != null && year < minYear!) return false;
    if (maxYear != null && year > maxYear!) return false;
    if (minEpisodes != null && title.episodes < minEpisodes!) return false;
    if (maxEpisodes != null && title.episodes > maxEpisodes!) return false;
    if (inCinemas != null && title.inCinemas != inCinemas) return false;
    if (newRelease != null && title.newRelease != newRelease) return false;
    final DateTime today = now ?? DateTime.now();
    if (thisYear && year != today.year) return false;
    final DateTime? release = title.releaseDateTime;
    if (withinDays != null) {
      if (release == null) return false;
      final int days = _day(today).difference(_day(release)).inDays;
      if (days < 0 || days > withinDays!) return false;
    }
    if (futureDays != null) {
      if (release == null) return false;
      final int days = _day(release).difference(_day(today)).inDays;
      if (days < 0 || days > futureDays!) return false;
    }
    // A chip with no criteria and no isAll flag is a data bug, not "match all".
    return formats.isNotEmpty ||
        kinds.isNotEmpty ||
        origins.isNotEmpty ||
        regions.isNotEmpty ||
        genres.isNotEmpty ||
        tags.isNotEmpty ||
        statuses.isNotEmpty ||
        colours.isNotEmpty ||
        demographics.isNotEmpty ||
        audio.isNotEmpty ||
        minYear != null ||
        maxYear != null ||
        minEpisodes != null ||
        maxEpisodes != null ||
        withinDays != null ||
        futureDays != null ||
        thisYear ||
        orInCinemas ||
        inCinemas != null ||
        newRelease != null;
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

enum RailSort { featured, recent, rating, upcoming, alphabetical }

/// One configurable Home rail.
class RailDefinition {
  const RailDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.base,
    this.chips = const <RailChip>[],
    this.sort = RailSort.featured,
    this.centered = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final RailChip base;
  final List<RailChip> chips;
  final RailSort sort;

  /// Centres the header, chips and a short poster row. Used by the two
  /// "Original" drama rails so their names read as a titled collection.
  final bool centered;

  bool get hasChips => chips.length > 1;
}

const RailChip _all = RailChip(id: 'all', label: 'All', isAll: true);

const Set<String> _movieFormats = <String>{'Movie'};
const Set<String> _seriesFormats = <String>{
  'Series',
  'Mini-series',
  'Reality',
  'Documentary',
};
const Set<String> _dramaGenres = <String>{'Drama'};
const Set<String> _asianOrigins = <String>{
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
};
const Set<String> _westernOrigins = <String>{
  'United States',
  'United Kingdom',
  'Canada',
  'Australia',
  'Ireland',
};

const List<RailChip> _recentlyReleasedChips = <RailChip>[
  _all,
  RailChip(id: 'movies', label: 'Movies', formats: _movieFormats),
  RailChip(id: 'series', label: 'Series', formats: _seriesFormats),
  RailChip(id: 'dramas', label: 'All Dramas', genres: _dramaGenres),
  RailChip(
    id: 'kdramas',
    label: 'K-Dramas',
    origins: <String>{'South Korea'},
    genres: _dramaGenres,
  ),
  RailChip(
    id: 'cdramas',
    label: 'Chinese Dramas',
    origins: <String>{'China'},
    genres: _dramaGenres,
  ),
];

const List<RailChip> _trendingMoviesChips = <RailChip>[
  _all,
  RailChip(id: 'cinemas', label: 'Cinemas', inCinemas: true),
  RailChip(id: 'top', label: 'Top Movies', tags: <String>{'Top'}),
  RailChip(id: 'popular', label: 'Popular Movies', tags: <String>{'Popular'}),
  RailChip(id: 'bollywood', label: 'Bollywood', tags: <String>{'Bollywood'}),
  RailChip(
    id: 'south-indian',
    label: 'South Indian',
    tags: <String>{'South Indian'},
  ),
  RailChip(id: 'hollywood', label: 'Hollywood', tags: <String>{'Hollywood'}),
  RailChip(
    id: 'new-bengali',
    label: 'New Bengali',
    tags: <String>{'Bengali'},
    newRelease: true,
  ),
  RailChip(
    id: 'new-punjabi',
    label: 'New Punjabi',
    tags: <String>{'Punjabi'},
    newRelease: true,
  ),
  RailChip(id: 'new-release', label: 'New Release', newRelease: true),
];

const List<RailChip> _trendingSeriesChips = <RailChip>[
  _all,
  RailChip(id: 'top', label: 'Top Series', tags: <String>{'Top'}),
  RailChip(id: 'popular', label: 'Popular Series', tags: <String>{'Popular'}),
  RailChip(
    id: 'asian',
    label: 'Asian Drama',
    origins: _asianOrigins,
    genres: _dramaGenres,
  ),
  RailChip(
    id: 'indian',
    label: 'Indian Drama',
    origins: <String>{'India'},
    genres: _dramaGenres,
  ),
  RailChip(
    id: 'kdrama',
    label: 'K-Drama',
    origins: <String>{'South Korea'},
    genres: _dramaGenres,
  ),
  RailChip(
    id: 'cdrama',
    label: 'C-Drama',
    origins: <String>{'China'},
    genres: _dramaGenres,
  ),
  RailChip(id: 'reality', label: 'Reality TV', formats: <String>{'Reality'}),
  RailChip(
    id: 'western',
    label: 'Western TV',
    origins: _westernOrigins,
    formats: _seriesFormats,
  ),
  RailChip(
    id: 'pakistani',
    label: 'Pakistani TV',
    origins: <String>{'Pakistan'},
  ),
  RailChip(id: 'turkish', label: 'Turkish TV', origins: <String>{'Turkey'}),
  RailChip(id: 'new-release', label: 'New Release', newRelease: true),
];

const List<RailChip> _typeChips = <RailChip>[
  _all,
  RailChip(id: 'movies', label: 'Movies', formats: _movieFormats),
  RailChip(id: 'series', label: 'TV Series', formats: _seriesFormats),
  RailChip(id: 'dramas', label: 'All Dramas', genres: _dramaGenres),
];
const List<RailChip> _dramaChips = <RailChip>[
  _all,
  RailChip(id: 'movies', label: 'Movies', formats: _movieFormats),
  RailChip(id: 'series', label: 'TV Series', formats: _seriesFormats),
  RailChip(id: 'dramas', label: 'Dramas', genres: _dramaGenres),
];
const List<RailChip> _recommendedMovieChips = <RailChip>[
  _all,
  RailChip(id: 'movies', label: 'Movies', formats: _movieFormats),
  RailChip(id: 'series', label: 'TV Series', formats: _seriesFormats),
  RailChip(id: 'dramas', label: 'Dramas', genres: _dramaGenres),
];

const List<RailChip> _animeKindChips = <RailChip>[
  _all,
  RailChip(
    id: 'japanese',
    label: 'Japanese Anime',
    kinds: <String>{'Anime (Japan)'},
  ),
  RailChip(
    id: 'donghua',
    label: 'Donghua',
    kinds: <String>{'Donghua (China)'},
  ),
  RailChip(
    id: 'korean',
    label: 'Korean',
    kinds: <String>{'Korean animation'},
  ),
  RailChip(
    id: 'western',
    label: 'Western',
    kinds: <String>{'Western animation'},
  ),
];

const List<RailChip> _freshReleaseChips = <RailChip>[
  _all,
  RailChip(id: 'today', label: 'Today', withinDays: 0),
  RailChip(id: 'week', label: 'This Week', withinDays: 7),
  RailChip(id: 'month', label: 'This Month', withinDays: 30),
  RailChip(
    id: 'japanese',
    label: 'Japanese Anime',
    kinds: <String>{'Anime (Japan)'},
  ),
  RailChip(
    id: 'donghua',
    label: 'Donghua',
    kinds: <String>{'Donghua (China)'},
  ),
];

const List<RailChip> _classicChips = <RailChip>[
  _all,
  RailChip(id: '90s', label: '90s', minYear: 1990, maxYear: 1999),
  RailChip(id: '2000s', label: '2000s', minYear: 2000, maxYear: 2009),
  RailChip(id: '2010s', label: '2010s', minYear: 2010, maxYear: 2019),
  RailChip(
    id: 'cult',
    label: 'Cult Classics',
    tags: <String>{'Cult Classic', 'Cult'},
  ),
  RailChip(id: 'mecha', label: 'Mecha', genres: <String>{'Mecha'}),
  RailChip(id: 'shonen', label: 'Shonen', tags: <String>{'Shounen'}),
];

const List<RailChip> _isekaiChips = <RailChip>[
  _all,
  RailChip(
    id: 'reborn',
    label: 'Reborn Adventure',
    tags: <String>{'Reborn Adventure', 'Reincarnation'},
  ),
  RailChip(
    id: 'game',
    label: 'Trapped in a Game',
    tags: <String>{
      'Trapped in a Game',
      'Video Game',
      'Video Games',
      'Virtual World',
    },
  ),
  RailChip(
    id: 'summoned',
    label: 'Summoned Hero',
    tags: <String>{'Summoned Hero', 'Summoned'},
  ),
  RailChip(
    id: 'overpowered',
    label: 'Overpowered Hero',
    tags: <String>{
      'Overpowered Hero',
      'Overpowered Protagonist',
      'Overpowered',
    },
  ),
  RailChip(
    id: 'royal',
    label: 'Royal and Nobility',
    tags: <String>{'Royal and Nobility', 'Royalty', 'Nobility'},
  ),
  RailChip(
    id: 'chance',
    label: 'One More Chance',
    tags: <String>{'One More Chance', 'Time Loop'},
  ),
];

const List<RailChip> _inProgressChips = <RailChip>[
  _all,
  RailChip(
    id: 'just-started',
    label: 'Just Started',
    statuses: <String>{'Airing', 'Ongoing'},
    maxEpisodes: 12,
  ),
  RailChip(
    id: 'long-running',
    label: 'Long-running',
    statuses: <String>{'Airing', 'Ongoing'},
    minEpisodes: 100,
  ),
  RailChip(
    id: 'japanese',
    label: 'Japanese Anime',
    kinds: <String>{'Anime (Japan)'},
  ),
  RailChip(
    id: 'donghua',
    label: 'Donghua',
    kinds: <String>{'Donghua (China)'},
  ),
];

const List<RailChip> _animeFormatChips = <RailChip>[
  _all,
  RailChip(id: 'series', label: 'Series', formats: <String>{'TV', 'TV Short'}),
  RailChip(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
  RailChip(id: 'ova', label: 'OVA', formats: <String>{'OVA'}),
];

const List<RailChip> _comingSoonChips = <RailChip>[
  _all,
  RailChip(
    id: 'next-season',
    label: 'Next Season',
    statuses: <String>{'Upcoming'},
    futureDays: 180,
  ),
  RailChip(
    id: 'this-year',
    label: 'This Year',
    statuses: <String>{'Upcoming'},
    thisYear: true,
  ),
  RailChip(
    id: 'announced',
    label: 'Announced',
    statuses: <String>{'Upcoming'},
  ),
];

const List<RailChip> _recommendedAnimeChips = <RailChip>[
  _all,
  RailChip(id: 'series', label: 'Series', formats: <String>{'TV', 'TV Short'}),
  RailChip(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
];

const List<RailChip> _mangaKindChips = <RailChip>[
  _all,
  RailChip(id: 'manga', label: 'Manga', kinds: <String>{'Manga'}),
  RailChip(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailChip(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
  RailChip(id: 'webcomic', label: 'Webcomic', kinds: <String>{'Webcomic'}),
];

const List<RailChip> _mangaDemographicChips = <RailChip>[
  _all,
  RailChip(id: 'shonen', label: 'Shonen', demographics: <String>{'Shonen'}),
  RailChip(id: 'shojo', label: 'Shojo', demographics: <String>{'Shojo'}),
  RailChip(id: 'seinen', label: 'Seinen', demographics: <String>{'Seinen'}),
  RailChip(id: 'josei', label: 'Josei', demographics: <String>{'Josei'}),
];

const List<RailChip> _mangaTopChips = <RailChip>[
  _all,
  RailChip(id: 'manga', label: 'Manga', kinds: <String>{'Manga'}),
  RailChip(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailChip(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
  RailChip(
      id: 'full-colour',
      label: 'Full Colour',
      colours: <String>{'Full colour'}),
];

const List<RailChip> _mangaNewChips = <RailChip>[
  _all,
  RailChip(id: 'week', label: 'This Week', withinDays: 7),
  RailChip(id: 'month', label: 'This Month', withinDays: 30),
  RailChip(id: 'one-shot', label: 'One-shots', formats: <String>{'One-shot'}),
];

const List<RailChip> _fullColourChips = <RailChip>[
  _all,
  RailChip(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailChip(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
  RailChip(id: 'webcomic', label: 'Webcomic', kinds: <String>{'Webcomic'}),
];

const List<RailChip> _completedMangaChips = <RailChip>[
  _all,
  RailChip(id: 'short', label: 'Short', maxEpisodes: 30),
  RailChip(id: 'long', label: 'Long', minEpisodes: 101),
  RailChip(
    id: 'award',
    label: 'Award Winners',
    tags: <String>{'Award Winner', 'Award Winning'},
  ),
];

const List<RailChip> _readingComingChips = <RailChip>[
  _all,
  RailChip(
    id: 'this-year',
    label: 'This Year',
    statuses: <String>{'Upcoming'},
    thisYear: true,
  ),
  RailChip(
    id: 'announced',
    label: 'Announced',
    statuses: <String>{'Upcoming'},
  ),
];

const List<RailChip> _recommendedMangaChips = <RailChip>[
  _all,
  RailChip(id: 'manga', label: 'Manga', kinds: <String>{'Manga'}),
  RailChip(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailChip(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
];

const List<RailChip> _novelKindChips = <RailChip>[
  _all,
  RailChip(
    id: 'light-novel',
    label: 'Light Novel',
    kinds: <String>{'Light novel'},
  ),
  RailChip(id: 'web-novel', label: 'Web Novel', kinds: <String>{'Web novel'}),
  RailChip(
    id: 'chinese-web-novel',
    label: 'Chinese Web Novel',
    kinds: <String>{'Chinese web novel'},
  ),
  RailChip(
    id: 'korean-novel',
    label: 'Korean Novel',
    kinds: <String>{'Korean novel'},
  ),
];

const List<RailChip> _novelGenreChips = <RailChip>[
  _all,
  RailChip(id: 'fantasy', label: 'Fantasy', genres: <String>{'Fantasy'}),
  RailChip(id: 'romance', label: 'Romance', genres: <String>{'Romance'}),
  RailChip(id: 'action', label: 'Action', genres: <String>{'Action'}),
  RailChip(
    id: 'slice-of-life',
    label: 'Slice of Life',
    genres: <String>{'Slice of Life'},
  ),
];

const List<RailChip> _novelTopChips = <RailChip>[
  _all,
  RailChip(
    id: 'light-novel',
    label: 'Light Novel',
    kinds: <String>{'Light novel'},
  ),
  RailChip(id: 'web-novel', label: 'Web Novel', kinds: <String>{'Web novel'}),
];

const List<RailChip> _novelNewChips = <RailChip>[
  _all,
  RailChip(id: 'week', label: 'This Week', withinDays: 7),
  RailChip(id: 'month', label: 'This Month', withinDays: 30),
];

const List<RailChip> _reincarnationChips = <RailChip>[
  _all,
  RailChip(
    id: 'reborn',
    label: 'Reborn',
    tags: <String>{'Reborn', 'Reincarnation'},
  ),
  RailChip(
    id: 'transmigrated',
    label: 'Transmigrated',
    tags: <String>{'Transmigrated', 'Transmigration', 'Isekai'},
  ),
  RailChip(
    id: 'game',
    label: 'Trapped in a Game',
    tags: <String>{
      'Trapped in a Game',
      'Video Game',
      'Video Games',
      'Virtual World',
    },
  ),
  RailChip(
    id: 'summoned',
    label: 'Summoned Hero',
    tags: <String>{'Summoned Hero', 'Summoned'},
  ),
];

const List<RailChip> _completedNovelChips = <RailChip>[
  _all,
  RailChip(id: 'short', label: 'Short', maxEpisodes: 30),
  RailChip(id: 'epic', label: 'Epic Length', minEpisodes: 101),
];

const List<RailChip> _recommendedNovelChips = <RailChip>[
  _all,
  RailChip(
    id: 'light-novel',
    label: 'Light Novel',
    kinds: <String>{'Light novel'},
  ),
  RailChip(id: 'web-novel', label: 'Web Novel', kinds: <String>{'Web novel'}),
];

/// CR-57/58: exactly nine content rails per type, in the task's order.
///
/// The first Home block (Continue Watching/Reading) is fixed and not listed.
const Map<ContentType, List<RailDefinition>> _catalogue =
    <ContentType, List<RailDefinition>>{
  ContentType.movieTv: <RailDefinition>[
    RailDefinition(
      id: 'nowPlaying',
      title: 'Now Playing',
      subtitle: 'Sample popularity order · live stats with accounts',
      icon: Icons.play_circle_outline_rounded,
      base: _all,
    ),
    RailDefinition(
      id: 'recentlyReleased',
      title: 'Recently Released',
      subtitle: 'New films and seasons',
      icon: Icons.fiber_new_outlined,
      base: RailChip(id: 'recent', label: 'Recent', newRelease: true),
      chips: _recentlyReleasedChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'airingNow',
      title: 'Airing Now',
      subtitle: 'Shows releasing this week',
      icon: Icons.podcasts_rounded,
      base: RailChip(
        id: 'airing',
        label: 'Airing',
        statuses: <String>{'Airing', 'Ongoing'},
        orInCinemas: true,
      ),
      chips: _recentlyReleasedChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'trendingNow',
      title: 'Trending Now',
      subtitle: 'Movies and series mixed',
      icon: Icons.trending_up_rounded,
      base: _all,
    ),
    RailDefinition(
      id: 'trendingMovies',
      title: 'Trending Movies',
      subtitle: 'In cinemas and streaming',
      icon: Icons.movie_outlined,
      base: RailChip(id: 'movies', label: 'Movies', formats: _movieFormats),
      chips: _trendingMoviesChips,
    ),
    RailDefinition(
      id: 'trendingSeries',
      title: 'Trending TV Series',
      subtitle: 'Shows everyone is following',
      icon: Icons.live_tv_outlined,
      base: RailChip(id: 'series', label: 'Series', formats: _seriesFormats),
      chips: _trendingSeriesChips,
    ),
    RailDefinition(
      id: 'originalKdrama',
      title: 'Original KDrama',
      subtitle: 'Korean series, A to Z',
      icon: Icons.theater_comedy_outlined,
      base: RailChip(
        id: 'original-kdrama',
        label: 'Original KDrama',
        origins: <String>{'South Korea'},
        formats: _seriesFormats,
        genres: _dramaGenres,
      ),
      sort: RailSort.alphabetical,
      centered: true,
    ),
    RailDefinition(
      id: 'originalCdrama',
      title: 'Original CDrama',
      subtitle: 'Chinese series, A to Z',
      icon: Icons.theater_comedy_outlined,
      base: RailChip(
        id: 'original-cdrama',
        label: 'Original CDrama',
        origins: <String>{'China'},
        formats: _seriesFormats,
        genres: _dramaGenres,
      ),
      sort: RailSort.alphabetical,
      centered: true,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated titles',
      icon: Icons.star_outline_rounded,
      base: _all,
      chips: _typeChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'upcoming',
      title: 'Upcoming',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
      base: RailChip(
        id: 'upcoming',
        label: 'Upcoming',
        statuses: <String>{'Upcoming'},
      ),
      chips: _dramaChips,
      sort: RailSort.upcoming,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
      base: _all,
      chips: _recommendedMovieChips,
      sort: RailSort.rating,
    ),
  ],
  ContentType.anime: <RailDefinition>[
    RailDefinition(
      id: 'trendingNow',
      title: 'Trending Now',
      subtitle: 'What is popular today',
      icon: Icons.trending_up_rounded,
      base: _all,
      chips: _animeKindChips,
    ),
    RailDefinition(
      id: 'freshReleases',
      title: 'Fresh Releases',
      subtitle: 'New episodes this week',
      icon: Icons.fiber_new_outlined,
      base: RailChip(
        id: 'fresh',
        label: 'Fresh',
        statuses: <String>{'Airing', 'Ongoing'},
      ),
      chips: _freshReleaseChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'airingNow',
      title: 'Airing Now',
      subtitle: 'Currently broadcasting',
      icon: Icons.podcasts_rounded,
      base: RailChip(
        id: 'airing',
        label: 'Airing',
        statuses: <String>{'Airing', 'Ongoing'},
      ),
      chips: _animeKindChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'classicAnime',
      title: 'Classic Anime',
      subtitle: 'Favourites from earlier decades',
      icon: Icons.movie_filter_outlined,
      base: RailChip(
        id: 'classic',
        label: 'Classic',
        maxYear: 2019,
        minYear: 1990,
      ),
      chips: _classicChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'isekai',
      title: 'Welcome to Another World',
      subtitle: 'Isekai and other-world stories',
      icon: Icons.auto_awesome_outlined,
      base: RailChip(id: 'isekai', label: 'Isekai', tags: <String>{'Isekai'}),
      chips: _isekaiChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'inProgress',
      title: 'In Progress',
      subtitle: 'Ongoing series to start now',
      icon: Icons.hourglass_bottom_rounded,
      base: RailChip(
        id: 'ongoing',
        label: 'Ongoing',
        statuses: <String>{'Airing', 'Ongoing'},
      ),
      chips: _inProgressChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated anime',
      icon: Icons.star_outline_rounded,
      base: _all,
      chips: _animeFormatChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'comingSoon',
      title: 'Coming Soon',
      subtitle: 'Announced for the next slate',
      icon: Icons.event_outlined,
      base: RailChip(
        id: 'upcoming',
        label: 'Upcoming',
        statuses: <String>{'Upcoming'},
      ),
      chips: _comingSoonChips,
      sort: RailSort.upcoming,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
      base: _all,
      chips: _recommendedAnimeChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'animeMovies',
      title: 'Anime Movies',
      subtitle: 'Feature-length stories',
      icon: Icons.movie_outlined,
      base: RailChip(
        id: 'anime-movies',
        label: 'Movies',
        formats: <String>{'Movie'},
      ),
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'animeRomance',
      title: 'Romance Anime',
      subtitle: 'Slow burns and confessions',
      icon: Icons.favorite_border_rounded,
      base: RailChip(
        id: 'anime-romance',
        label: 'Romance',
        genres: <String>{'Romance'},
      ),
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'animeSports',
      title: 'Sports Anime',
      subtitle: 'Training arcs and final whistles',
      icon: Icons.sports_basketball_outlined,
      base: RailChip(
        id: 'anime-sports',
        label: 'Sports',
        genres: <String>{'Sports'},
      ),
      sort: RailSort.rating,
    ),
  ],
  ContentType.manga: <RailDefinition>[
    RailDefinition(
      id: 'latestChapters',
      title: 'Latest Chapters',
      subtitle: 'Newest local chapter drops',
      icon: Icons.fiber_new_outlined,
      base: _all,
      chips: _mangaKindChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'trendingNow',
      title: 'Trending Now',
      subtitle: 'What readers open today',
      icon: Icons.trending_up_rounded,
      base: _all,
      chips: _mangaKindChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'popularThisWeek',
      title: 'Popular This Week',
      subtitle: 'Weekly reader favourites',
      icon: Icons.local_fire_department_outlined,
      base: _all,
      chips: _mangaDemographicChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated manga',
      icon: Icons.star_outline_rounded,
      base: _all,
      chips: _mangaTopChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh volumes and one-shots',
      icon: Icons.menu_book_outlined,
      base: _all,
      chips: _mangaNewChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'fullColour',
      title: 'Full-Colour Picks',
      subtitle: 'Colour-first reading',
      icon: Icons.palette_outlined,
      base: RailChip(
        id: 'full-colour',
        label: 'Full colour',
        colours: <String>{'Full colour'},
      ),
      chips: _fullColourChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed Series',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
      base: RailChip(
        id: 'completed',
        label: 'Completed',
        statuses: <String>{'Completed'},
      ),
      chips: _completedMangaChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'comingSoon',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
      base: RailChip(
        id: 'upcoming',
        label: 'Upcoming',
        statuses: <String>{'Upcoming'},
      ),
      chips: _readingComingChips,
      sort: RailSort.upcoming,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
      base: _all,
      chips: _recommendedMangaChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'mangaAction',
      title: 'Action Manga',
      subtitle: 'Fights, chases and tournaments',
      icon: Icons.bolt_rounded,
      base: RailChip(
        id: 'manga-action',
        label: 'Action',
        genres: <String>{'Action'},
      ),
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'mangaRomance',
      title: 'Romance Manga',
      subtitle: 'Meet-cutes and slow burns',
      icon: Icons.favorite_border_rounded,
      base: RailChip(
        id: 'manga-romance',
        label: 'Romance',
        genres: <String>{'Romance'},
      ),
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'mangaFantasy',
      title: 'Fantasy Manga',
      subtitle: 'Magic systems and new worlds',
      icon: Icons.auto_awesome_outlined,
      base: RailChip(
        id: 'manga-fantasy',
        label: 'Fantasy',
        genres: <String>{'Fantasy'},
      ),
      sort: RailSort.rating,
    ),
  ],
  ContentType.novel: <RailDefinition>[
    RailDefinition(
      id: 'latestChapters',
      title: 'Latest Chapters',
      subtitle: 'Newest local chapter drops',
      icon: Icons.fiber_new_outlined,
      base: _all,
      chips: _novelKindChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'trendingNow',
      title: 'Trending Now',
      subtitle: 'What readers open today',
      icon: Icons.trending_up_rounded,
      base: _all,
      chips: _novelKindChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'popularThisWeek',
      title: 'Popular This Week',
      subtitle: 'Weekly reader favourites',
      icon: Icons.local_fire_department_outlined,
      base: _all,
      chips: _novelGenreChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated novels',
      icon: Icons.star_outline_rounded,
      base: _all,
      chips: _novelTopChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh in the local catalogue',
      icon: Icons.auto_stories_outlined,
      base: _all,
      chips: _novelNewChips,
      sort: RailSort.recent,
    ),
    RailDefinition(
      id: 'reincarnation',
      title: 'Reincarnation and Other Worlds',
      subtitle: 'Second chances and new lives',
      icon: Icons.autorenew_rounded,
      base: RailChip(
        id: 'reincarnation',
        label: 'Reincarnation',
        tags: <String>{
          'Reborn',
          'Transmigrated',
          'Trapped in a Game',
          'Summoned Hero',
          'Reincarnation',
          'Transmigration',
          'Video Game',
          'Video Games',
          'Virtual World',
        },
      ),
      chips: _reincarnationChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed Novels',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
      base: RailChip(
        id: 'completed',
        label: 'Completed',
        statuses: <String>{'Completed'},
      ),
      chips: _completedNovelChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'comingSoon',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
      base: RailChip(
        id: 'upcoming',
        label: 'Upcoming',
        statuses: <String>{'Upcoming'},
      ),
      chips: _readingComingChips,
      sort: RailSort.upcoming,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
      base: _all,
      chips: _recommendedNovelChips,
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'novelRomance',
      title: 'Romance Novels',
      subtitle: 'Second chances and slow confessions',
      icon: Icons.favorite_border_rounded,
      base: RailChip(
        id: 'novel-romance',
        label: 'Romance',
        genres: <String>{'Romance'},
      ),
      sort: RailSort.rating,
    ),
    RailDefinition(
      id: 'novelFantasy',
      title: 'Fantasy Novels',
      subtitle: 'Kingdoms, magic and long journeys',
      icon: Icons.auto_awesome_outlined,
      base: RailChip(
        id: 'novel-fantasy',
        label: 'Fantasy',
        genres: <String>{'Fantasy'},
      ),
      sort: RailSort.rating,
    ),
  ],
};

List<RailDefinition> homeRailsFor(ContentType type) =>
    _catalogue[type] ?? const <RailDefinition>[];

List<String> defaultRailIdsFor(ContentType type) =>
    homeRailsFor(type).map((RailDefinition rail) => rail.id).toList(
          growable: false,
        );

RailDefinition? railById(ContentType type, String id) {
  for (final RailDefinition rail in homeRailsFor(type)) {
    if (rail.id == id) return rail;
  }
  return null;
}

/// CR-57/58: the rail's chips that really have results in [titles].
///
/// This is what Home and See All render, so an empty chip is never shown.
List<RailChip> availableRailChipsFor(
  ContentType type,
  String railId,
  Iterable<MediaTitle> titles, {
  DateTime? now,
}) {
  final RailDefinition? rail = railById(type, railId);
  if (rail == null || rail.chips.isEmpty) return const <RailChip>[];
  return rail.chips
      .where(
        (RailChip chip) =>
            chip.isAll ||
            titles.any((MediaTitle title) => chip.matches(title, now: now)),
      )
      .toList(growable: false);
}

/// All catalogue titles that belong in a rail before a chip is chosen.
List<MediaTitle> railTitlesFor(
  ContentType type,
  String railId,
  Iterable<MediaTitle> titles, {
  DateTime? now,
}) {
  final RailDefinition? rail = railById(type, railId);
  if (rail == null) return const <MediaTitle>[];
  return sortRailTitles(
    titles
        .where((MediaTitle title) => rail.base.matches(title, now: now))
        .toList(growable: false),
    rail.sort,
  );
}

List<MediaTitle> sortRailTitles(List<MediaTitle> titles, RailSort sort) {
  final List<MediaTitle> sorted = List<MediaTitle>.of(titles);
  switch (sort) {
    case RailSort.featured:
      break;
    case RailSort.recent:
      sorted.sort((MediaTitle a, MediaTitle b) {
        final DateTime? left = a.releaseDateTime;
        final DateTime? right = b.releaseDateTime;
        if (left != null && right != null) return right.compareTo(left);
        return b.year.compareTo(a.year);
      });
    case RailSort.rating:
      sorted.sort((MediaTitle a, MediaTitle b) => b.rating.compareTo(a.rating));
    case RailSort.upcoming:
      sorted.sort((MediaTitle a, MediaTitle b) {
        final DateTime? left = a.releaseDateTime;
        final DateTime? right = b.releaseDateTime;
        if (left != null && right != null) return left.compareTo(right);
        return a.year.compareTo(b.year);
      });
    case RailSort.alphabetical:
      sorted.sort(
        (MediaTitle a, MediaTitle b) =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
  }
  return sorted;
}

/// How many days a Home row or chip keeps its hand-picked titles before the
/// selection rotates to the next set. Matches the "every 2–3 days" rhythm the
/// sample feed promises, so Home does not reshuffle on every launch.
const int kHomeRotationDays = 3;

/// Titles one Home row/chip shows per rotation period. Kept small enough that
/// each new period visibly brings fresh posters to the front.
const int kHomeRotationLimit = 14;

/// Only the top slice of a sorted rail pool is rotated, so a "Top Rated" or
/// "Latest" row never drifts down to the bottom of its own ranking.
const int kHomeRotationPoolCap = 42;

/// Local-calendar period index for Home rotation (0 = first 3 days from the
/// epoch). Uses UTC midnight of the local date so DST shifts never skip or
/// repeat a day inside a period.
int homeRotationPeriod(DateTime now) {
  final int day = DateTime.utc(now.year, now.month, now.day)
          .millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return day ~/ kHomeRotationDays;
}

int _homeRotationHash(String seed) {
  int hash = 0x811c9dc5;
  for (final int unit in seed.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

int _homeRotationGcd(int a, int b) {
  while (b != 0) {
    final int next = a % b;
    a = b;
    b = next;
  }
  return a;
}

/// Rotates the visible window of a Home rail/chip once per [kHomeRotationDays]
/// without ever leaving the rail's own pool.
///
/// [pool] must already be filtered to the rail and selected chip's nature and
/// sorted by [sort] (as [railTitlesFor] does). Every period the window starts
/// at a new position (the stride is coprime with the pool length, so successive
/// periods never repeat the same selection) and is shown at most [limit] titles
/// in the rail's natural order. Small pools cycle their order so the row still
/// refreshes; bigger pools rotate through the top [poolCap] ranked titles.
List<MediaTitle> rotateHomeRailTitles(
  Iterable<MediaTitle> pool, {
  required String seed,
  RailSort sort = RailSort.featured,
  DateTime? now,
  int limit = kHomeRotationLimit,
  int poolCap = kHomeRotationPoolCap,
}) {
  final List<MediaTitle> all = List<MediaTitle>.of(pool);
  if (all.isEmpty || limit <= 0) return const <MediaTitle>[];
  final bool naturalOrderOnly =
      sort == RailSort.featured || sort == RailSort.alphabetical;
  final List<MediaTitle> base =
      naturalOrderOnly || poolCap <= 0 || all.length <= poolCap
          ? all
          : all.sublist(0, poolCap);
  if (base.length <= 1) {
    return List<MediaTitle>.unmodifiable(base.take(limit));
  }
  final int n = base.length;
  final int hash = _homeRotationHash(seed);
  final int period = homeRotationPeriod(now ?? DateTime.now());
  // Start the leap at a full window so consecutive periods show fresh posters
  // instead of sliding one title at a time, then nudge to a coprime stride so
  // the windows visit every position of the pool before repeating.
  int stride = limit < n ? limit : 1;
  while (stride < n && _homeRotationGcd(stride, n) != 1) {
    stride++;
  }
  if (stride >= n || _homeRotationGcd(stride, n) != 1) stride = 1;
  final int offset = ((hash % n) + period * stride) % n;
  if (n <= limit) {
    // Whole pool fits: cycle the order so the leading posters still change.
    return List<MediaTitle>.unmodifiable(<MediaTitle>[
      for (int i = 0; i < n; i++) base[(offset + i) % n],
    ]);
  }
  final List<MediaTitle> window = <MediaTitle>[
    for (int i = 0; i < limit; i++) base[(offset + i) % n],
  ];
  // Keep the rail's own ordering inside the rotated window (rating, date...).
  return List<MediaTitle>.unmodifiable(sortRailTitles(window, sort));
}

/// CR-40 compatibility: the old type-wide chips remain for callers that have
/// no rail context. Home and See All use the rail-specific chips above.
class RailSegment {
  const RailSegment({
    required this.id,
    required this.label,
    this.kinds = const <String>{},
    this.formats = const <String>{},
    this.chip,
  });

  factory RailSegment.fromChip(RailChip chip) =>
      RailSegment(id: chip.id, label: chip.label, chip: chip);

  final String id;
  final String label;
  final Set<String> kinds;
  final Set<String> formats;
  final RailChip? chip;

  bool get isMix => id == 'mix' || id == 'all';

  bool matches(MediaTitle title) {
    if (chip != null) return chip!.matches(title);
    if (isMix) return true;
    if (kinds.isNotEmpty && !kinds.contains(title.kind)) return false;
    if (formats.isNotEmpty && !formats.contains(title.format)) return false;
    return kinds.isNotEmpty || formats.isNotEmpty;
  }
}

const List<RailSegment> _movieSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
  RailSegment(id: 'series', label: 'Series', formats: <String>{'Series'}),
];
const List<RailSegment> _animeSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'series', label: 'Series', formats: <String>{'TV'}),
  RailSegment(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
];
const List<RailSegment> _mangaSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'manga', label: 'Manga', kinds: <String>{'Manga'}),
  RailSegment(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailSegment(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
];
const List<RailSegment> _novelSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(
    id: 'light-novels',
    label: 'Light novels',
    kinds: <String>{'Light novel'},
  ),
  RailSegment(
    id: 'web-novels',
    label: 'Web novels',
    kinds: <String>{'Web novel', 'Chinese web novel'},
  ),
];

List<RailSegment> railSegmentsFor(ContentType type) {
  switch (type) {
    case ContentType.movieTv:
      return _movieSegments;
    case ContentType.anime:
      return _animeSegments;
    case ContentType.manga:
      return _mangaSegments;
    case ContentType.novel:
      return _novelSegments;
  }
}

RailSegment railSegmentById(ContentType type, String id) {
  final List<RailSegment> segments = railSegmentsFor(type);
  for (final RailSegment segment in segments) {
    if (segment.id == id) return segment;
  }
  return segments.first;
}

/// Rail-specific chips as [RailSegment]s for the shared chip bar.
List<RailSegment> railSegmentsForRail(
  ContentType type,
  String railId,
  Iterable<MediaTitle> titles, {
  DateTime? now,
}) {
  return availableRailChipsFor(type, railId, titles, now: now)
      .map(RailSegment.fromChip)
      .toList(growable: false);
}

/// CR-40 session memory, deliberately not persisted. Each rail keeps its own
/// chip while the process is alive; a fresh start returns to Mix.
class RailFilterStore {
  RailFilterStore._();

  static final Map<String, String> _selected = <String, String>{};

  /// Home listens to this so a chip changed on a See All page is reflected
  /// when the user returns, without rebuilding on every unrelated frame.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static String segmentIdFor(ContentType type, String railId) {
    return _selected['${type.name}:$railId'] ?? 'mix';
  }

  static String? selectedIdFor(ContentType type, String railId) =>
      _selected['${type.name}:$railId'];

  static RailSegment segmentFor(ContentType type, String railId) {
    return railSegmentById(type, segmentIdFor(type, railId));
  }

  static void select(ContentType type, String railId, String segmentId) {
    final String key = '${type.name}:$railId';
    if (_selected[key] == segmentId) return;
    _selected[key] = segmentId;
    revision.value++;
  }

  static void reset() {
    _selected.clear();
    revision.value++;
  }
}
