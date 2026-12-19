import '../../../core/content/content_filters.dart';
import '../../../core/content/content_type.dart';
import '../../../core/content/rail_catalogue.dart';
import '../../catalogue/data/mock_catalogue.dart';
import '../../home/models/home_models.dart';
import 'anilist_client.dart';
import 'anilist_models.dart';
import 'anilist_queries.dart';
import 'metadata_mapping.dart';
import 'metadata_provider.dart';
import 'tmdb_models.dart';

/// AniList implementation of [MetadataProvider]. Only metadata is fetched;
/// playback resolves through the installed source list.
class AniListProvider implements MetadataProvider, AiringScheduleProvider {
  AniListProvider(this.client);

  final AniListClient client;

  static const Duration listTtl = Duration(hours: 6);
  static const Duration detailsTtl = Duration(hours: 24);
  static const Duration collectionsTtl = Duration(days: 7);

  @override
  bool get supportsMoviesAndSeries => false;

  /// Cache-key mode segment. Kids Mode always wins over Adult Mode so an
  /// adult-enabled response can never be served to a child profile.
  static String _modeKey(bool kidsMode, bool adultMode) =>
      kidsMode ? 'kids' : (adultMode ? 'adult' : 'all');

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
    if (type == ContentType.movieTv) return const <MediaTitle>[];
    final bool adultAllowed = adultMode && !kidsMode;
    final RailDefinition? rail = railById(type, railId);
    if (rail == null) return const <MediaTitle>[];
    _RailSpec spec = _baseRailSpec(railId);
    if (chipId != 'all') {
      RailChip? chip;
      for (final RailChip candidate in rail.chips) {
        if (candidate.id == chipId) {
          chip = candidate;
          break;
        }
      }
      if (chip != null && !chip.isAll) {
        spec = _applyChip(spec, chip, type);
      }
    }
    // Recommended For You passes the library's own genres through
    // [ContentFilters]; merge them into the rail query instead of dropping
    // them. Other Home chips leave filters empty.
    final Set<String> genres = <String>{...spec.genres, ...filters.genres};
    final String filterKey = (filters.genres.toList()..sort()).join(',');
    final String? formatNot = type == ContentType.manga ? 'NOVEL' : null;
    final Set<String> formats = <String>{
      if (type == ContentType.novel) 'NOVEL',
      ...spec.formats,
    };
    final String cacheKey = 'anilist:rail:${type.name}:$railId:$chipId:'
        '${_modeKey(kidsMode, adultMode)}:$filterKey:$page';
    final Map<String, dynamic> data = await client.query(
      AniListQueries.rail(includeAdult: adultAllowed),
      variables: <String, dynamic>{
        'type': _mediaType(type),
        'page': page,
        'perPage': 24,
        if (genres.isNotEmpty) 'genres': genres.toList(growable: false),
        if (spec.tags.isNotEmpty) 'tags': spec.tags,
        if (formats.isNotEmpty) 'formats': formats.toList(growable: false),
        if (formatNot != null) 'formatNot': formatNot,
        if (spec.statuses.isNotEmpty) 'statuses': spec.statuses,
        if (spec.seasonYear != null) 'seasonYear': spec.seasonYear,
        if (spec.startGreater != null) 'startGreater': spec.startGreater,
        if (spec.startLesser != null) 'startLesser': spec.startLesser,
        if (spec.episodesGreater != null)
          'episodesGreater': spec.episodesGreater,
        if (spec.episodesLesser != null) 'episodesLesser': spec.episodesLesser,
        if (spec.chaptersGreater != null)
          'chaptersGreater': spec.chaptersGreater,
        if (spec.chaptersLesser != null) 'chaptersLesser': spec.chaptersLesser,
        if (spec.country != null) 'country': spec.country,
        if (spec.minScore != null) 'minScore': spec.minScore,
        'sort': <String>[spec.sort],
      },
      cacheKey: cacheKey,
      ttl: listTtl,
    );
    return _mapPage(data, type, kidsMode, adultMode);
  }

  /// The rail's own AniList base, matching the alias used by [home].
  _RailSpec _baseRailSpec(String railId) {
    switch (railId) {
      case 'trendingNow':
        return const _RailSpec(sort: 'TRENDING_DESC');
      case 'latestChapters':
      case 'freshReleases':
        return const _RailSpec(
          statuses: <String>['RELEASING'],
          sort: 'UPDATED_AT_DESC',
        );
      case 'airingNow':
        return const _RailSpec(statuses: <String>['RELEASING']);
      case 'classicAnime':
        return const _RailSpec(
          statuses: <String>['FINISHED'],
          startGreater: 19900101,
          startLesser: 20191231,
          sort: 'SCORE_DESC',
        );
      case 'isekai':
        return const _RailSpec(tags: <String>['Isekai']);
      case 'inProgress':
        return const _RailSpec(
          statuses: <String>['RELEASING'],
          sort: 'TRENDING_DESC',
        );
      case 'topRated':
        return const _RailSpec(sort: 'SCORE_DESC');
      case 'comingSoon':
        return const _RailSpec(statuses: <String>['NOT_YET_RELEASED']);
      case 'recommended':
        return const _RailSpec(sort: 'FAVOURITES_DESC');
      case 'newReleases':
        return const _RailSpec(sort: 'START_DATE_DESC');
      case 'fullColour':
        return const _RailSpec(tags: <String>['Full Color']);
      case 'completed':
        return const _RailSpec(statuses: <String>['FINISHED']);
      case 'reincarnation':
        return const _RailSpec(tags: <String>['Reincarnation']);
      case 'animeMovies':
        return const _RailSpec(formats: <String>['MOVIE']);
      case 'animeRomance':
      case 'mangaRomance':
      case 'novelRomance':
        return const _RailSpec(genres: <String>['Romance']);
      case 'animeSports':
        return const _RailSpec(genres: <String>['Sports']);
      case 'mangaAction':
        return const _RailSpec(genres: <String>['Action']);
      case 'mangaFantasy':
      case 'novelFantasy':
        return const _RailSpec(genres: <String>['Fantasy']);
      default:
        return const _RailSpec();
    }
  }

  /// Adds a chip's real criteria on top of the rail base. Unsupported facets
  /// are dropped rather than guessed; the server result is not re-filtered on
  /// the device, so a chip always reflects the provider's own vocabulary.
  _RailSpec _applyChip(_RailSpec base, RailChip chip, ContentType type) {
    final Set<String> genres = <String>{...base.genres, ...chip.genres};
    final Set<String> tags = <String>{
      ...base.tags,
      for (final String tag in chip.tags) ..._aniListTag(tag),
      for (final String demographic in chip.demographics)
        ..._aniListDemographic(demographic),
      for (final String colour in chip.colours) ..._aniListColour(colour),
    };
    final Set<String> formats = <String>{
      ...base.formats,
      for (final String format in chip.formats)
        if (_aniListFormat(format, type) != null) _aniListFormat(format, type)!,
    };
    final Set<String> statuses = <String>{
      ...base.statuses,
      for (final String status in chip.statuses)
        if (_aniListStatus(status) != null) _aniListStatus(status)!,
    };
    int? startGreater = base.startGreater;
    int? startLesser = base.startLesser;
    if (chip.minYear != null) startGreater = chip.minYear! * 10000 + 101;
    if (chip.maxYear != null) startLesser = chip.maxYear! * 10000 + 1231;
    final DateTime now = DateTime.now();
    if (chip.withinDays != null) {
      final DateTime from = now.subtract(Duration(days: chip.withinDays!));
      startGreater = _dateInt(from.subtract(const Duration(days: 1)));
      startLesser = _dateInt(now.add(const Duration(days: 1)));
    }
    if (chip.futureDays != null) {
      startGreater = _dateInt(now.subtract(const Duration(days: 1)));
      startLesser = _dateInt(now.add(Duration(days: chip.futureDays! + 1)));
    }
    int? episodesGreater = base.episodesGreater;
    int? episodesLesser = base.episodesLesser;
    int? chaptersGreater = base.chaptersGreater;
    int? chaptersLesser = base.chaptersLesser;
    if (chip.minEpisodes != null) {
      if (type.isReading) {
        chaptersGreater = chip.minEpisodes! - 1;
      } else {
        episodesGreater = chip.minEpisodes! - 1;
      }
    }
    if (chip.maxEpisodes != null) {
      if (type.isReading) {
        chaptersLesser = chip.maxEpisodes! + 1;
      } else {
        episodesLesser = chip.maxEpisodes! + 1;
      }
    }
    return _RailSpec(
      genres: genres.toList(growable: false),
      tags: tags.toList(growable: false),
      formats: formats.toList(growable: false),
      statuses: statuses.toList(growable: false),
      country: base.country ?? _aniListCountry(chip.kinds, type),
      seasonYear: chip.thisYear ? now.year : base.seasonYear,
      startGreater: startGreater,
      startLesser: startLesser,
      episodesGreater: episodesGreater,
      episodesLesser: episodesLesser,
      chaptersGreater: chaptersGreater,
      chaptersLesser: chaptersLesser,
      minScore: base.minScore,
      sort: base.sort,
    );
  }

  static const Map<String, String> _tagAliases = <String, String>{
    'Reborn Adventure': 'Reincarnation',
    'Reincarnation': 'Reincarnation',
    'Reborn': 'Reincarnation',
    'Transmigrated': 'Reincarnation',
    'Transmigration': 'Reincarnation',
    'Trapped in a Game': 'Video Games',
    'Video Game': 'Video Games',
    'Video Games': 'Video Games',
    'Virtual World': 'Virtual World',
    'Summoned Hero': 'Summoned Hero',
    'Summoned': 'Summoned Hero',
    'Overpowered Hero': 'Overpowered Protagonist',
    'Overpowered Protagonist': 'Overpowered Protagonist',
    'Overpowered': 'Overpowered Protagonist',
    'Royal and Nobility': 'Royalty',
    'Royalty': 'Royalty',
    'Nobility': 'Royalty',
    'One More Chance': 'Time Loop',
    'Time Loop': 'Time Loop',
    'Cult Classic': 'Cult Classic',
    'Cult': 'Cult Classic',
    'Shounen': 'Shounen',
    'Award Winner': 'Award Winning',
    'Award Winning': 'Award Winning',
  };

  List<String> _aniListTag(String tag) {
    final String? mapped = _tagAliases[tag];
    return <String>[mapped ?? tag];
  }

  List<String> _aniListDemographic(String demographic) {
    switch (demographic) {
      case 'Shonen':
        return const <String>['Shounen'];
      case 'Shojo':
        return const <String>['Shoujo'];
      case 'Seinen':
        return const <String>['Seinen'];
      case 'Josei':
        return const <String>['Josei'];
      default:
        return <String>[demographic];
    }
  }

  List<String> _aniListColour(String colour) {
    if (colour == 'Full colour') {
      return const <String>['Full Color', 'Full Colour'];
    }
    return <String>[colour];
  }

  String? _aniListFormat(String format, ContentType type) {
    if (type == ContentType.anime) {
      switch (format) {
        case 'TV':
        case 'Series':
          return 'TV';
        case 'TV Short':
          return 'TV_SHORT';
        case 'Movie':
        case 'Movies':
          return 'MOVIE';
        case 'OVA':
          return 'OVA';
        case 'Special':
          return 'SPECIAL';
        case 'ONA':
          return 'ONA';
      }
    } else if (type == ContentType.manga && format == 'One-shot') {
      return 'ONE_SHOT';
    }
    return null;
  }

  String? _aniListStatus(String status) {
    switch (status) {
      case 'Airing':
      case 'Ongoing':
        return 'RELEASING';
      case 'Completed':
      case 'Finished':
        return 'FINISHED';
      case 'Upcoming':
        return 'NOT_YET_RELEASED';
      case 'Cancelled':
        return 'CANCELLED';
      case 'Hiatus':
        return 'HIATUS';
    }
    return null;
  }

  String? _aniListCountry(Set<String> kinds, ContentType type) {
    for (final String kind in kinds) {
      switch (type) {
        case ContentType.anime:
          switch (kind) {
            case 'Anime (Japan)':
              return 'JP';
            case 'Donghua (China)':
              return 'CN';
            case 'Korean animation':
              return 'KR';
            case 'Western animation':
              return 'US';
          }
        case ContentType.manga:
          switch (kind) {
            case 'Manga':
              return 'JP';
            case 'Manhwa':
              return 'KR';
            case 'Manhua':
              return 'CN';
            case 'Webcomic':
              return 'KR';
          }
        case ContentType.novel:
          switch (kind) {
            case 'Light novel':
              return 'JP';
            case 'Chinese web novel':
              return 'CN';
            case 'Korean novel':
              return 'KR';
            case 'Web novel':
              return 'KR';
          }
        case ContentType.movieTv:
          return null;
      }
    }
    return null;
  }

  int _dateInt(DateTime value) =>
      value.year * 10000 + value.month * 100 + value.day;

  @override
  Future<HomeFeed> home(
    ContentType type, {
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final Map<String, dynamic> data = await client.query(
      AniListQueries.home(type, includeAdult: adultAllowed),
      cacheKey:
          'anilist:home:${type.name}:${_modeKey(kidsMode, adultMode)}',
      ttl: listTtl,
    );
    final Map<String, MediaTitle> byId = <String, MediaTitle>{};
    for (final String alias in AniListQueries.homeAliases) {
      final Object? page = data[alias];
      if (page is! Map<String, dynamic>) continue;
      for (final AniListMedia media in _mediaList(page['media'])) {
        if (!adultAllowed && isMatureMedia(media)) continue;
        final MediaTitle mapped =
            mapAniListMedia(media, contentType: type, kidsMode: kidsMode);
        if (mapped.title.isEmpty) continue;
        byId[mapped.id] = mapped;
      }
    }
    final List<MediaTitle> all = byId.values.toList(growable: false);
    if (all.isEmpty) {
      return HomeFeed(
        mode: type,
        heroes: const <MediaTitle>[],
        rows: const <HomeRow>[],
      );
    }
    final List<RailDefinition> rails = homeRailsFor(type);
    // Rails added after the nine aliased ones (genre and movie shelves) have
    // no alias in the batched Home document, so fetch them as their own small
    // queries. Running them in parallel keeps Home at one round-trip and the
    // nine-alias document stays inside AniList's complexity budget.
    final List<String> extraIds = <String>[
      for (final RailDefinition rail in rails)
        if (!AniListQueries.homeAliases.contains(rail.id)) rail.id,
    ];
    final Map<String, List<MediaTitle>> extra = <String, List<MediaTitle>>{};
    if (extraIds.isNotEmpty) {
      final List<List<MediaTitle>> extraRows = await Future.wait(
        <Future<List<MediaTitle>>>[
          for (final String id in extraIds)
            _homeExtraRail(
              type,
              id,
              kidsMode: kidsMode,
              adultMode: adultMode,
            ),
        ],
      );
      for (int i = 0; i < extraIds.length; i++) {
        extra[extraIds[i]] = extraRows[i];
      }
    }
    final List<MediaTitle> heroes = all.take(5).toList(growable: false);
    final List<HomeRow> rows = <HomeRow>[];
    for (final RailDefinition rail in rails) {
      final List<MediaTitle> fetched = extra[rail.id] ?? const <MediaTitle>[];
      final List<MediaTitle> aliasTitles = fetched.isNotEmpty
          ? fetched
          : _titlesForAlias(
              data,
              rail.id,
              type,
              kidsMode: kidsMode,
              adultMode: adultMode,
            );
      // A dedicated alias is already the rail; do not run the base predicate
      // again because AniList uses its own tag names. If an alias is missing,
      // fall back to the local base rules over everything we fetched.
      final List<MediaTitle> selected = aliasTitles.isEmpty
          ? railTitlesFor(type, rail.id, all)
          : sortRailTitles(aliasTitles, rail.sort);
      if (selected.isEmpty) continue;
      rows.add(
        HomeRow(
          id: rail.id,
          title: rail.title,
          items: <HomeRowItem>[
            for (final MediaTitle title in selected) HomeRowItem(title),
          ],
        ),
      );
    }
    return HomeFeed(mode: type, heroes: heroes, rows: rows);
  }

  /// A best-effort fetch for a Home rail that has no alias in the batched
  /// document. A failure hides only this shelf; the rest of Home still loads.
  Future<List<MediaTitle>> _homeExtraRail(
    ContentType type,
    String railId, {
    required bool kidsMode,
    required bool adultMode,
  }) async {
    try {
      return await rail(
        railId,
        type: type,
        kidsMode: kidsMode,
        adultMode: adultMode,
      );
    } on Object {
      return const <MediaTitle>[];
    }
  }

  List<MediaTitle> _titlesForAlias(
    Map<String, dynamic> data,
    String alias,
    ContentType type, {
    required bool kidsMode,
    required bool adultMode,
  }) {
    final bool adultAllowed = adultMode && !kidsMode;
    final Object? page = data[alias];
    if (page is! Map<String, dynamic>) return const <MediaTitle>[];
    final Map<String, MediaTitle> byId = <String, MediaTitle>{};
    for (final AniListMedia media in _mediaList(page['media'])) {
      if (!adultAllowed && isMatureMedia(media)) continue;
      final MediaTitle mapped =
          mapAniListMedia(media, contentType: type, kidsMode: kidsMode);
      if (mapped.title.isEmpty) continue;
      byId[mapped.id] = mapped;
    }
    return byId.values.toList(growable: false);
  }

  List<AniListMedia> _mediaList(Object? value) {
    if (value is! List) return const <AniListMedia>[];
    final List<AniListMedia> out = <AniListMedia>[];
    for (final Object? item in value) {
      if (item is! Map<String, dynamic>) continue;
      final AniListMedia media = AniListMedia.fromJson(item);
      if (media.id != 0) out.add(media);
    }
    return out;
  }

  @override
  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final String trimmed = query.trim();
    if (trimmed.isEmpty) return const <MediaTitle>[];
    final Map<String, dynamic> data = await client.query(
      AniListQueries.search(includeAdult: adultAllowed),
      variables: <String, dynamic>{
        'search': trimmed,
        'type': _mediaType(type),
        if (type == ContentType.novel) 'format': 'NOVEL',
        if (type == ContentType.manga) 'formatNot': 'NOVEL',
        'page': page,
        'perPage': 20,
      },
      cacheKey: 'anilist:search:${type.name}:$trimmed:$page:'
          '${_modeKey(kidsMode, adultMode)}',
      ttl: listTtl,
    );
    return _mapPage(data, type, kidsMode, adultMode);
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
    final bool adultAllowed = adultMode && !kidsMode;
    final String? effectiveFormat =
        format ?? (type == ContentType.novel ? 'NOVEL' : null);
    final String? effectiveFormatNot =
        effectiveFormat == null && type == ContentType.manga ? 'NOVEL' : null;
    final String cacheKey = 'anilist:browse:${type.name}:'
        '${_modeKey(kidsMode, adultMode)}:'
        '${genres.join(',')}|${excludedGenres.join(',')}|${tags.join(',')}|'
        '${effectiveFormat ?? ''}|'
        '${effectiveFormatNot ?? ''}|'
        '${status ?? ''}|'
        '${season ?? ''}|${seasonYear ?? ''}|${minScore ?? ''}|'
        '${country ?? ''}|$sort|$page';
    final Map<String, dynamic> data = await client.query(
      AniListQueries.browse(includeAdult: adultAllowed),
      variables: <String, dynamic>{
        'type': _mediaType(type),
        'page': page,
        'perPage': 24,
        if (genres.isNotEmpty) 'genres': genres,
        if (excludedGenres.isNotEmpty) 'excludedGenres': excludedGenres,
        if (tags.isNotEmpty) 'tags': tags,
        if (effectiveFormat != null) 'format': effectiveFormat,
        if (effectiveFormatNot != null) 'formatNot': effectiveFormatNot,
        if (status != null) 'status': status,
        if (season != null) 'season': season,
        if (seasonYear != null) 'seasonYear': seasonYear,
        if (minScore != null) 'minScore': minScore,
        if (country != null) 'country': country,
        'sort': <String>[sort],
      },
      cacheKey: cacheKey,
      ttl: listTtl,
    );
    return _mapPage(data, type, kidsMode, adultMode);
  }

  List<MediaTitle> _mapPage(
    Map<String, dynamic> data,
    ContentType type,
    bool kidsMode,
    bool adultMode,
  ) {
    final bool adultAllowed = adultMode && !kidsMode;
    final Object? page = data['Page'];
    if (page is! Map<String, dynamic>) return const <MediaTitle>[];
    final List<MediaTitle> out = <MediaTitle>[];
    for (final AniListMedia media in _mediaList(page['media'])) {
      if (!adultAllowed && isMatureMedia(media)) continue;
      final MediaTitle mapped =
          mapAniListMedia(media, contentType: type, kidsMode: kidsMode);
      if (mapped.title.isNotEmpty) out.add(mapped);
    }
    return out;
  }

  @override
  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final int? anilistId = int.tryParse(id.replaceFirst('anilist-', ''));
    if (anilistId == null) return null;
    final Map<String, dynamic> data = await client.query(
      AniListQueries.detailsFor(includeAdult: adultAllowed),
      variables: <String, dynamic>{'id': anilistId},
      cacheKey: 'anilist:details:$anilistId${adultAllowed ? '|adult' : ''}',
      ttl: detailsTtl,
    );
    final Object? raw = data['Media'];
    if (raw is! Map<String, dynamic>) return null;
    final AniListMedia media = AniListMedia.fromJson(raw);
    if (media.id == 0) return null;
    if (!adultAllowed && isMatureMedia(media)) return null;
    return TitleMetadataBundle(
      media: media,
      cast: media.characters,
      staff: media.staff,
      relations: media.relations,
      recommendations: media.recommendations,
      streamingEpisodes: media.streamingEpisodes,
      externalLinks: media.externalLinks,
    );
  }

  @override
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async =>
      null;

  @override
  void updateLocale({required String language, required String region}) {}

  @override
  Future<List<String>> genres() async {
    final Map<String, dynamic> data = await client.query(
      AniListQueries.genres,
      cacheKey: 'anilist:collections:genres',
      ttl: collectionsTtl,
    );
    final Object? raw = data['GenreCollection'];
    if (raw is! List) {
      return <String>{
        for (final MediaTitle title in MockCatalogue.forType(ContentType.anime))
          ...title.genres,
      }.toList();
    }
    return <String>[
      for (final Object? item in raw)
        if (item is String) item
    ];
  }

  @override
  Future<List<AiringScheduleSlot>> airingSchedule({
    DateTime? since,
    DateTime? until,
    int page = 1,
    int perPage = 50,
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    final bool adultAllowed = adultMode && !kidsMode;
    final DateTime start = (since ?? DateTime.now()).toUtc();
    final DateTime end =
        (until ?? start.toLocal().add(const Duration(days: 14))).toUtc();
    final int sinceUnix = start.millisecondsSinceEpoch ~/ 1000;
    final int untilUnix = end.millisecondsSinceEpoch ~/ 1000;
    final Map<String, dynamic> data = await client.query(
      AniListQueries.schedule,
      variables: <String, dynamic>{
        'page': page,
        'perPage': perPage,
        'since': sinceUnix,
        'until': untilUnix,
      },
      cacheKey: 'anilist:schedule:$sinceUnix:$untilUnix:$page:$perPage:'
          '${_modeKey(kidsMode, adultMode)}',
      ttl: const Duration(minutes: 15),
    );
    final Object? pageData = data['Page'];
    if (pageData is! Map<String, dynamic>) {
      return const <AiringScheduleSlot>[];
    }
    final Object? rows = pageData['airingSchedules'];
    if (rows is! List) return const <AiringScheduleSlot>[];
    final List<AiringScheduleSlot> slots = <AiringScheduleSlot>[];
    for (final Object? row in rows) {
      if (row is! Map<String, dynamic>) continue;
      final int airingAt = row['airingAt'] is int
          ? row['airingAt'] as int
          : int.tryParse('${row['airingAt']}') ?? 0;
      final int episode = row['episode'] is int
          ? row['episode'] as int
          : int.tryParse('${row['episode']}') ?? 0;
      final Object? rawMedia = row['media'];
      if (airingAt <= 0 || episode <= 0 || rawMedia is! Map<String, dynamic>) {
        continue;
      }
      final AniListMedia media = AniListMedia.fromJson(rawMedia);
      if (media.id == 0) continue;
      if (!adultAllowed && isMatureMedia(media)) continue;
      final MediaTitle mapped =
          mapAniListMedia(media, contentType: ContentType.anime);
      if (mapped.title.isEmpty) continue;
      slots.add(
        AiringScheduleSlot(
          airingAt: airingAt,
          episode: episode,
          media: mapped,
        ),
      );
    }
    slots.sort(
      (AiringScheduleSlot a, AiringScheduleSlot b) =>
          a.airingAt.compareTo(b.airingAt),
    );
    return slots;
  }

  String _mediaType(ContentType type) =>
      type == ContentType.anime ? 'ANIME' : 'MANGA';
}

/// The AniList arguments for one rail plus one chip.
class _RailSpec {
  const _RailSpec({
    this.genres = const <String>[],
    this.tags = const <String>[],
    this.formats = const <String>[],
    this.statuses = const <String>[],
    this.country,
    this.seasonYear,
    this.startGreater,
    this.startLesser,
    this.episodesGreater,
    this.episodesLesser,
    this.chaptersGreater,
    this.chaptersLesser,
    this.minScore,
    this.sort = 'POPULARITY_DESC',
  });

  final List<String> genres;
  final List<String> tags;
  final List<String> formats;
  final List<String> statuses;
  final String? country;
  final int? seasonYear;
  final int? startGreater;
  final int? startLesser;
  final int? episodesGreater;
  final int? episodesLesser;
  final int? chaptersGreater;
  final int? chaptersLesser;
  final int? minScore;
  final String sort;
}
