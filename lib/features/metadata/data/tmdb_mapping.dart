import '../../../core/content/content_type.dart';
import '../../../core/network/network_allowlist.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'tmdb_models.dart';

/// Batch A6 CR-73: TMDB → the app's lightweight [MediaTitle].
///
/// TMDB has no dub/subtitle availability data, so TMDB titles carry empty
/// audio/subtitle fields and never show a DUB, SUB or language badge. The
/// original language is exposed only in Details through [TmdbTitleDetails].
MediaTitle mapTmdbTitle(
  TmdbTitle title, {
  Map<int, String> genreNames = const <int, String>{},
  bool kidsMode = false,
}) {
  final bool isMovie = title.isMovie;
  final String date = title.releaseDate ?? '';
  final int year = DateTime.tryParse(date)?.year ?? 0;
  final int episodeCount = isMovie ? 1 : 0;
  // CR-73: no votes means no rating badge and no rating sort value.
  final int votes = title.voteCount ?? 0;
  final double rating = votes > 0 ? (title.voteAverage ?? 0) : 0;
  final List<String> genres = <String>[
    for (final int id in title.genreIds)
      if ((genreNames[id] ?? '').isNotEmpty) genreNames[id]!,
  ];
  final String kind = isMovie ? 'Movie' : 'Series';
  return MediaTitle(
    id: tmdbId(title.mediaType, title.id),
    title: title.title,
    tagline: year == 0 ? kind : '$year · $kind',
    synopsis: title.overview ?? '',
    type: kind,
    year: year,
    rating: rating,
    genres: genres,
    artIndex: title.id.abs() % 12,
    episodes: episodeCount,
    status: '',
    audio: '',
    subtitles: '',
    source: 'Metadata provided by TMDB',
    adultRated: kidsMode ? false : title.adult,
    origin: '',
    releaseDate: date,
    kind: kind,
    posterUrl:
        NetworkAllowlist.tmdbImage(title.posterPath, size: 'w500')?.toString(),
    bannerUrl: NetworkAllowlist.tmdbImage(title.backdropPath, size: 'w780')
        ?.toString(),
    providerAdult: title.adult,
    tags: const <String>[],
    durationMinutes: 0,
  );
}

/// A stable app id: `tmdb-movie-603` or `tmdb-tv-1399`.
String tmdbId(String mediaType, int id) =>
    'tmdb-${mediaType == 'tv' ? 'tv' : 'movie'}-$id';

/// Parses the prefixed id back to the API shape. Null for any other id.
({String mediaType, int id})? parseTmdbId(String value) {
  final RegExpMatch? match =
      RegExp(r'^tmdb-(movie|tv)-(\d+)$').firstMatch(value);
  if (match == null) return null;
  final int? id = int.tryParse(match.group(2)!);
  if (id == null || id <= 0) return null;
  return (mediaType: match.group(1)!, id: id);
}

/// CR-73: status labels shared by rails and filters. Unknown statuses stay
/// empty instead of guessing.
String tmdbStatusLabel(
  String mediaType,
  String? status, {
  required bool isMovie,
}) {
  final String value = (status ?? '').toLowerCase();
  if (isMovie) {
    switch (value) {
      case 'released':
      case 'ended':
        return 'Completed';
      case 'post production':
      case 'in production':
      case 'planned':
      case 'rumored':
        return 'Upcoming';
      case 'canceled':
      case 'cancelled':
        return 'Cancelled';
      default:
        return '';
    }
  }
  switch (value) {
    case 'returning series':
      return 'Airing';
    case 'ended':
      return 'Completed';
    case 'in production':
    case 'planned':
    case 'pilot':
      return 'Upcoming';
    case 'canceled':
    case 'cancelled':
      return 'Cancelled';
    default:
      return '';
  }
}

/// D-TOK-78: conservative Kids Mode gate. Unknown certification is hidden.
const Set<String> kTmdbKidCertifications = <String>{
  'G',
  'PG',
  'TV-Y',
  'TV-Y7',
  'TV-G',
  'TV-PG',
  'U',
  '7',
  '7+',
  '12',
  '12A',
};

const Set<String> kTmdbKidExcludedGenres = <String>{
  'horror',
  'thriller',
  'crime',
  'war',
};

bool isTmdbKidSafe({
  required bool adult,
  String? certification,
  Iterable<String> genres = const <String>[],
}) {
  if (adult) return false;
  final String cert = (certification ?? '').trim().toUpperCase();
  if (cert.isEmpty || !kTmdbKidCertifications.contains(cert)) return false;
  for (final String genre in genres) {
    if (kTmdbKidExcludedGenres.contains(genre.trim().toLowerCase())) {
      return false;
    }
  }
  return true;
}

/// CR-73: mapping used by the existing detail widgets until M3 adds the
/// TMDB-specific sections. All fields come from TMDB; nothing is invented.
AniListMedia mapTmdbDetailsToAniListMedia(TmdbTitleDetails details) {
  final String date = details.date;
  final DateTime? parsed = DateTime.tryParse(date);
  final TmdbVideo? trailer = details.officialTrailer;
  return AniListMedia(
    id: details.id,
    title: AniListTitleNames(
      english: details.title,
      romaji: details.originalTitle,
    ),
    description: details.overview ?? '',
    coverImage: _cover(details.posterPath),
    bannerImage: NetworkAllowlist.tmdbImage(
      details.backdropPath,
      size: 'w780',
    )?.toString(),
    type: details.isMovie ? 'MOVIE' : 'TV',
    format: details.isMovie ? 'Movie' : 'TV',
    status: _aniListStatus(details),
    seasonYear: parsed?.year,
    startDate: parsed == null
        ? null
        : AniListDate(year: parsed.year, month: parsed.month, day: parsed.day),
    episodes: details.isMovie ? 1 : details.numberOfEpisodes,
    duration: details.runtimeMinutes ?? details.episodeRuntimeMinutes,
    countryOfOrigin:
        details.originCountries.isEmpty ? null : details.originCountries.first,
    averageScore: (details.voteCount ?? 0) > 0 && details.voteAverage != null
        ? (details.voteAverage! * 10).round()
        : null,
    genres: <String>[for (final TmdbGenre genre in details.genres) genre.name],
    studios: <AniListStudio>[
      for (final TmdbProductionCompany company in details.companies)
        AniListStudio(id: company.id, name: company.name),
    ],
    trailer: trailer == null
        ? null
        : AniListTrailer(id: trailer.key, site: trailer.site),
    isAdult: details.adult,
    siteUrl: details.homepage,
  );
}

AniListImage? _cover(String? posterPath) {
  final String? large =
      NetworkAllowlist.tmdbImage(posterPath, size: 'w500')?.toString();
  final String? medium =
      NetworkAllowlist.tmdbImage(posterPath, size: 'w342')?.toString();
  if (large == null) return null;
  return AniListImage(large: large, medium: medium);
}

String? _aniListStatus(TmdbTitleDetails details) {
  final String label = tmdbStatusLabel(
    details.isMovie ? 'movie' : 'tv',
    details.status,
    isMovie: details.isMovie,
  );
  switch (label) {
    case 'Airing':
      return 'RELEASING';
    case 'Completed':
      return 'FINISHED';
    case 'Upcoming':
      return 'NOT_YET_RELEASED';
    case 'Cancelled':
      return 'CANCELLED';
    default:
      return null;
  }
}

/// ISO country code → display name for the shared origin row.
String tmdbCountryName(String? code) {
  if (code == null || code.isEmpty) return '';
  switch (code.toUpperCase()) {
    case 'US':
      return 'United States';
    case 'GB':
      return 'United Kingdom';
    case 'IN':
      return 'India';
    case 'JP':
      return 'Japan';
    case 'KR':
      return 'South Korea';
    case 'CN':
      return 'China';
    case 'FR':
      return 'France';
    case 'DE':
      return 'Germany';
    case 'ES':
      return 'Spain';
    case 'IT':
      return 'Italy';
    case 'CA':
      return 'Canada';
    case 'AU':
      return 'Australia';
    case 'TH':
      return 'Thailand';
    case 'TR':
      return 'Turkey';
    case 'PK':
      return 'Pakistan';
    case 'TW':
      return 'Taiwan';
    case 'PH':
      return 'Philippines';
    case 'ID':
      return 'Indonesia';
    default:
      return code.toUpperCase();
  }
}

/// Display name → ISO country code for filters. Null when unknown so the
/// filter is dropped instead of sending a guessed value.
String? tmdbCountryCode(String name) {
  final String value = name.trim().toLowerCase();
  switch (value) {
    case 'united states':
    case 'usa':
      return 'US';
    case 'united kingdom':
    case 'uk':
      return 'GB';
    case 'india':
      return 'IN';
    case 'japan':
      return 'JP';
    case 'south korea':
    case 'korea':
      return 'KR';
    case 'china':
      return 'CN';
    case 'france':
      return 'FR';
    case 'germany':
      return 'DE';
    case 'spain':
      return 'ES';
    case 'italy':
      return 'IT';
    case 'canada':
      return 'CA';
    case 'australia':
      return 'AU';
    case 'thailand':
      return 'TH';
    case 'turkey':
      return 'TR';
    case 'pakistan':
      return 'PK';
    case 'taiwan':
      return 'TW';
    case 'philippines':
      return 'PH';
    case 'indonesia':
      return 'ID';
    default:
      return null;
  }
}

/// CR-73: build the existing bundle shape plus the typed TMDB payload that
/// M3 renders. AniList-only sections stay empty rather than being faked.
TitleMetadataBundle tmdbBundle(TmdbTitleDetails details) {
  final AniListMedia media = mapTmdbDetailsToAniListMedia(details);
  return TitleMetadataBundle(
    media: media,
    tmdb: details,
    externalLinks: media.externalLinks,
  );
}

/// The content type of a TMDB title is always Movies & Series. This helper
/// exists so mapping call sites do not hard-code the enum.
ContentType get tmdbContentType => ContentType.movieTv;
