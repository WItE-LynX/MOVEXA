/// Batch A6 CR-73: typed, defensive TMDB models.
///
/// Every field is optional unless TMDB always supplies it. Missing data stays
/// null or empty and the mapper hides it; nothing is invented. Only metadata
/// and image paths are represented: no watch providers, person profiles,
/// avatars or user data.
library;

/// CR-73: `/configuration` response. Image URLs are still built through
/// [NetworkAllowlist.tmdbImage]; this model only records the advertised
/// sizes/base URLs for diagnostics and future size checks.
class TmdbConfiguration {
  const TmdbConfiguration({
    this.secureImageBaseUrl,
    this.imageBaseUrl,
    this.posterSizes = const <String>[],
    this.backdropSizes = const <String>[],
    this.logoSizes = const <String>[],
    this.stillSizes = const <String>[],
    this.profileSizes = const <String>[],
  });

  final String? secureImageBaseUrl;
  final String? imageBaseUrl;
  final List<String> posterSizes;
  final List<String> backdropSizes;
  final List<String> logoSizes;
  final List<String> stillSizes;

  /// Recorded but never used: MOVEXA shows no profile/avatar images.
  final List<String> profileSizes;

  static TmdbConfiguration fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const TmdbConfiguration();
    final Object? images = value['images'];
    if (images is! Map<String, dynamic>) return const TmdbConfiguration();
    return TmdbConfiguration(
      secureImageBaseUrl: _string(images['secure_base_url']),
      imageBaseUrl: _string(images['base_url']),
      posterSizes: _strings(images['poster_sizes']),
      backdropSizes: _strings(images['backdrop_sizes']),
      logoSizes: _strings(images['logo_sizes']),
      stillSizes: _strings(images['still_sizes']),
      profileSizes: _strings(images['profile_sizes']),
    );
  }
}

class TmdbGenre {
  const TmdbGenre({required this.id, required this.name});

  final int id;
  final String name;

  static TmdbGenre? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final int id = _int(value['id']) ?? 0;
    final String name = _string(value['name']) ?? '';
    if (id == 0 || name.isEmpty) return null;
    return TmdbGenre(id: id, name: name);
  }
}

class TmdbCountry {
  const TmdbCountry({required this.code, required this.name});

  final String code;
  final String name;

  static TmdbCountry? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String code = (_string(value['iso_3166_1']) ?? '').toUpperCase();
    if (code.isEmpty) return null;
    return TmdbCountry(code: code, name: _string(value['name']) ?? code);
  }
}

class TmdbSpokenLanguage {
  const TmdbSpokenLanguage({
    required this.code,
    required this.name,
    this.englishName,
  });

  final String code;
  final String name;
  final String? englishName;

  static TmdbSpokenLanguage? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String code = (_string(value['iso_639_1']) ?? '').toLowerCase();
    final String name = _string(value['name']) ?? '';
    if (code.isEmpty && name.isEmpty) return null;
    return TmdbSpokenLanguage(
      code: code,
      name: name.isEmpty ? code : name,
      englishName: _string(value['english_name']),
    );
  }
}

class TmdbProductionCompany {
  const TmdbProductionCompany({
    required this.id,
    required this.name,
    this.logoPath,
    this.originCountry,
  });

  final int id;
  final String name;
  final String? logoPath;
  final String? originCountry;

  static TmdbProductionCompany? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String name = _string(value['name']) ?? '';
    if (name.isEmpty) return null;
    return TmdbProductionCompany(
      id: _int(value['id']) ?? 0,
      name: name,
      logoPath: _string(value['logo_path']),
      originCountry: _string(value['origin_country']),
    );
  }
}

class TmdbNetwork {
  const TmdbNetwork({
    required this.id,
    required this.name,
    this.logoPath,
    this.originCountry,
  });

  final int id;
  final String name;
  final String? logoPath;
  final String? originCountry;

  static TmdbNetwork? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String name = _string(value['name']) ?? '';
    if (name.isEmpty) return null;
    return TmdbNetwork(
      id: _int(value['id']) ?? 0,
      name: name,
      logoPath: _string(value['logo_path']),
      originCountry: _string(value['origin_country']),
    );
  }
}

class TmdbImage {
  const TmdbImage({
    required this.path,
    this.width,
    this.height,
    this.aspectRatio,
    this.language,
    this.voteAverage,
    this.voteCount,
  });

  final String path;
  final int? width;
  final int? height;
  final double? aspectRatio;
  final String? language;
  final double? voteAverage;
  final int? voteCount;

  static TmdbImage? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String path = _string(value['file_path']) ?? '';
    if (path.isEmpty) return null;
    return TmdbImage(
      path: path,
      width: _int(value['width']),
      height: _int(value['height']),
      aspectRatio: _double(value['aspect_ratio']),
      language: _string(value['iso_639_1']),
      voteAverage: _double(value['vote_average']),
      voteCount: _int(value['vote_count']),
    );
  }
}

class TmdbImages {
  const TmdbImages({
    this.posters = const <TmdbImage>[],
    this.backdrops = const <TmdbImage>[],
    this.logos = const <TmdbImage>[],
  });

  final List<TmdbImage> posters;
  final List<TmdbImage> backdrops;
  final List<TmdbImage> logos;

  static TmdbImages fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const TmdbImages();
    return TmdbImages(
      posters: _list(value['posters'], TmdbImage.fromJson),
      backdrops: _list(value['backdrops'], TmdbImage.fromJson),
      logos: _list(value['logos'], TmdbImage.fromJson),
    );
  }
}

class TmdbVideo {
  const TmdbVideo({
    required this.key,
    required this.site,
    required this.type,
    required this.name,
    required this.official,
    this.id,
    this.publishedAt,
  });

  final String key;
  final String site;
  final String type;
  final String name;
  final bool official;
  final String? id;
  final String? publishedAt;

  bool get isOfficialYoutubeTrailer =>
      official &&
      key.isNotEmpty &&
      site.toLowerCase() == 'youtube' &&
      type.toLowerCase() == 'trailer';

  static TmdbVideo? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String key = _string(value['key']) ?? '';
    if (key.isEmpty) return null;
    return TmdbVideo(
      key: key,
      site: _string(value['site']) ?? '',
      type: _string(value['type']) ?? '',
      name: _string(value['name']) ?? '',
      official: value['official'] == true,
      id: _string(value['id']),
      publishedAt: _string(value['published_at']),
    );
  }
}

class TmdbCastMember {
  const TmdbCastMember({
    required this.id,
    required this.name,
    required this.character,
    required this.order,
    this.profilePath,
  });

  final int id;
  final String name;
  final String character;
  final int order;
  final String? profilePath;

  static TmdbCastMember? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String name = _string(value['name']) ?? '';
    if (name.isEmpty) return null;
    return TmdbCastMember(
      id: _int(value['id']) ?? 0,
      name: name,
      character: _string(value['character']) ?? '',
      order: _int(value['order']) ?? 0,
      profilePath: _string(value['profile_path']),
    );
  }
}

class TmdbCollectionPart {
  const TmdbCollectionPart({
    required this.id,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.releaseDate,
    this.voteAverage,
  });

  final int id;
  final String mediaType;
  final String title;
  final String? posterPath;
  final String? releaseDate;
  final double? voteAverage;

  bool get isMovie => mediaType.toLowerCase() == 'movie';

  static TmdbCollectionPart? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final int id = _int(value['id']) ?? 0;
    if (id == 0) return null;
    final String type = _string(value['media_type']) ?? 'movie';
    return TmdbCollectionPart(
      id: id,
      mediaType: type,
      title: _string(value['title']) ?? _string(value['name']) ?? '',
      posterPath: _string(value['poster_path']),
      releaseDate:
          _string(value['release_date']) ?? _string(value['first_air_date']),
      voteAverage: _double(value['vote_average']),
    );
  }
}

class TmdbCollection {
  const TmdbCollection({
    required this.id,
    required this.name,
    this.posterPath,
    this.backdropPath,
    this.parts = const <TmdbCollectionPart>[],
  });

  final int id;
  final String name;
  final String? posterPath;
  final String? backdropPath;
  final List<TmdbCollectionPart> parts;

  static TmdbCollection? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final int id = _int(value['id']) ?? 0;
    final String name = _string(value['name']) ?? '';
    if (id == 0 || name.isEmpty) return null;
    return TmdbCollection(
      id: id,
      name: name,
      posterPath: _string(value['poster_path']),
      backdropPath: _string(value['backdrop_path']),
      parts: _list(value['parts'], TmdbCollectionPart.fromJson),
    );
  }
}

class TmdbSeasonSummary {
  const TmdbSeasonSummary({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.overview,
    this.posterPath,
    this.airDate,
    this.episodeCount,
  });

  final int id;
  final int seasonNumber;
  final String name;
  final String? overview;
  final String? posterPath;
  final String? airDate;
  final int? episodeCount;

  static TmdbSeasonSummary? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final int number = _int(value['season_number']) ?? -1;
    if (number < 0) return null;
    return TmdbSeasonSummary(
      id: _int(value['id']) ?? 0,
      seasonNumber: number,
      name: _string(value['name']) ?? 'Season $number',
      overview: _string(value['overview']),
      posterPath: _string(value['poster_path']),
      airDate: _string(value['air_date']),
      episodeCount: _int(value['episode_count']),
    );
  }
}

class TmdbEpisode {
  const TmdbEpisode({
    required this.id,
    required this.episodeNumber,
    required this.seasonNumber,
    required this.name,
    this.overview,
    this.stillPath,
    this.airDate,
    this.runtimeMinutes,
    this.voteAverage,
    this.voteCount,
  });

  final int id;
  final int episodeNumber;
  final int seasonNumber;
  final String name;
  final String? overview;
  final String? stillPath;
  final String? airDate;
  final int? runtimeMinutes;
  final double? voteAverage;
  final int? voteCount;

  static TmdbEpisode? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final int number = _int(value['episode_number']) ?? 0;
    return TmdbEpisode(
      id: _int(value['id']) ?? 0,
      episodeNumber: number,
      seasonNumber: _int(value['season_number']) ?? 0,
      name: _string(value['name']) ?? 'Episode $number',
      overview: _string(value['overview']),
      stillPath: _string(value['still_path']),
      airDate: _string(value['air_date']),
      runtimeMinutes: _int(value['runtime']),
      voteAverage: _double(value['vote_average']),
      voteCount: _int(value['vote_count']),
    );
  }
}

class TmdbSeasonDetails {
  const TmdbSeasonDetails({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.overview,
    this.posterPath,
    this.airDate,
    this.episodes = const <TmdbEpisode>[],
  });

  final int id;
  final int seasonNumber;
  final String name;
  final String? overview;
  final String? posterPath;
  final String? airDate;
  final List<TmdbEpisode> episodes;

  static TmdbSeasonDetails fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      return const TmdbSeasonDetails(
        id: 0,
        seasonNumber: 0,
        name: '',
      );
    }
    final int number = _int(value['season_number']) ?? 0;
    return TmdbSeasonDetails(
      id: _int(value['id']) ?? 0,
      seasonNumber: number,
      name: _string(value['name']) ?? 'Season $number',
      overview: _string(value['overview']),
      posterPath: _string(value['poster_path']),
      airDate: _string(value['air_date']),
      episodes: _list(value['episodes'], TmdbEpisode.fromJson),
    );
  }
}

class TmdbExternalIds {
  const TmdbExternalIds({
    this.imdbId,
    this.facebookId,
    this.instagramId,
    this.twitterId,
  });

  final String? imdbId;
  final String? facebookId;
  final String? instagramId;
  final String? twitterId;

  static TmdbExternalIds fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const TmdbExternalIds();
    return TmdbExternalIds(
      imdbId: _string(value['imdb_id']),
      facebookId: _string(value['facebook_id']),
      instagramId: _string(value['instagram_id']),
      twitterId: _string(value['twitter_id']),
    );
  }
}

/// A list/search/trending item. [mediaType] is `movie` or `tv`.
class TmdbTitle {
  const TmdbTitle({
    required this.mediaType,
    required this.id,
    required this.title,
    this.originalTitle,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.voteAverage,
    this.voteCount,
    this.popularity,
    this.originalLanguage,
    this.originCountries = const <String>[],
    this.status,
    this.adult = false,
    this.genreIds = const <int>[],
  });

  final String mediaType;
  final int id;
  final String title;
  final String? originalTitle;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final double? voteAverage;
  final int? voteCount;
  final double? popularity;
  final String? originalLanguage;

  /// ISO country codes from `origin_country` when the endpoint supplies them.
  /// List endpoints often omit movie origins; the mapper then leaves the field
  /// empty instead of guessing from the original language.
  final List<String> originCountries;

  /// Optional list status. Most TMDB lists omit it; details always carry it.
  final String? status;

  final bool adult;
  final List<int> genreIds;

  bool get isMovie => mediaType == 'movie';

  /// TMDB search/multi mixes people and other types; only movie/tv survive.
  static TmdbTitle? fromJson(Object? value, {String? mediaType}) {
    if (value is! Map<String, dynamic>) return null;
    final String type =
        (mediaType ?? _string(value['media_type']) ?? '').toLowerCase();
    if (type != 'movie' && type != 'tv') return null;
    final int id = _int(value['id']) ?? 0;
    if (id == 0) return null;
    final String title =
        _string(value['title']) ?? _string(value['name']) ?? '';
    if (title.isEmpty) return null;
    return TmdbTitle(
      mediaType: type,
      id: id,
      title: title,
      originalTitle:
          _string(value['original_title']) ?? _string(value['original_name']),
      overview: _string(value['overview']),
      posterPath: _string(value['poster_path']),
      backdropPath: _string(value['backdrop_path']),
      releaseDate:
          _string(value['release_date']) ?? _string(value['first_air_date']),
      voteAverage: _double(value['vote_average']),
      voteCount: _int(value['vote_count']),
      popularity: _double(value['popularity']),
      originalLanguage: _string(value['original_language']),
      originCountries: _strings(value['origin_country']),
      status: _string(value['status']),
      adult: value['adult'] == true,
      genreIds: _ints(value['genre_ids']),
    );
  }
}

class TmdbPage {
  const TmdbPage({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
  });

  final int page;
  final int totalPages;
  final int totalResults;
  final List<TmdbTitle> results;

  static TmdbPage fromJson(
    Object? value, {
    String? mediaType,
  }) {
    if (value is! Map<String, dynamic>) {
      return const TmdbPage(
        page: 1,
        totalPages: 0,
        totalResults: 0,
        results: <TmdbTitle>[],
      );
    }
    return TmdbPage(
      page: _int(value['page']) ?? 1,
      totalPages: _int(value['total_pages']) ?? 0,
      totalResults: _int(value['total_results']) ?? 0,
      results: _list(
        value['results'],
        (Object? item) => TmdbTitle.fromJson(item, mediaType: mediaType),
      ),
    );
  }
}

/// Full details, built from `movie/{id}` or `tv/{id}` with
/// `append_to_response`. Shared fields stay in one class so screens do not
/// branch on a second model hierarchy.
class TmdbTitleDetails {
  const TmdbTitleDetails({
    required this.isMovie,
    required this.id,
    required this.title,
    this.originalTitle,
    this.overview,
    this.tagline,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.firstAirDate,
    this.runtimeMinutes,
    this.episodeRuntimeMinutes,
    this.numberOfSeasons,
    this.numberOfEpisodes,
    this.status,
    this.voteAverage,
    this.voteCount,
    this.popularity,
    this.genres = const <TmdbGenre>[],
    this.originCountries = const <String>[],
    this.originalLanguage,
    this.spokenLanguages = const <TmdbSpokenLanguage>[],
    this.networks = const <TmdbNetwork>[],
    this.companies = const <TmdbProductionCompany>[],
    this.homepage,
    this.adult = false,
    this.certification,
    this.videos = const <TmdbVideo>[],
    this.images = const TmdbImages(),
    this.cast = const <TmdbCastMember>[],
    this.recommendations = const <TmdbTitle>[],
    this.similar = const <TmdbTitle>[],
    this.collection,
    this.seasons = const <TmdbSeasonSummary>[],
    this.externalIds = const TmdbExternalIds(),
    this.mediaType,
  });

  final bool isMovie;
  final int id;
  final String title;
  final String? originalTitle;
  final String? overview;
  final String? tagline;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final String? firstAirDate;
  final int? runtimeMinutes;
  final int? episodeRuntimeMinutes;
  final int? numberOfSeasons;
  final int? numberOfEpisodes;
  final String? status;
  final double? voteAverage;
  final int? voteCount;
  final double? popularity;
  final List<TmdbGenre> genres;
  final List<String> originCountries;
  final String? originalLanguage;
  final List<TmdbSpokenLanguage> spokenLanguages;
  final List<TmdbNetwork> networks;
  final List<TmdbProductionCompany> companies;
  final String? homepage;
  final bool adult;

  /// Region-certified rating; null when TMDB has none for the chosen region.
  final String? certification;
  final List<TmdbVideo> videos;
  final TmdbImages images;
  final List<TmdbCastMember> cast;
  final List<TmdbTitle> recommendations;
  final List<TmdbTitle> similar;
  final TmdbCollection? collection;
  final List<TmdbSeasonSummary> seasons;
  final TmdbExternalIds externalIds;

  /// Kept from list contexts when details come from a mixed row.
  final String? mediaType;

  String get date => releaseDate ?? firstAirDate ?? '';

  TmdbVideo? get officialTrailer {
    for (final TmdbVideo video in videos) {
      if (video.isOfficialYoutubeTrailer) return video;
    }
    for (final TmdbVideo video in videos) {
      if (video.site.toLowerCase() == 'youtube' &&
          video.type.toLowerCase() == 'trailer') {
        return video;
      }
    }
    return null;
  }

  static TmdbTitleDetails fromJson(
    Object? value, {
    required bool isMovie,
    required String region,
  }) {
    if (value is! Map<String, dynamic>) {
      return TmdbTitleDetails(
        isMovie: isMovie,
        id: 0,
        title: '',
        mediaType: isMovie ? 'movie' : 'tv',
      );
    }
    final int id = _int(value['id']) ?? 0;
    final String title =
        _string(value['title']) ?? _string(value['name']) ?? '';
    final Object? credits = value['credits'];
    final Object? videos = value['videos'];
    final Object? recommendations = value['recommendations'];
    final Object? similar = value['similar'];
    final Object? external = value['external_ids'];
    final List<int> runtimes = _ints(value['episode_run_time']);
    return TmdbTitleDetails(
      isMovie: isMovie,
      id: id,
      title: title,
      originalTitle:
          _string(value['original_title']) ?? _string(value['original_name']),
      overview: _string(value['overview']),
      tagline: _string(value['tagline']),
      posterPath: _string(value['poster_path']),
      backdropPath: _string(value['backdrop_path']),
      releaseDate: _string(value['release_date']),
      firstAirDate: _string(value['first_air_date']),
      runtimeMinutes: _int(value['runtime']),
      episodeRuntimeMinutes: runtimes.isEmpty ? null : runtimes.first,
      numberOfSeasons: _int(value['number_of_seasons']),
      numberOfEpisodes: _int(value['number_of_episodes']),
      status: _string(value['status']),
      voteAverage: _double(value['vote_average']),
      voteCount: _int(value['vote_count']),
      popularity: _double(value['popularity']),
      genres: _list(value['genres'], TmdbGenre.fromJson),
      originCountries: _strings(value['origin_country']),
      originalLanguage: _string(value['original_language']),
      spokenLanguages:
          _list(value['spoken_languages'], TmdbSpokenLanguage.fromJson),
      networks: _list(value['networks'], TmdbNetwork.fromJson),
      companies:
          _list(value['production_companies'], TmdbProductionCompany.fromJson),
      homepage: _string(value['homepage']),
      adult: value['adult'] == true,
      certification: isMovie
          ? _movieCertification(value['release_dates'], region)
          : _tvCertification(value['content_ratings'], region),
      videos: videos is Map<String, dynamic>
          ? _list(videos['results'], TmdbVideo.fromJson)
          : const <TmdbVideo>[],
      images: TmdbImages.fromJson(value['images']),
      cast: credits is Map<String, dynamic>
          ? _list(credits['cast'], TmdbCastMember.fromJson)
          : const <TmdbCastMember>[],
      recommendations: recommendations is Map<String, dynamic>
          ? _list(
              recommendations['results'],
              (Object? item) => TmdbTitle.fromJson(
                item,
                mediaType: isMovie ? 'movie' : 'tv',
              ),
            )
          : const <TmdbTitle>[],
      similar: similar is Map<String, dynamic>
          ? _list(
              similar['results'],
              (Object? item) => TmdbTitle.fromJson(
                item,
                mediaType: isMovie ? 'movie' : 'tv',
              ),
            )
          : const <TmdbTitle>[],
      collection: TmdbCollection.fromJson(value['belongs_to_collection']),
      seasons: _list(value['seasons'], TmdbSeasonSummary.fromJson),
      externalIds: TmdbExternalIds.fromJson(external),
      mediaType: isMovie ? 'movie' : 'tv',
    );
  }
}

String? _movieCertification(Object? value, String region) {
  if (value is! Map<String, dynamic>) return null;
  final List<Object?> results = _rawList(value['results']);
  String? fallback;
  for (final Object? item in results) {
    if (item is! Map<String, dynamic>) continue;
    final String code = (_string(item['iso_3166_1']) ?? '').toUpperCase();
    final String? rating = _firstReleaseCertification(item['release_dates']);
    if (rating == null || rating.isEmpty) continue;
    if (code == region.toUpperCase()) return rating;
    fallback ??= rating;
  }
  return fallback;
}

String? _firstReleaseCertification(Object? value) {
  if (value is! List) return null;
  String? fallback;
  for (final Object? item in value) {
    if (item is! Map<String, dynamic>) continue;
    final String rating = (_string(item['certification']) ?? '').trim();
    if (rating.isEmpty) continue;
    final int type = _int(item['type']) ?? 0;
    if (type == 3) return rating;
    fallback ??= rating;
  }
  return fallback;
}

String? _tvCertification(Object? value, String region) {
  if (value is! Map<String, dynamic>) return null;
  final List<Object?> results = _rawList(value['results']);
  String? fallback;
  for (final Object? item in results) {
    if (item is! Map<String, dynamic>) continue;
    final String code = (_string(item['iso_3166_1']) ?? '').toUpperCase();
    final String rating = (_string(item['rating']) ?? '').trim();
    if (rating.isEmpty) continue;
    if (code == region.toUpperCase()) return rating;
    fallback ??= rating;
  }
  return fallback;
}

String? _string(Object? value) => value is String ? value : null;
int? _int(Object? value) => value is num ? value.toInt() : null;
double? _double(Object? value) => value is num ? value.toDouble() : null;

List<Object?> _rawList(Object? value) =>
    value is List ? value.cast<Object?>() : const <Object?>[];

List<String> _strings(Object? value) {
  if (value is! List) return const <String>[];
  return <String>[
    for (final Object? item in value)
      if (item is String && item.trim().isNotEmpty) item
  ];
}

List<int> _ints(Object? value) {
  if (value is! List) return const <int>[];
  return <int>[
    for (final Object? item in value)
      if (item is num) item.toInt()
  ];
}

List<T> _list<T>(Object? value, T? Function(Object?) parse) {
  if (value is! List) return <T>[];
  final List<T> out = <T>[];
  for (final Object? item in value) {
    final T? parsed = parse(item);
    if (parsed != null) out.add(parsed);
  }
  return out;
}
