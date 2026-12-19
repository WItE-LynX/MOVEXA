import 'dart:async';

import '../../../core/content/content_filters.dart';
import '../../../core/content/content_type.dart';
import '../../../core/content/rail_catalogue.dart';
import '../../../core/diagnostics/tmdb_diagnostics.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'metadata_provider.dart';
import 'title_artwork.dart';
import 'tmdb_client.dart';
import 'tmdb_config.dart';
import 'tmdb_mapping.dart';
import 'tmdb_models.dart';
import 'tmdb_queries.dart';

/// Batch A6 CR-73: TMDB metadata provider for Movies & Series only.
///
/// It never returns streams, watch-provider data or user data. Kids Mode
/// applies a conservative certification/genre gate and unknown certification
/// is hidden.
class TmdbProvider implements MetadataProvider, TitleArtworkProvider {
  TmdbProvider(this.client, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final TmdbClient client;
  final DateTime Function() _clock;

  final Map<bool, Future<Map<int, String>>> _genreMemo =
      <bool, Future<Map<int, String>>>{};

  @override
  bool get supportsMoviesAndSeries => true;

  @override
  Future<HomeFeed> home(
    ContentType type, {
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    if (type != ContentType.movieTv) {
      return const HomeFeed(
        mode: ContentType.movieTv,
        heroes: <MediaTitle>[],
        rows: <HomeRow>[],
      );
    }
    // Adult Mode reveals adult-flagged titles only when Kids Mode is off.
    // With Adult Mode off (the default) they stay hidden everywhere.
    final bool adultAllowed = adultMode && !kidsMode;
    // Start genre lookups alongside the rails instead of spending two
    // sequential round trips before the first rail request goes out.
    final Future<Map<int, String>> movieGenresFuture =
        _genreNames(isMovie: true);
    final Future<Map<int, String>> tvGenresFuture =
        _genreNames(isMovie: false);
    final Map<String, List<TmdbTitle>> railItems = <String, List<TmdbTitle>>{};
    final Map<String, String> railErrors = <String, String>{};

    if (kidsMode) {
      await _loadKidRails(railItems, railErrors);
    } else {
      await _loadStandardRails(
        railItems,
        railErrors,
        includeAdult: adultAllowed,
      );
    }
    final Map<int, String> movieGenres = await movieGenresFuture;
    final Map<int, String> tvGenres = await tvGenresFuture;

    final List<HomeRow> rows = <HomeRow>[];
    for (final RailDefinition rail in homeRailsFor(type)) {
      final List<TmdbTitle> raw = railItems[rail.id] ?? const <TmdbTitle>[];
      final List<MediaTitle> mapped = <MediaTitle>[];
      final Set<String> seen = <String>{};
      for (final TmdbTitle title in raw) {
        if (!adultAllowed && title.adult) continue;
        final MediaTitle media = mapTmdbTitle(
          title,
          genreNames: title.isMovie ? movieGenres : tvGenres,
          kidsMode: kidsMode,
        );
        if (media.title.isEmpty || !seen.add(media.id)) continue;
        if (kidsMode && !_kidListEntry(title, media)) continue;
        mapped.add(media);
      }
      final String? error = railErrors[rail.id];
      if (mapped.isEmpty && error == null) continue;
      rows.add(
        HomeRow(
          id: rail.id,
          title: rail.title,
          status: error == null ? HomeRowStatus.ready : HomeRowStatus.error,
          error: error,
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

  /// CR-74: Home rail chips. `all` uses the rail's natural endpoint; a chip
  /// uses discover so its country/language/genre constraints reach TMDB. Any
  /// active See All filter also switches to discover, so a filter is never
  /// dropped just because the chip has a handier endpoint.
  @override
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false,
    bool adultMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final TmdbChipCriteria? criteria = tmdbChipCriteria(railId, chipId);
    if (criteria == null) {
      TmdbDiagnostics.rail(
        railId: railId,
        chipId: chipId,
        state: 'empty',
        reason: 'unsupported-chip',
      );
      return const <MediaTitle>[];
    }
    TmdbDiagnostics.rail(
      railId: railId,
      chipId: chipId,
      state: 'loading',
    );
    final DateTime now = _clock();
    final TmdbBrowseParams params =
        TmdbBrowseParams.fromFilters(filters).mergeChip(criteria);
    final String sort =
        filters.sort.isPopular ? _railSort(railId, criteria) : params.sort;
    final List<Future<TmdbPage>> jobs = <Future<TmdbPage>>[];
    final bool useEndpoint = chipId == 'all' && !kidsMode && !filters.isActive;
    switch (railId) {
      case 'nowPlaying':
      case 'trendingNow':
        if (useEndpoint) {
          jobs.add(
            client.trending('all', page: page, includeAdult: adultAllowed),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
            ),
          );
        }
      case 'recentlyReleased':
        if (useEndpoint) {
          final DateTime from = now.subtract(const Duration(days: 45));
          jobs.addAll(<Future<TmdbPage>>[
            client.discover(
              'movie',
              filters: <String, String>{
                'release_date.gte': _date(from),
                'release_date.lte': _date(now),
                'vote_count.gte': '10',
              },
              sort: 'primary_release_date.desc',
              page: page,
              includeAdult: adultAllowed,
            ),
            client.discover(
              'tv',
              filters: <String, String>{
                'first_air_date.gte': _date(from),
                'first_air_date.lte': _date(now),
                'vote_count.gte': '10',
              },
              sort: 'first_air_date.desc',
              page: page,
              includeAdult: adultAllowed,
            ),
          ]);
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: <String, String>{
                'release_date.gte':
                    _date(now.subtract(const Duration(days: 45))),
                'release_date.lte': _date(now),
                'air_date.gte': _date(now.subtract(const Duration(days: 45))),
                'air_date.lte': _date(now),
              },
            ),
          );
        }
      case 'airingNow':
        if (useEndpoint) {
          jobs.add(
            client.movieList(
              'now_playing',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
          jobs.add(
            client.tvList(
              'on_the_air',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: <String, String>{
                'release_date.gte':
                    _date(now.subtract(const Duration(days: 45))),
                'release_date.lte': _date(now),
                'air_date.gte': _date(now.subtract(const Duration(days: 7))),
                'air_date.lte': _date(now),
              },
            ),
          );
        }
      case 'trendingMovies':
        if (useEndpoint) {
          jobs.add(
            client.trending('movie', page: page, includeAdult: adultAllowed),
          );
        } else if (chipId == 'cinemas' && !kidsMode && !filters.isActive) {
          jobs.add(
            client.movieList(
              'now_playing',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else if (chipId == 'top' && !kidsMode && !filters.isActive) {
          jobs.add(
            client.movieList(
              'top_rated',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: criteria.newRelease || criteria.inCinemas
                  ? _recentDates(now, isMovie: true)
                  : const <String, String>{},
            ),
          );
        }
      case 'trendingSeries':
        if (useEndpoint) {
          jobs.add(
            client.trending('tv', page: page, includeAdult: adultAllowed),
          );
        } else if (chipId == 'top' && !kidsMode && !filters.isActive) {
          jobs.add(
            client.tvList(
              'top_rated',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: criteria.newRelease
                  ? _recentDates(now, isMovie: false)
                  : const <String, String>{},
            ),
          );
        }
      case 'topRated':
        if (useEndpoint) {
          jobs.add(
            client.movieList(
              'top_rated',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
          jobs.add(
            client.tvList(
              'top_rated',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: const <String, String>{'vote_count.gte': '100'},
            ),
          );
        }
      case 'upcoming':
        if (useEndpoint) {
          jobs.add(
            client.movieList(
              'upcoming',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
          jobs.add(
            client.discover(
              'tv',
              filters: <String, String>{
                'first_air_date.gte': _date(now.add(const Duration(days: 1))),
              },
              sort: 'first_air_date.asc',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
              extra: <String, String>{
                'release_date.gte': _date(now),
                'first_air_date.gte': _date(now.add(const Duration(days: 1))),
              },
            ),
          );
        }
      case 'recommended':
        if (useEndpoint) {
          jobs.add(
            client.trending(
              'all',
              window: 'week',
              page: page,
              includeAdult: adultAllowed,
            ),
          );
        } else {
          jobs.addAll(
            await _chipDiscover(
              criteria,
              kidsMode: kidsMode,
              includeAdult: adultAllowed,
              page: page,
              sort: sort,
              filters: filters,
            ),
          );
        }
      case 'originalKdrama':
      case 'originalCdrama':
        // The Original Drama rails are name-ordered, not popularity-ordered.
        jobs.addAll(
          await _chipDiscover(
            criteria,
            kidsMode: kidsMode,
            includeAdult: adultAllowed,
            page: page,
            sort: 'AZ',
            filters: filters,
            extra: const <String, String>{'vote_count.gte': '10'},
          ),
        );
      default:
        return const <MediaTitle>[];
    }
    if (jobs.isEmpty) return const <MediaTitle>[];
    final List<TmdbPage> pages = await Future.wait(jobs);
    final List<MediaTitle> mapped = await _mapRailPages(
      pages,
      kidsMode: kidsMode,
      adultMode: adultMode,
    );
    TmdbDiagnostics.rail(
      railId: railId,
      chipId: chipId,
      state: mapped.isEmpty ? 'empty' : 'ok',
      itemCount: mapped.length,
      reason: mapped.isEmpty ? 'no-mapped-results' : null,
    );
    return mapped;
  }

  String _railSort(String railId, TmdbChipCriteria criteria) {
    if (criteria.topRated || railId == 'topRated') return 'RATING';
    if (railId == 'originalKdrama' || railId == 'originalCdrama') return 'AZ';
    if (railId == 'recentlyReleased' || railId == 'upcoming') return 'NEWEST';
    return 'POPULARITY_DESC';
  }

  Future<List<Future<TmdbPage>>> _chipDiscover(
    TmdbChipCriteria criteria, {
    required bool kidsMode,
    required bool includeAdult,
    required int page,
    required String sort,
    required ContentFilters filters,
    Map<String, String> extra = const <String, String>{},
  }) async {
    final TmdbBrowseParams params =
        TmdbBrowseParams.fromFilters(filters).mergeChip(criteria);
    final ({bool movie, bool tv}) targets = _targets(null, params.formats);
    final List<Future<TmdbPage>> jobs = <Future<TmdbPage>>[];
    Future<void> add(bool isMovie) async {
      final Map<String, String> query = await _filters(
        isMovie: isMovie,
        genres: params.genres,
        kidsMode: kidsMode,
        countries: params.countries,
        originalLanguages: params.originalLanguages,
        statuses: params.statuses,
        excludedGenres: params.excludedGenres,
        sort: sort,
        yearFrom: params.yearFrom,
        yearTo: params.yearTo,
        runtimeMin: params.runtimeMin,
        runtimeMax: params.runtimeMax,
        minScore: params.minScore.round(),
      );
      if (criteria.inCinemas) query['with_release_type'] = '2|3';
      // TMDB tolerates unknown parameters, but sending TV air-date keys to a
      // movie discover (or movie release keys to TV) makes the mapping doc
      // ambiguous. Only the target's own date keys survive.
      for (final MapEntry<String, String> entry in extra.entries) {
        if (isMovie &&
            (entry.key.startsWith('air_date') ||
                entry.key.startsWith('first_air_date'))) {
          continue;
        }
        if (!isMovie && entry.key.startsWith('release_date')) continue;
        query[entry.key] = entry.value;
      }
      jobs.add(
        client.discover(
          isMovie ? 'movie' : 'tv',
          filters: query,
          sort: _sortFor(sort, isMovie: isMovie),
          page: page,
          includeAdult: includeAdult,
        ),
      );
    }

    if (targets.movie) await add(true);
    if (targets.tv) await add(false);
    return jobs;
  }

  Map<String, String> _recentDates(DateTime now, {required bool isMovie}) {
    final DateTime from = now.subtract(const Duration(days: 45));
    return <String, String>{
      if (isMovie) ...<String, String>{
        'release_date.gte': _date(from),
        'release_date.lte': _date(now),
      } else ...<String, String>{
        'first_air_date.gte': _date(from),
        'first_air_date.lte': _date(now),
      },
    };
  }

  Future<List<MediaTitle>> _mapRailPages(
    List<TmdbPage> pages, {
    required bool kidsMode,
    required bool adultMode,
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final List<Map<int, String>> genreMaps =
        await Future.wait(<Future<Map<int, String>>>[
      _genreNames(isMovie: true),
      _genreNames(isMovie: false),
    ]);
    final Map<int, String> movieGenres = genreMaps[0];
    final Map<int, String> tvGenres = genreMaps[1];
    final List<MediaTitle> out = <MediaTitle>[];
    final Set<String> seen = <String>{};
    for (final TmdbPage result in pages) {
      for (final TmdbTitle title in result.results) {
        if (!seen.add(tmdbId(title.mediaType, title.id))) continue;
        if (!adultAllowed && title.adult) continue;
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

  Future<void> _loadStandardRails(
    Map<String, List<TmdbTitle>> out,
    Map<String, String> errors, {
    required bool includeAdult,
  }) async {
    final List<Future<void>> jobs = <Future<void>>[
      _put(out, errors, 'nowPlaying', () async {
        final TmdbPage page =
            await client.trending('all', includeAdult: includeAdult);
        return page.results;
      }),
      _put(out, errors, 'recentlyReleased', () async {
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
            includeAdult: includeAdult,
          ),
          client.discover(
            'tv',
            filters: <String, String>{
              'first_air_date.gte': _date(from),
              'first_air_date.lte': _date(now),
              'vote_count.gte': '10',
            },
            sort: 'first_air_date.desc',
            includeAdult: includeAdult,
          ),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'airingNow', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.tvList('on_the_air', includeAdult: includeAdult),
          client.movieList('now_playing', includeAdult: includeAdult),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'trendingNow', () async {
        final TmdbPage page =
            await client.trending('all', includeAdult: includeAdult);
        return page.results;
      }),
      _put(out, errors, 'trendingMovies', () async {
        final TmdbPage page =
            await client.trending('movie', includeAdult: includeAdult);
        return page.results;
      }),
      _put(out, errors, 'trendingSeries', () async {
        final TmdbPage page =
            await client.trending('tv', includeAdult: includeAdult);
        return page.results;
      }),
      _put(out, errors, 'originalKdrama', () async {
        final Map<String, String> filters = await _filters(
          isMovie: false,
          genres: const <String>['Drama'],
          countries: const <String>['South Korea'],
          kidsMode: false,
        );
        filters['vote_count.gte'] = '10';
        final TmdbPage page = await client.discover(
          'tv',
          filters: filters,
          sort: 'original_name.asc',
          includeAdult: includeAdult,
        );
        return page.results;
      }),
      _put(out, errors, 'originalCdrama', () async {
        final Map<String, String> filters = await _filters(
          isMovie: false,
          genres: const <String>['Drama'],
          countries: const <String>['China'],
          kidsMode: false,
        );
        filters['vote_count.gte'] = '10';
        final TmdbPage page = await client.discover(
          'tv',
          filters: filters,
          sort: 'original_name.asc',
          includeAdult: includeAdult,
        );
        return page.results;
      }),
      _put(out, errors, 'topRated', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.movieList('top_rated', includeAdult: includeAdult),
          client.tvList('top_rated', includeAdult: includeAdult),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'upcoming', () async {
        final DateTime now = _clock();
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.movieList('upcoming', includeAdult: includeAdult),
          client.discover(
            'tv',
            filters: <String, String>{
              'first_air_date.gte': _date(now.add(const Duration(days: 1))),
            },
            includeAdult: includeAdult,
          ),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'recommended', () async {
        final TmdbPage page = await client.trending(
          'all',
          window: 'week',
          includeAdult: includeAdult,
        );
        return page.results;
      }),
    ];
    await Future.wait(jobs);
  }

  /// Kids Mode asks TMDB for certified titles at the query level, then still
  /// removes the adult flag and excluded genres before mapping.
  Future<void> _loadKidRails(
    Map<String, List<TmdbTitle>> out,
    Map<String, String> errors,
  ) async {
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
    final String tomorrow = _date(now.add(const Duration(days: 1)));
    final String monthAgo = _date(now.subtract(const Duration(days: 45)));
    await Future.wait(<Future<void>>[
      _put(out, errors, 'nowPlaying', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.discover('movie', filters: _kidFilters(isMovie: true)),
          client.discover('tv', filters: _kidFilters(isMovie: false)),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'recentlyReleased', () async {
        final List<List<TmdbTitle>> lists =
            await Future.wait(<Future<List<TmdbTitle>>>[
          movie(<String, String>{
            'release_date.gte': monthAgo,
            'release_date.lte': today,
          }, 'primary_release_date.desc'),
          tv(<String, String>{
            'first_air_date.gte': monthAgo,
            'first_air_date.lte': today,
          }, 'first_air_date.desc'),
        ]);
        return _mergeLists(lists);
      }),
      _put(out, errors, 'airingNow', () async {
        final DateTime weekAgo = now.subtract(const Duration(days: 7));
        return tv(<String, String>{
          'air_date.gte': _date(weekAgo),
          'air_date.lte': today,
        }, 'popularity.desc');
      }),
      _put(out, errors, 'trendingNow', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.discover('movie', filters: _kidFilters(isMovie: true)),
          client.discover('tv', filters: _kidFilters(isMovie: false)),
        ]);
        return _merge(pages);
      }),
      _put(out, errors, 'trendingMovies',
          () => movie(const <String, String>{}, 'popularity.desc')),
      _put(out, errors, 'trendingSeries',
          () => tv(const <String, String>{}, 'popularity.desc')),
      _put(out, errors, 'topRated', () async {
        final List<List<TmdbTitle>> lists =
            await Future.wait(<Future<List<TmdbTitle>>>[
          movie(<String, String>{'vote_count.gte': '100'},
              'vote_average.desc'),
          tv(<String, String>{'vote_count.gte': '100'}, 'vote_average.desc'),
        ]);
        return _mergeLists(lists);
      }),
      _put(out, errors, 'upcoming', () async {
        final List<List<TmdbTitle>> lists =
            await Future.wait(<Future<List<TmdbTitle>>>[
          movie(<String, String>{
            'primary_release_date.gte': today,
          }, 'popularity.desc'),
          tv(<String, String>{
            'first_air_date.gte': tomorrow,
          }, 'popularity.desc'),
        ]);
        return _mergeLists(lists);
      }),
      _put(out, errors, 'recommended', () async {
        final List<TmdbPage> pages = await Future.wait(<Future<TmdbPage>>[
          client.discover('movie', filters: _kidFilters(isMovie: true)),
          client.discover('tv', filters: _kidFilters(isMovie: false)),
        ]);
        return _merge(pages);
      }),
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
    Map<String, String> errors,
    String id,
    Future<List<TmdbTitle>> Function() load,
  ) async {
    try {
      out[id] = await load();
      final List<TmdbTitle> items = out[id] ?? const <TmdbTitle>[];
      TmdbDiagnostics.rail(
        railId: id,
        chipId: 'all',
        state: items.isEmpty ? 'empty' : 'ok',
        itemCount: items.length,
        reason: items.isEmpty ? 'no-results' : null,
      );
    } on Object catch (error) {
      out[id] = const <TmdbTitle>[];
      errors[id] = error.runtimeType.toString();
      TmdbDiagnostics.rail(
        railId: id,
        chipId: 'all',
        state: 'error',
        reason: error.runtimeType.toString(),
      );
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
    bool adultMode = false,
  }) async {
    if (type != ContentType.movieTv) return const <MediaTitle>[];
    final bool adultAllowed = adultMode && !kidsMode;
    final String trimmed = query.trim();
    if (trimmed.length < 2) return const <MediaTitle>[];
    final Future<Map<int, String>> movieGenresFuture =
        _genreNames(isMovie: true);
    final Future<Map<int, String>> tvGenresFuture =
        _genreNames(isMovie: false);
    final TmdbPage result = await client.search(
      trimmed,
      page: page,
      includeAdult: adultAllowed,
    );
    final Map<int, String> movieGenres = await movieGenresFuture;
    final Map<int, String> tvGenres = await tvGenresFuture;
    final List<MediaTitle> out = <MediaTitle>[];
    final Set<String> seen = <String>{};
    for (final TmdbTitle title in result.results) {
      if (!seen.add(tmdbId(title.mediaType, title.id))) continue;
      if (!adultAllowed && title.adult) continue;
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
    bool adultMode = false,
    List<String> formats = const <String>[],
    List<String> countries = const <String>[],
    List<String> originalLanguages = const <String>[],
    List<String> statuses = const <String>[],
    List<String> excludedGenres = const <String>[],
    int? yearFrom,
    int? yearTo,
    int? runtimeMin,
    int? runtimeMax,
  }) async {
    if (type != ContentType.movieTv) return const <MediaTitle>[];
    final bool adultAllowed = adultMode && !kidsMode;
    final ({bool movie, bool tv}) targets = _targets(format, formats);
    final List<Future<TmdbPage>> jobs = <Future<TmdbPage>>[];
    if (targets.movie) {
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
            countries: countries,
            originalLanguages: originalLanguages,
            statuses: statuses,
            excludedGenres: excludedGenres,
            sort: sort,
            yearFrom: yearFrom,
            yearTo: yearTo,
            runtimeMin: runtimeMin,
            runtimeMax: runtimeMax,
          ),
          sort: _sortFor(sort, isMovie: true),
          page: page,
          includeAdult: adultAllowed,
        ),
      );
    }
    if (targets.tv) {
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
            countries: countries,
            originalLanguages: originalLanguages,
            statuses: statuses,
            excludedGenres: excludedGenres,
            sort: sort,
            yearFrom: yearFrom,
            yearTo: yearTo,
            runtimeMin: runtimeMin,
            runtimeMax: runtimeMax,
          ),
          sort: _sortFor(sort, isMovie: false),
          page: page,
          includeAdult: adultAllowed,
        ),
      );
    }
    if (jobs.isEmpty) return const <MediaTitle>[];
    final Future<Map<int, String>> movieGenresFuture =
        _genreNames(isMovie: true);
    final Future<Map<int, String>> tvGenresFuture =
        _genreNames(isMovie: false);
    final List<TmdbPage> pages = await Future.wait(jobs);
    final Map<int, String> movieGenres = await movieGenresFuture;
    final Map<int, String> tvGenres = await tvGenresFuture;
    final List<MediaTitle> out = <MediaTitle>[];
    final Set<String> seen = <String>{};
    for (final TmdbPage result in pages) {
      for (final TmdbTitle title in result.results) {
        if (!seen.add(tmdbId(title.mediaType, title.id))) continue;
        if (!adultAllowed && title.adult) continue;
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

  ({bool movie, bool tv}) _targets(String? format, List<String> formats) {
    if (formats.isNotEmpty) {
      final bool movie = formats.contains('Movie');
      final bool tv = formats.any((String value) => value != 'Movie');
      if (movie || tv) return (movie: movie, tv: tv);
    }
    if (format == null || format.isEmpty) return (movie: true, tv: true);
    if (format == 'Movie') return (movie: true, tv: false);
    return (movie: false, tv: true);
  }

  Future<Map<String, String>> _filters({
    required bool isMovie,
    required List<String> genres,
    String? status,
    int? seasonYear,
    int? minScore,
    String? country,
    required bool kidsMode,
    List<String> countries = const <String>[],
    List<String> originalLanguages = const <String>[],
    List<String> statuses = const <String>[],
    List<String> excludedGenres = const <String>[],
    String sort = 'POPULARITY_DESC',
    int? yearFrom,
    int? yearTo,
    int? runtimeMin,
    int? runtimeMax,
  }) async {
    final Map<String, String> filters = <String, String>{};
    if (kidsMode) filters.addAll(_kidFilters(isMovie: isMovie));
    if (genres.isNotEmpty) {
      final Map<int, String> names = await _genreNames(isMovie: isMovie);
      final Set<String> ids = <String>{
        for (final MapEntry<int, String> entry in names.entries)
          if (genres.any(
            (String genre) => genre.toLowerCase() == entry.value.toLowerCase(),
          ))
            '${entry.key}',
      };
      if (ids.isNotEmpty) filters['with_genres'] = ids.join('|');
    }
    if (excludedGenres.isNotEmpty) {
      final Map<int, String> names = await _genreNames(isMovie: isMovie);
      final Set<String> ids = <String>{
        for (final MapEntry<int, String> entry in names.entries)
          if (excludedGenres.any(
            (String genre) => genre.toLowerCase() == entry.value.toLowerCase(),
          ))
            '${entry.key}',
      };
      if (ids.isNotEmpty) {
        // Keep Kids Mode's Horror exclusion when the sheet excludes more.
        final Set<String> omitted = <String>{
          ...?(filters['without_genres']?.split(',')),
          ...ids,
        };
        filters['without_genres'] = omitted.join(',');
      }
    }
    final Set<String> statusCodes = <String>{
      for (final String value in statuses)
        if (_statusCode(value, isMovie: isMovie) != null)
          _statusCode(value, isMovie: isMovie)!,
    };
    if (statusCodes.isEmpty && status != null && status.isNotEmpty) {
      final String? code = _statusCode(status, isMovie: isMovie);
      if (code != null) statusCodes.add(code);
    }
    if (statusCodes.isNotEmpty) {
      filters['with_status'] = statusCodes.join('|');
    }
    if (seasonYear != null) {
      filters[isMovie ? 'primary_release_year' : 'first_air_date_year'] =
          '$seasonYear';
    }
    if (minScore != null && minScore > 0) {
      filters['vote_average.gte'] = '${minScore.clamp(0, 10)}';
    }
    final Set<String> countryCodes = <String>{
      for (final String value in countries)
        if (tmdbCountryCode(value) != null) tmdbCountryCode(value)!,
    };
    if (country != null && country.isNotEmpty) {
      final String? code = tmdbCountryCode(country);
      if (code != null) countryCodes.add(code);
    }
    if (countryCodes.isNotEmpty) {
      filters['with_origin_country'] = countryCodes.join('|');
    }
    final Set<String> languages = <String>{
      for (final String value in originalLanguages)
        if (tmdbLanguageCode(value) != null) tmdbLanguageCode(value)!,
    };
    if (languages.isNotEmpty) {
      filters['with_original_language'] = languages.join('|');
    }
    final String dateField =
        isMovie ? 'primary_release_date' : 'first_air_date';
    if (yearFrom != null) filters['$dateField.gte'] = '$yearFrom-01-01';
    if (yearTo != null) filters['$dateField.lte'] = '$yearTo-12-31';
    if (runtimeMin != null && runtimeMin > 0) {
      filters['with_runtime.gte'] = '$runtimeMin';
    }
    if (runtimeMax != null && runtimeMax > 0) {
      filters['with_runtime.lte'] = '$runtimeMax';
    }
    if (_sortFor(sort, isMovie: isMovie) == 'vote_average.desc' &&
        !filters.containsKey('vote_count.gte')) {
      // Rating sorts need a vote floor or TMDB returns obscure 10.0 titles.
      filters['vote_count.gte'] = '50';
    }
    return filters;
  }

  String? _statusCode(String status, {required bool isMovie}) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'finished':
      case 'released':
        return isMovie ? '5' : '3';
      case 'airing':
      case 'ongoing':
        return isMovie ? null : '0';
      case 'upcoming':
        return isMovie ? '2|3|4' : '1|2';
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
      case 'TRENDING':
      case 'TRENDING_DESC':
        return 'popularity.desc';
      case 'POPULAR':
      case 'POPULARITY_DESC':
      default:
        return 'popularity.desc';
    }
  }

  @override
  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    final ({String mediaType, int id})? parsed = parseTmdbId(id);
    if (parsed == null) return null;
    final TmdbTitleDetails details = await client.details(
      parsed.id,
      isMovie: parsed.mediaType == 'movie',
    );
    if (details.id == 0 || details.title.isEmpty) return null;
    final bool adultAllowed = adultMode && !kidsMode;
    if (!adultAllowed && details.adult) return null;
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
  Future<TitleArtwork?> titleArtwork(MediaTitle title) async {
    final ({String mediaType, int id})? known = parseTmdbId(title.id);
    final int id;
    final bool isMovie;
    if (known != null) {
      id = known.id;
      isMovie = known.mediaType == 'movie';
    } else {
      // AniList has no title logos, and its banners are often missing or
      // low-res, so the same title is looked up on TMDB (anime is almost
      // always a TV entry there). Local SAMPLE ids are never searched.
      if (!title.id.startsWith('anilist-')) return null;
      final TmdbPage page = await client.search(title.title);
      final TmdbTitle? match = _artworkMatch(page.results, title);
      if (match == null) return null;
      id = match.id;
      isMovie = match.isMovie;
    }
    final Map<String, dynamic> json = await client.getJson(
      '${isMovie ? 'movie' : 'tv'}/$id/images',
      query: const <String, String>{'include_image_language': 'en,null'},
      cacheKey: 'images:${isMovie ? 'movie' : 'tv'}:$id',
      ttl: TmdbConfig.detailsTtl,
    );
    final TitleArtwork artwork =
        TitleArtwork.fromTmdbImages(TmdbImages.fromJson(json));
    return artwork.isEmpty ? null : artwork;
  }

  /// Exact-title match of the preferred media kind first, then any title of
  /// that kind, then whatever TMDB ranked first. Never invents an id.
  static TmdbTitle? _artworkMatch(List<TmdbTitle> results, MediaTitle title) {
    if (results.isEmpty) return null;
    final String kind = title.type.trim().toLowerCase();
    final bool preferMovie = kind == 'movie' || kind == 'film';
    final String needle = title.title.trim().toLowerCase();
    for (final TmdbTitle candidate in results) {
      if (candidate.isMovie != preferMovie) continue;
      if (candidate.title.trim().toLowerCase() == needle) return candidate;
    }
    for (final TmdbTitle candidate in results) {
      if (candidate.isMovie != preferMovie) continue;
      return candidate;
    }
    return results.first;
  }

  @override
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async {
    final ({String mediaType, int id})? parsed = parseTmdbId(id);
    if (parsed == null || parsed.mediaType != 'tv' || seasonNumber < 0) {
      return null;
    }
    final TmdbSeasonDetails season =
        await client.season(parsed.id, seasonNumber);
    if (season.id == 0 && season.episodes.isEmpty) return null;
    return season;
  }

  @override
  void updateLocale({required String language, required String region}) {
    client.updateLocale(
      language: TmdbConfig.languageForContentLanguage(language),
      region: region,
    );
  }

  @override
  Future<List<String>> genres() async {
    final List<List<TmdbGenre>> both =
        await Future.wait(<Future<List<TmdbGenre>>>[
      _genres(isMovie: true),
      _genres(isMovie: false),
    ]);
    final Set<String> names = <String>{
      for (final List<TmdbGenre> list in both)
        for (final TmdbGenre genre in list) genre.name,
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
