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
/// playback remains a user-picked local file.
class AniListProvider implements MetadataProvider {
  AniListProvider(this.client);

  final AniListClient client;

  static const Duration listTtl = Duration(hours: 6);
  static const Duration detailsTtl = Duration(hours: 24);
  static const Duration collectionsTtl = Duration(days: 7);

  @override
  bool get supportsMoviesAndSeries => false;

  @override
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    int page = 1,
    bool kidsMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async =>
      const <MediaTitle>[];

  @override
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false}) async {
    final Map<String, dynamic> data = await client.query(
      AniListQueries.home(type),
      cacheKey: 'home:${type.name}:${kidsMode ? 'kids' : 'all'}',
      ttl: listTtl,
    );
    final Map<String, MediaTitle> byId = <String, MediaTitle>{};
    for (final String alias in AniListQueries.homeAliases) {
      final Object? page = data[alias];
      if (page is! Map<String, dynamic>) continue;
      for (final AniListMedia media in _mediaList(page['media'])) {
        if (kidsMode && isMatureMedia(media)) continue;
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
    final List<MediaTitle> heroes = all.take(5).toList(growable: false);
    final List<HomeRow> rows = <HomeRow>[];
    for (final RailDefinition rail in homeRailsFor(type)) {
      final List<MediaTitle> aliasTitles =
          _titlesForAlias(data, rail.id, type, kidsMode);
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

  List<MediaTitle> _titlesForAlias(
    Map<String, dynamic> data,
    String alias,
    ContentType type,
    bool kidsMode,
  ) {
    final Object? page = data[alias];
    if (page is! Map<String, dynamic>) return const <MediaTitle>[];
    final Map<String, MediaTitle> byId = <String, MediaTitle>{};
    for (final AniListMedia media in _mediaList(page['media'])) {
      if (kidsMode && isMatureMedia(media)) continue;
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
  }) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) return const <MediaTitle>[];
    final Map<String, dynamic> data = await client.query(
      AniListQueries.search,
      variables: <String, dynamic>{
        'search': trimmed,
        'type': _mediaType(type),
        'page': page,
        'perPage': 20,
      },
      cacheKey:
          'search:${type.name}:$trimmed:$page:${kidsMode ? 'kids' : 'all'}',
      ttl: listTtl,
    );
    return _mapPage(data, type, kidsMode);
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
    final String cacheKey = 'browse:${type.name}:${kidsMode ? 'kids' : 'all'}:'
        '${genres.join(',')}|${tags.join(',')}|${format ?? ''}|${status ?? ''}|'
        '${season ?? ''}|${seasonYear ?? ''}|${minScore ?? ''}|'
        '${country ?? ''}|$sort|$page';
    final Map<String, dynamic> data = await client.query(
      AniListQueries.browse,
      variables: <String, dynamic>{
        'type': _mediaType(type),
        'page': page,
        'perPage': 24,
        if (genres.isNotEmpty) 'genres': genres,
        if (tags.isNotEmpty) 'tags': tags,
        if (format != null) 'format': format,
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
    return _mapPage(data, type, kidsMode);
  }

  List<MediaTitle> _mapPage(
    Map<String, dynamic> data,
    ContentType type,
    bool kidsMode,
  ) {
    final Object? page = data['Page'];
    if (page is! Map<String, dynamic>) return const <MediaTitle>[];
    final List<MediaTitle> out = <MediaTitle>[];
    for (final AniListMedia media in _mediaList(page['media'])) {
      if (kidsMode && isMatureMedia(media)) continue;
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
  }) async {
    final int? anilistId = int.tryParse(id.replaceFirst('anilist-', ''));
    if (anilistId == null) return null;
    final Map<String, dynamic> data = await client.query(
      AniListQueries.details,
      variables: <String, dynamic>{'id': anilistId},
      cacheKey: 'details:$anilistId',
      ttl: detailsTtl,
    );
    final Object? raw = data['Media'];
    if (raw is! Map<String, dynamic>) return null;
    final AniListMedia media = AniListMedia.fromJson(raw);
    if (media.id == 0 || (kidsMode && isMatureMedia(media))) return null;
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
      cacheKey: 'collections:genres',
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

  String _mediaType(ContentType type) =>
      type == ContentType.anime ? 'ANIME' : 'MANGA';
}
