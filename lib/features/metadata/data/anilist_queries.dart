import '../../../core/content/content_type.dart';

/// GraphQL documents. Kept as plain strings so the allowlisted transport only
/// ever sees one endpoint and tests can assert the variables/aliases.
class AniListQueries {
  const AniListQueries._();

  static const String _mediaFields =
      'id '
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

  static const String _cardFields =
      'id '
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

  static const String _relationFragment =
      'relations { edges { relationType(version: 2) node { $_cardFields } } } '
      'recommendations(perPage: 10, sort: RATING_DESC) '
      '{ nodes { mediaRecommendation { $_cardFields } } } '
      'characters(sort: [ROLE, RELEVANCE], perPage: 12) '
      '{ edges { role node { id name { full } image { large } } '
      'voiceActors { id name { full } image { large } languageV2 } } } '
      'staff(perPage: 12, sort: [RELEVANCE, ID]) '
      '{ edges { role node { id name { full } image { large } } } }';

  static String home(ContentType type) {
    final String mediaType =
        type == ContentType.manga || type == ContentType.novel
            ? 'MANGA'
            : 'ANIME';
    final String format =
        type == ContentType.novel ? ', format: NOVEL' : '';
    String rail(String name, String args) =>
        '$name: Page(page: 1, perPage: 12) { '
        'pageInfo { total currentPage hasNextPage } '
        'media(type: $mediaType, $args, isAdult: false$format) '
        '{ $_mediaFields } } ';
    return 'query { '
        '${rail('trending', 'sort: TRENDING_DESC')}'
        '${rail('popular', 'sort: POPULARITY_DESC')}'
        '${rail('top', 'sort: SCORE_DESC')}'
        '${rail('upcoming', 'status: NOT_YET_RELEASED, sort: POPULARITY_DESC')}'
        '${rail('latest', 'status: RELEASING, sort: POPULARITY_DESC')}'
        '${rail('favourites', 'sort: FAVOURITES_DESC')}'
        '}';
  }

  static const String search =
      'query (\$search: String, \$type: MediaType, \$page: Int, \$perPage: Int) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage lastPage hasNextPage } '
      'media(search: \$search, type: \$type, sort: SEARCH_MATCH, isAdult: false) '
      '{ $_mediaFields } } }';

  static const String browse =
      'query (\$type: MediaType, \$page: Int, \$perPage: Int, '
      '\$genres: [String], \$tags: [String], \$format: MediaFormat, '
      '\$status: MediaStatus, \$season: MediaSeason, \$seasonYear: Int, '
      '\$minScore: Int, \$country: CountryCode, \$sort: [MediaSort]) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage lastPage hasNextPage } '
      'media(type: \$type, genre_in: \$genres, tag_in: \$tags, format: \$format, '
      'status: \$status, season: \$season, seasonYear: \$seasonYear, '
      'averageScore_greater: \$minScore, countryOfOrigin: \$country, '
      'sort: \$sort, isAdult: false) { $_mediaFields } } }';

  static const String details =
      'query (\$id: Int) { Media(id: \$id, isAdult: false) '
      '{ $_mediaFields $_relationFragment } }';

  static const String schedule =
      'query (\$page: Int, \$perPage: Int) { '
      'Page(page: \$page, perPage: \$perPage) { '
      'pageInfo { total currentPage hasNextPage } '
      'airingSchedules(airingAt_greater: \$since, sort: TIME) '
      '{ airingAt episode media { $_cardFields } } } }';

  static const String genres =
      'query { GenreCollection MediaTagCollection { name rank isAdult category } }';

  static const List<String> homeAliases = <String>[
    'trending',
    'popular',
    'top',
    'upcoming',
    'latest',
    'favourites',
  ];
}
