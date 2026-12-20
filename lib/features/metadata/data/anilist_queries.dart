import '../../../core/content/content_type.dart';

/// GraphQL documents. Kept as plain strings so the allowlisted transport only
/// ever sees one endpoint and tests can assert the variables/aliases.
class AniListQueries {
  const AniListQueries._();

  static const String _mediaFields = 'id '
      'title { romaji english native } '
      'description '
      'coverImage { extraLarge large medium color } '
      'bannerImage '
      'type '
      'format '
      'status '
      'season '
      'seasonYear '
      'startDate { year month day } '
      'endDate { year month day } '
      'episodes '
      'chapters '
      'volumes '
      'duration '
      'countryOfOrigin '
      'source '
      'averageScore '
      'popularity '
      'favourites '
      'rankings { rank type allTime season year } '
      'genres '
      'tags { name rank isMediaSpoiler isGeneralSpoiler category } '
      'studios(isMain: true) { nodes { id name } } '
      'trailer { id site thumbnail } '
      'externalLinks { id url site type } '
      'synonyms '
      'nextAiringEpisode { episode airingAt timeUntilAiring } '
      'streamingEpisodes { title thumbnail url site } '
      'isAdult '
      'siteUrl';

  static const String _cardFields = 'id '
      'title { romaji english native } '
      'coverImage { extraLarge large medium color } '
      'bannerImage '
      'type '
      'format '
      'status '
      'seasonYear '
      'startDate { year month day } '
      'episodes '
      'chapters '
      'countryOfOrigin '
      'averageScore '
      'genres '
      'isAdult '
      'siteUrl';

  /// CR-57/58: the Home query asks nine aliases at once, and AniList rejects a
  /// document over 500 complexity points. The full detail field set is 702;
  /// this lean set keeps everything a Home card, hero, chip filter and Kids
  /// Mode check needs and stays under the limit.
  static const String _homeFields = 'id '
      'title { romaji english native } '
      'description '
      'coverImage { extraLarge large medium color } '
      'bannerImage '
      'type '
      'format '
      'status '
      'season '
      'seasonYear '
      'startDate { year month day } '
      'episodes '
      'chapters '
      'duration '
      'countryOfOrigin '
      'averageScore '
      'genres '
      'nextAiringEpisode { episode airingAt timeUntilAiring } '
      'trailer { id site thumbnail } '
      'tags { name rank isMediaSpoiler isGeneralSpoiler category } '
      'isAdult '
      'siteUrl';

  static const String _relationFragment =
      'relations { edges { relationType(version: 2) node { $_cardFields } } } '
      'recommendations(perPage: 10, sort: RATING_DESC) '
      '{ nodes { mediaRecommendation { $_cardFields } } } '
      'characters(sort: [ROLE, RELEVANCE], perPage: 12) '
      '{ edges { role node { id name { full } image { large } } '
      'voiceActors { id name { full } image { large } languageV2 } } } '
      'staff(perPage: 12, sort: [RELEVANCE, ID]) '
      '{ edges { role node { id name { full } image { large } } } }';

  /// CR-57/58: one AniList page per Home rail. A rail therefore always has a
  /// live source even when the generic trending/top pool would not contain its
  /// niche (for example Classic Anime or Isekai). Chips filter each rail's own
  /// pool locally, so a chip with no real match is hidden.
  static String home(ContentType type, {bool includeAdult = false}) {
    final String mediaType =
        type == ContentType.manga || type == ContentType.novel
            ? 'MANGA'
            : 'ANIME';
    final String format = type == ContentType.novel
        ? ', format: NOVEL'
        : type == ContentType.manga
            ? ', format_not: NOVEL'
            : '';
    // Adult Mode drops the server-side isAdult filter so flagged media is
    // returned alongside the regular catalogue. The default and Kids Mode
    // keep isAdult: false.
    final String adultClause = includeAdult ? '' : ', isAdult: false';
    String rail(String name, String args) =>
        '$name: Page(page: 1, perPage: 24) { '
        'pageInfo { total currentPage hasNextPage } '
        'media(type: $mediaType, $args$adultClause$format) '
        '{ $_homeFields } } ';
    if (type == ContentType.novel) {
      return 'query { '
          '${rail('latestChapters', 'status: RELEASING, sort: UPDATED_AT_DESC')}'
          '${rail('trendingNow', 'sort: TRENDING_DESC')}'
          '${rail('popularThisWeek', 'sort: POPULARITY_DESC')}'
          '${rail('topRated', 'sort: SCORE_DESC')}'
          '${rail('newReleases', 'sort: START_DATE_DESC')}'
          '${rail('reincarnation', 'tag: "Reincarnation", sort: POPULARITY_DESC')}'
          '${rail('completed', 'status: FINISHED, sort: POPULARITY_DESC')}'
          '${rail('comingSoon', 'status: NOT_YET_RELEASED, sort: POPULARITY_DESC')}'
          '${rail('recommended', 'sort: FAVOURITES_DESC')}'
          '}';
    }
    if (type == ContentType.manga) {
      return 'query { '
          '${rail('latestChapters', 'status: RELEASING, sort: UPDATED_AT_DESC')}'
          '${rail('trendingNow', 'sort: TRENDING_DESC')}'
          '${rail('popularThisWeek', 'sort: POPULARITY_DESC')}'
          '${rail('topRated', 'sort: SCORE_DESC')}'
          '${rail('newReleases', 'sort: START_DATE_DESC')}'
          '${rail('fullColour', 'tag: "Full Color", sort: POPULARITY_DESC')}'
          '${rail('completed', 'status: FINISHED, sort: POPULARITY_DESC')}'
          '${rail('comingSoon', 'status: NOT_YET_RELEASED, sort: POPULARITY_DESC')}'
          '${rail('recommended', 'sort: FAVOURITES_DESC')}'
          '}';
    }
    return 'query { '
        '${rail('trendingNow', 'sort: TRENDING_DESC')}'
        '${rail('freshReleases', 'status: RELEASING, sort: UPDATED_AT_DESC')}'
        '${rail('airingNow', 'status: RELEASING, sort: POPULARITY_DESC')}'
        '${rail('classicAnime', 'status: FINISHED, startDate_greater: 19900101, startDate_lesser: 20191231, sort: SCORE_DESC')}'
        '${rail('isekai', 'tag: "Isekai", sort: POPULARITY_DESC')}'
        '${rail('inProgress', 'status: RELEASING, sort: TRENDING_DESC')}'
        '${rail('topRated', 'sort: SCORE_DESC')}'
        '${rail('comingSoon', 'status: NOT_YET_RELEASED, sort: POPULARITY_DESC')}'
        '${rail('recommended', 'sort: FAVOURITES_DESC')}'
        '}';
  }

  static String search({bool includeAdult = false}) =>
      'query (\$search: String, \$type: MediaType, \$format: MediaFormat, '
      '\$formatNot: MediaFormat, \$page: Int, \$perPage: Int) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage lastPage hasNextPage } '
      'media(search: \$search, type: \$type, format: \$format, '
      'format_not: \$formatNot, sort: SEARCH_MATCH'
      '${includeAdult ? '' : ', isAdult: false'}) '
      '{ $_mediaFields } } }';

  static String browse({bool includeAdult = false}) =>
      'query (\$type: MediaType, \$page: Int, \$perPage: Int, '
      '\$genres: [String], \$excludedGenres: [String], \$tags: [String], '
      '\$format: MediaFormat, '
      '\$formatNot: MediaFormat, '
      '\$status: MediaStatus, \$season: MediaSeason, \$seasonYear: Int, '
      '\$minScore: Int, \$country: CountryCode, \$sort: [MediaSort]) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage lastPage hasNextPage } '
      'media(type: \$type, genre_in: \$genres, genre_not_in: \$excludedGenres, '
      'tag_in: \$tags, format: \$format, '
      'format_not: \$formatNot, '
      'status: \$status, season: \$season, seasonYear: \$seasonYear, '
      'averageScore_greater: \$minScore, countryOfOrigin: \$country, '
      'sort: \$sort${includeAdult ? '' : ', isAdult: false'}) '
      '{ $_mediaFields } } }';

  /// CR-57/58 follow-up: Home rail chips are real AniList queries. The rail
  /// base (trending, airing, classic, tag…) is combined with the chip's own
  /// kind/format/status/genre/tag/year/episode range, so a chip never filters
  /// only the rail's first page on the device.
  static String rail({bool includeAdult = false}) =>
      'query (\$type: MediaType, \$page: Int, \$perPage: Int, '
      '\$genres: [String], \$excludedGenres: [String], \$tags: [String], '
      '\$formats: [MediaFormat], \$formatNot: MediaFormat, '
      '\$statuses: [MediaStatus], \$seasonYear: Int, '
      '\$startGreater: FuzzyDateInt, \$startLesser: FuzzyDateInt, '
      '\$episodesGreater: Int, \$episodesLesser: Int, '
      '\$chaptersGreater: Int, \$chaptersLesser: Int, '
      '\$country: CountryCode, \$minScore: Int, \$sort: [MediaSort]) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage lastPage hasNextPage } '
      'media(type: \$type, genre_in: \$genres, genre_not_in: \$excludedGenres, '
      'tag_in: \$tags, format_in: \$formats, format_not: \$formatNot, '
      'status_in: \$statuses, seasonYear: \$seasonYear, '
      'startDate_greater: \$startGreater, startDate_lesser: \$startLesser, '
      'episodes_greater: \$episodesGreater, episodes_lesser: \$episodesLesser, '
      'chapters_greater: \$chaptersGreater, chapters_lesser: \$chaptersLesser, '
      'countryOfOrigin: \$country, averageScore_greater: \$minScore, '
      'sort: \$sort${includeAdult ? '' : ', isAdult: false'}) '
      '{ $_homeFields } } }';

  static const String details =
      'query (\$id: Int) { Media(id: \$id, isAdult: false) '
      '{ $_mediaFields $_relationFragment } }';

  static const String _detailsAdult =
      'query (\$id: Int) { Media(id: \$id) '
      '{ $_mediaFields $_relationFragment } }';

  static String detailsFor({bool includeAdult = false}) =>
      includeAdult ? _detailsAdult : details;

  static const String schedule = 'query (\$page: Int, \$perPage: Int, '
      '\$since: Int, \$until: Int) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage hasNextPage } '
      'airingSchedules(airingAt_greater: \$since, airingAt_lesser: \$until, '
      'sort: TIME) { airingAt episode media { $_cardFields } } } }';

  static const String genres =
      'query { GenreCollection MediaTagCollection { name rank isAdult category } }';

  static const List<String> homeAliases = <String>[
    'trendingNow',
    'freshReleases',
    'airingNow',
    'classicAnime',
    'isekai',
    'inProgress',
    'topRated',
    'comingSoon',
    'recommended',
    'latestChapters',
    'popularThisWeek',
    'newReleases',
    'fullColour',
    'completed',
    'reincarnation',
  ];
}
