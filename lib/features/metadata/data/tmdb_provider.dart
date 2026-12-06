import 'dart:async';

import '../../../core/content/content_type.dart';
import '../../../core/content/rail_catalogue.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'metadata_provider.dart';
import 'tmdb_client.dart';
import 'tmdb_mapping.dart';
import 'tmdb_models.dart';

/// Batch A6 CR-73: TMDB metadata provider for Movies & Series only.
///
/// It never returns streams, watch-provider data or user data. Kids Mode
/// applies a conservative certification/genre gate and unknown certification
/// is hidden.
class TmdbProvider implements MetadataProvider {
  TmdbProvider(this.client, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final TmdbClient client;
  final DateTime Function() _clock;

  final Map<bool, Future<Map<int, String>>> _genreMemo =
      <bool, Future<Map<int, String>>>{};

  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false}) async {
    if (type != ContentType.movieTv) {
      return const HomeFeed(
        mode: ContentType.movieTv,
        heroes: <MediaTitle>[],
        rows: <HomeRow>[],
      );
    }
    final Map<int, String> movieGenres = await _genreNames(isMovie: true);
    final Map<int, String> tvGenres = await _genreNames(isMovie: false);
    final Map<String, List<TmdbTitle>> railItems = <String, List<TmdbTitle>>{};

    if (kidsMode) {
      await _loadKidRails(railItems);
    } else {
      await _loadStandardRails(railItems);
    }

    final List<HomeRow> rows = <HomeRow>[];
    for (final RailDefinition rail in homeRailsFor(type)) {
      final List<TmdbTitle> raw = railItems[rail.id] ?? const <TmdbTitle>[];
      final List<MediaTitle> mapped = <MediaTitle>[];
      final Set<String> seen = <String>{};
      for (final TmdbTitle title in raw) {
        final MediaTitle media = mapTmdbTitle(
          title,
          genreNames: title.isMovie ? movieGenres : tvGenres,
          kidsMode: kidsMode,
        );
        if (media.title.isEmpty || !seen.add(media.id)) continue;
        if (kidsMode && !_kidListEntry(title, media)) continue;
        mapped.add(media);
      }
      if (mapped.isEmpty) continue;
      rows.add(
        HomeRow(
          id: rail.id,
          title: rail.title,
          items: <HomeRowItem>[
            for (final MediaTitle media in mapped.take(20)) HomeRowItem(media),
          ],
        ),
      );
    }
    // Heroes come from the already-filtered rails so Kids Mode can never leak
    // an adult or excluded-genre title into the carousel.
    final List<MediaTitle> heroes = <MediaTitle>[
      for (final HomeRow row in rows)
        for (final HomeRowItem item in row.items) item.title,
    ].take(5).toList(growable: false);
    return HomeFeed(mode: type, heroes: heroes, rows: rows);
  }

  bool _kidListEntry(TmdbTitle title, MediaTitle media) {
    if (title.adult) return false;
    for (final String genre in media.genres) {
      if (kTmdbKidExcludedGenres.contains(genre.toLowerCase())) return false;
    }
    return true;
  }

  Future<void> _loadStandardRails(Map<String, List<TmdbTitle>> out) async {
    final List<Future<void>> jobs = <Future<void>>[
      _put(out, 'nowPlaying', () async {
        final TmdbPage page = await client.trending('all');
        return page.results;
      }),
      _put(out, 'recentlyReleased', () async {
        final DateTime now = _clock();
        final DateTime from = now.subtract(const Duration(days: 45));
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.discover(
            'movie',
            filters: <String, String>{
              'release_date.gte': _date(from),
              'release_date.lte': _date(now),
              'vote_count.gte': '10',
            },
            sort: 'primary_release_date.desc',
          ),
          client.discover(
            'tv',
            filters: <String, String>{
              'first_air_date.gte': _date(from),
              'first_air_date.lte': _date(now),
              'vote_count.gte': '10',
            },
            sort: 'first_air_date.desc',
          ),
        ]);
        return _merge(pages);
      }),
      _put(out, 'airingNow', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.tvList('on_the_air'),
          client.movieList('now_playing'),
        ]);
        return _merge(pages);
      }),
      _put(out, 'trendingNow', () async {
        final TmdbPage page = await client.trending('all');
        return page.results;
      }),
      _put(out, 'trendingMovies', () async {
        final TmdbPage page = await client.trending('movie');
        return page.results;
      }),
      _put(out, 'trendingSeries', () async {
        final TmdbPage page = await client.trending('tv');
        return page.results;
      }),
      _put(out, 'topRated', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.movieList('top_rated'),
          client.tvList('top_rated'),
        ]);
        return _merge(pages);
      }),
      _put(out, 'upcoming', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.movieList('upcoming'),
          client.discover(
            'tv',
            filters: <String, String>{
              'first_air_date.gte': _date(_clock()),
            },
          ),
        ]);
        return _merge(pages);
      }),
      _put(out, 'recommended', () async {
        final TmdbPage page = await client.trending('all', window: 'week');
        return page.results;
      }),
    ];
    await Future.wait(jobs);
  }

  /// Kids Mode asks TMDB for certified titles at the query level, then still
  /// removes the adult flag and excluded genres before mapping.
  Future<void> _loadKidRails(Map<String, List<TmdbTitle>> out) async {
    Future<List<TmdbTitle>> movie(
        Map<String, String> filters, String sort) async {
      final TmdbPage page = await client.discover(
        'movie',
        filters: <String, String>{..._kidFilters(isMovie: true), ...filters},
        sort: sort,
      );
      return page.results;
    }

    Future<List<TmdbTitle>> tv(Map<String, String> filters, String sort) async {
      final TmdbPage page = await client.discover(
        'tv',
        filters: <String, String>{..._kidFilters(isMovie: false), ...filters},
        sort: sort,
      );
      return page.results;
    }

    final DateTime now = _clock();
    final String today = _date(now);
    final String monthAgo = _date(now.subtract(const Duration(days: 45)));
    await Future.wait(<Future<void>>[
      _put(
          out,
          'nowPlaying',
          () async => _merge(<TmdbPage>[
                await client.discover(
                  'movie',
                  filters: _kidFilters(isMovie: true),
                ),
                await client.discover('tv',
                    filters: _kidFilters(isMovie: false)),
              ])),
      _put(
          out,
          'recentlyReleased',
          () async => _mergeLists(
                <List<TmdbTitle>>[
                  await movie(<String, String>{
                    'release_date.gte': monthAgo,
                    'release_date.lte': today,
                  }, 'primary_release_date.desc'),
                  await tv(<String, String>{
                    'first_air_date.gte': monthAgo,
                    'first_air_date.lte': today,
                  }, 'first_air_date.desc'),
                ],
              )),
      _put(out, 'airingNow', () async {
        final DateTime weekAgo = now.subtract(const Duration(days: 7));
        return tv(<String, String>{
          'air_date.gte': _date(weekAgo),
          'air_date.lte': today,
        }, 'popularity.desc');
      }),
      _put(
          out,
          'trendingNow',
          () async => _merge(<TmdbPage>[
                await client.discover(
                  'movie',
                  filters: _kidFilters(isMovie: true),
                ),
                await client.discover('tv',
                    filters: _kidFilters(isMovie: false)),
              ])),
      _put(out, 'trendingMovies',
          () => movie(const <String, String>{}, 'popularity.desc')),
      _put(out, 'trendingSeries',
          () => tv(const <String, String>{}, 'popularity.desc')),
      _put(
          out,
          'topRated',
          () async => _mergeLists(<List<TmdbTitle>>[
                await movie(<String, String>{'vote_count.gte': '100'},
                    'vote_average.desc'),
                await tv(<String, String>{'vote_count.gte': '100'},
                    'vote_average.desc'),
              ])),
      _put(
          out,
          'upcoming',
          () async => _mergeLists(<List<TmdbTitle>>[
                await movie(<String, String>{
                  'primary_release_date.gte': today,
                }, 'popularity.desc'),
                await tv(<String, String>{
                  'first_air_date.gte': today,
                }, 'popularity.desc'),
              ])),
      _put(
          out,
          'recommended',
          () async => _merge(<TmdbPage>[
                await client.discover(
                  'movie',
                  filters: _kidFilters(isMovie: true),
                ),
                await client.discover('tv',
                    filters: _kidFilters(isMovie: false)),
              ])),
    ]);
  }

  Map<String, String> _kidFilters({required bool isMovie}) {
    return <String, String>{
      'certification_country': 'US',
      'certification.gte': isMovie ? 'G' : 'TV-Y',
      'certification.lte': isMovie ? 'PG' : 'TV-PG',
      'without_genres': '27',
    };
  }

  Future<void> _put(
    Map<String, List<TmdbTitle>> out,
    String id,
    Future<List<TmdbTitle>> Function() load,
  ) async {
    try {
      out[id] = await load();
    } on Object {
      out[id] = const <TmdbTitle>[];
    }
  }

  List<TmdbTitle> _merge(List<TmdbPage> pages) {
    final Map<String, TmdbTitle> byId = <String, TmdbTitle>{};
    for (final TmdbPage page in pages) {
      for (final TmdbTitle title in page.results) {
        byId[tmdbId(title.mediaType, title.id)] = title;
      }
    }
    return byId.values.toList(growable: false);
  }

  List<TmdbTitle> _mergeLists(List<List<TmdbTitle>> lists) {
    final Map<String, TmdbTitle> byId = <String, TmdbTitle>{};
    for (final List<TmdbTitle> list in lists) {
      for (final TmdbTitle title in list) {
        byId[tmdbId(title.mediaType, title.id)] = title;
      }
    }
    return byId.values.toList(growable: false);
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false,
  }) async {
    if (type != ContentType.movieTv) return const <MediaTitle>[];
    final String trimmed = query.trim();
    if (trimmed.length < 2) return const <MediaTitle>[];
    final TmdbPage result = await client.search(trimmed, page: page);
    final Map<int, String> movieGenres = await _genreNames(isMovie: true);
    final Map<int, String> tvGenres = await _genreNames(isMovie: false);
    final List<MediaTitle> out = <MediaTitle>[];
    final Set<String> seen = <String>{};
    for (final TmdbTitle title in result.results) {
      if (!seen.add(tmdbId(title.mediaType, title.id))) continue;
      final MediaTitle media = mapTmdbTitle(
        title,
        genreNames: title.isMovie ? movieGenres : tvGenres,
        kidsMode: kidsMode,
      );
      if (media.title.isEmpty) continue;
      if (kidsMode && !await _kidSafeTitle(title, media)) continue;
      out.add(media);
    }
    return out;
  }

  Future<bool> _kidSafeTitle(TmdbTitle title, MediaTitle media) async {
    if (!_kidListEntry(title, media)) return false;
    try {
      final TmdbTitleDetails details = await client.details(
        title.id,
        isMovie: title.isMovie,
      );
      return isTmdbKidSafe(
        adult: details.adult,
        certification: details.certification,
        genres: details.genres.map((TmdbGenre genre) => genre.name),
      );
    } on Object {
      return false;
    }
  }

  @override
  Future<List<MediaTitle>> browse({
    required ContentType type,
    List<String> genres = const <String>[],
    List<String> tags = const <String>[],
    String? format,
    String? status,
    String? season,
    int? seasonYear,
    int? minScore,
    String? country,
    String sort = 'POPULARITY_DESC',
    int page = 1,
    bool kidsMode = false,
  }) async {
    if (type != ContentType.movieTv) return const <MediaTitle>[];
    final bool? watchMovie = _movieTarget(format);
    final bool? watchTv = _tvTarget(format);
    final List<Future<TmdbPage>> jobs = <Future<TmdbPage>>[];
    if (watchMovie != false) {
      jobs.add(
        client.discover(
          'movie',
          filters: await _filters(
            isMovie: true,
            genres: genres,
            status: status,
            seasonYear: seasonYear,
            minScore: minScore,
            country: country,
            kidsMode: kidsMode,
          ),
          sort: _sortFor(sort, isMovie: true),
          page: page,
        ),
      );
    }
    if (watchTv != false) {
      jobs.add(
        client.discover(
          'tv',
          filters: await _filters(
            isMovie: false,
            genres: genres,
            status: status,
            seasonYear: seasonYear,
            minScore: minScore,
            country: country,
            kidsMode: kidsMode,
          ),
          sort: _sortFor(sort, isMovie: false),
          page: page,
        ),
      );
    }
    final List<TmdbPage> pages = await Future.wait(jobs);
    final Map<int, String> movieGenres = await _genreNames(isMovie: true);
    final Map<int, String> tvGenres = await _genreNames(isMovie: false);
    final List<MediaTitle> out = <MediaTitle>[];
    final Set<String> seen = <String>{};
    for (final TmdbPage result in pages) {
      for (final TmdbTitle title in result.results) {
        if (!seen.add(tmdbId(title.mediaType, title.id))) continue;
        final MediaTitle media = mapTmdbTitle(
          title,
          genreNames: title.isMovie ? movieGenres : tvGenres,
          kidsMode: kidsMode,
        );
        if (media.title.isEmpty) continue;
        if (kidsMode && !_kidListEntry(title, media)) continue;
        out.add(media);
      }
    }
    return out;
  }

  bool? _movieTarget(String? format) {
    if (format == null || format.isEmpty) return null;
    if (format == 'Movie') return true;
    return false;
  }

  bool? _tvTarget(String? format) {
    if (format == null || format.isEmpty) return null;
    if (format == 'Movie') return false;
    return true;
  }

  Future<Map<String, String>> _filters({
    required bool isMovie,
    required List<String> genres,
    String? status,
    int? seasonYear,
    int? minScore,
    String? country,
    required bool kidsMode,
  }) async {
    final Map<String, String> filters = <String, String>{};
    if (kidsMode) filters.addAll(_kidFilters(isMovie: isMovie));
    if (genres.isNotEmpty) {
      final Map<int, String> names = await _genreNames(isMovie: isMovie);
      final List<String> ids = <String>[
        for (final MapEntry<int, String> entry in names.entries)
          if (genres.any(
            (String genre) => genre.toLowerCase() == entry.value.toLowerCase(),
          ))
            '${entry.key}',
      ];
      if (ids.isNotEmpty) filters['with_genres'] = ids.join(',');
    }
    if (status != null && status.isNotEmpty) {
      final String? code = _statusCode(status, isMovie: isMovie);
      if (code != null) filters['with_status'] = code;
    }
    if (seasonYear != null) {
      filters[isMovie ? 'primary_release_year' : 'first_air_date_year'] =
          '$seasonYear';
    }
    if (minScore != null && minScore > 0) {
      filters['vote_average.gte'] = '${minScore.clamp(0, 10)}';
    }
    if (country != null && country.isNotEmpty) {
      final String? code = tmdbCountryCode(country);
      if (code != null) filters['with_origin_country'] = code;
    }
    return filters;
  }

  String? _statusCode(String status, {required bool isMovie}) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'released':
        return isMovie ? '5' : '3';
      case 'airing':
      case 'ongoing':
        return isMovie ? null : '0';
      case 'upcoming':
        return isMovie ? '3' : '1';
      case 'cancelled':
      case 'canceled':
        return isMovie ? '6' : '4';
      default:
        return null;
    }
  }

  String _sortFor(String sort, {required bool isMovie}) {
    final String dateField =
        isMovie ? 'primary_release_date' : 'first_air_date';
    switch (sort.toUpperCase()) {
      case 'SCORE_DESC':
      case 'RATING':
      case 'RATING_DESC':
        return 'vote_average.desc';
      case 'START_DATE_DESC':
      case 'NEWEST':
        return '$dateField.desc';
      case 'START_DATE_ASC':
      case 'OLDEST':
        return '$dateField.asc';
      case 'TITLE':
      case 'TITLE_ASC':
      case 'AZ':
        return isMovie ? 'original_title.asc' : 'original_name.asc';
      default:
        return 'popularity.desc';
    }
  }

  @override
  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false,
  }) async {
    final ({String mediaType, int id})? parsed = parseTmdbId(id);
    if (parsed == null) return null;
    final TmdbTitleDetails details = await client.details(
      parsed.id,
      isMovie: parsed.mediaType == 'movie',
    );
    if (details.id == 0 || details.title.isEmpty) return null;
    if (kidsMode &&
        !isTmdbKidSafe(
          adult: details.adult,
          certification: details.certification,
          genres: details.genres.map((TmdbGenre genre) => genre.name),
        )) {
      return null;
    }
    return tmdbBundle(details);
  }

  @override
  Future<List<String>> genres() async {
    final List<TmdbGenre> movie = await _genres(isMovie: true);
    final List<TmdbGenre> tv = await _genres(isMovie: false);
    final Set<String> names = <String>{
      for (final TmdbGenre genre in movie) genre.name,
      for (final TmdbGenre genre in tv) genre.name,
    };
    return names.toList(growable: false)..sort();
  }

  Future<List<TmdbGenre>> _genres({required bool isMovie}) =>
      client.genres(isMovie: isMovie);

  Future<Map<int, String>> _genreNames({required bool isMovie}) {
    return _genreMemo.putIfAbsent(isMovie, () async {
      try {
        final List<TmdbGenre> genres = await _genres(isMovie: isMovie);
        return <int, String>{
          for (final TmdbGenre genre in genres) genre.id: genre.name,
        };
      } on Object {
        return const <int, String>{};
      }
    });
  }

  String _date(DateTime value) => '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
