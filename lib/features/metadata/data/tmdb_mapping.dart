import '../../../core/content/content_type.dart';
import '../../../core/network/network_allowlist.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'tmdb_models.dart';

/// Batch A6 CR-73: TMDB → the app's lightweight [MediaTitle].
///
/// Details payloads carry `spoken_languages`; those are real audio evidence
/// and map into [MediaTitle.dubLanguages] (except the original language, which
/// stays in [MediaTitle.originalLanguage]). List payloads have no spoken list,
/// so list items rely on their original language plus source observations.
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
  final String origin = title.originCountries.isEmpty
      ? ''
      : tmdbCountryName(title.originCountries.first);
  final DateTime? released = DateTime.tryParse(date);
  final bool newRelease = released != null &&
      DateTime.now().difference(released).inDays >= 0 &&
      DateTime.now().difference(released).inDays <= 45;
  return MediaTitle(
    id: tmdbId(title.mediaType, title.id),
    title: title.title,
    alternativeTitles: <String>[
      if ((title.originalTitle ?? '').trim().isNotEmpty &&
          title.originalTitle!.trim().toLowerCase() !=
              title.title.trim().toLowerCase())
        title.originalTitle!.trim(),
    ],
    tagline: year == 0 ? kind : '$year · $kind',
    synopsis: title.overview ?? '',
    type: kind,
    year: year,
    rating: rating,
    genres: genres,
    artIndex: title.id.abs() % 12,
    episodes: episodeCount,
    status: tmdbStatusLabel(title.mediaType, title.status, isMovie: isMovie),
    audio: '',
    subtitles: '',
    source: 'Metadata provided by TMDB',
    adultRated: kidsMode ? false : title.adult,
    origin: origin,
    releaseDate: date,
    kind: kind,
    posterUrl:
        NetworkAllowlist.tmdbImage(title.posterPath, size: 'w500')?.toString(),
    bannerUrl: NetworkAllowlist.tmdbImage(title.backdropPath, size: 'w780')
        ?.toString(),
    providerAdult: title.adult,
    tags: const <String>[],
    durationMinutes: 0,
    originalLanguage: tmdbLanguageName(title.originalLanguage),
    newRelease: newRelease,
  );
}

/// A stable app id: `tmdb-movie-603` or `tmdb-tv-1399`.
String tmdbId(String mediaType, int id) =>
    'tmdb-${mediaType == 'tv' ? 'tv' : 'movie'}-$id';

/// CR-75: enrich the list payload with the full details payload. Only values
/// TMDB actually supplied replace the list values; the existing entry remains
/// the fallback so a sparse detail response never blanks the title page.
MediaTitle mapTmdbDetailsToMediaTitle(
  MediaTitle base,
  TmdbTitleDetails details,
) {
  final bool isMovie = details.isMovie;
  final String mediaType = details.mediaType ?? (isMovie ? 'movie' : 'tv');
  final String date = details.date;
  final DateTime? released = DateTime.tryParse(date);
  final int year = released?.year ?? base.year;
  final int votes = details.voteCount ?? 0;
  final String kind = isMovie ? 'Movie' : 'Series';
  final String status = tmdbStatusLabel(
    mediaType,
    details.status,
    isMovie: isMovie,
  );
  final List<String> genres = details.genres.isEmpty
      ? base.genres
      : <String>[for (final TmdbGenre genre in details.genres) genre.name];
  final String? poster =
      NetworkAllowlist.tmdbImage(details.posterPath, size: 'w500')?.toString();
  final String? backdrop = NetworkAllowlist.tmdbImage(
    details.backdropPath,
    size: 'original',
  )?.toString();
  final String language = tmdbLanguageName(details.originalLanguage);
  final String originalLanguage =
      language.isEmpty ? base.originalLanguage : language;
  final List<String> spoken = _tmdbAudioLanguages(
    details.spokenLanguages,
    originalLanguage: originalLanguage,
    originalCode: details.originalLanguage ?? '',
  );
  final bool newRelease = released != null &&
      DateTime.now().difference(released).inDays >= 0 &&
      DateTime.now().difference(released).inDays <= 45;

  return MediaTitle(
    id: base.id.isNotEmpty ? base.id : tmdbId(mediaType, details.id),
    title: details.title.isNotEmpty ? details.title : base.title,
    alternativeTitles: _tmdbAliases(
      base,
      details.originalTitle,
      details.title.isNotEmpty ? details.title : base.title,
    ),
    searchAliases: base.searchAliases,
    tagline: (details.tagline ?? '').trim().isNotEmpty
        ? details.tagline!
        : base.tagline,
    synopsis: (details.overview ?? '').trim().isNotEmpty
        ? details.overview!
        : base.synopsis,
    type: kind,
    year: year,
    // CR-73: zero votes is unrated, never a 0.0 score.
    rating: votes > 0 ? (details.voteAverage ?? 0) : 0,
    genres: genres,
    artIndex: base.artIndex,
    episodes: isMovie ? 1 : (details.numberOfEpisodes ?? base.episodes),
    status: status.isNotEmpty ? status : base.status,
    audio: '',
    subtitles: '',
    source: 'Metadata provided by TMDB',
    artAsset: base.artAsset,
    logoAsset: base.logoAsset,
    adultRated: details.adult,
    origin: details.originCountries.isEmpty
        ? base.origin
        : tmdbCountryName(details.originCountries.first),
    releaseDate: date.isNotEmpty ? date : base.releaseDate,
    dubLanguages: spoken,
    subtitleLanguages: const <String>[],
    translationLanguages: const <String>[],
    providerIds: base.providerIds,
    kind: kind,
    colour: base.colour,
    demographic: base.demographic,
    region: base.region,
    posterUrl: poster ?? base.posterUrl,
    bannerUrl: backdrop ?? base.bannerUrl,
    trailerId: details.officialTrailer?.key ?? base.trailerId,
    providerAdult: details.adult,
    tags: const <String>[],
    durationMinutes: isMovie
        ? (details.runtimeMinutes ?? base.durationMinutes)
        : (details.episodeRuntimeMinutes ?? base.durationMinutes),
    inCinemas: base.inCinemas,
    newRelease: newRelease,
    originalLanguage: originalLanguage,
  );
}

/// TMDB `spoken_languages` minus the title's original language. The display
/// name comes from the app's language table first so `hi` and `Hindi` match
/// the rest of the catalogue's spellings; the payload names are the fallback.
List<String> _tmdbAudioLanguages(
  List<TmdbSpokenLanguage> spoken, {
  required String originalLanguage,
  required String originalCode,
}) {
  final String original = originalLanguage.trim().toLowerCase();
  final String originalIso = originalCode.trim().toLowerCase();
  final Map<String, String> unique = <String, String>{};
  for (final TmdbSpokenLanguage item in spoken) {
    if (originalIso.isNotEmpty && item.code.trim().toLowerCase() == originalIso) {
      continue;
    }
    final String name = tmdbLanguageName(item.code).isNotEmpty
        ? tmdbLanguageName(item.code)
        : ((item.englishName ?? '').trim().isNotEmpty
            ? item.englishName!.trim()
            : item.name.trim());
    if (name.isEmpty) continue;
    final String key = name.toLowerCase();
    if (key == original) continue;
    unique.putIfAbsent(key, () => name);
  }
  return unique.values.toList(growable: false);
}

/// Keeps every known spelling of a TMDB title and adds the original-language
/// name when TMDB supplies one that differs from the displayed title.
List<String> _tmdbAliases(
  MediaTitle base,
  String? originalTitle,
  String displayTitle,
) {
  final List<String> aliases = base.alternativeTitles.toList();
  final String primary = displayTitle.trim().toLowerCase();
  final Set<String> seen = <String>{
    for (final String value in aliases) value.trim().toLowerCase(),
  };
  final String original = (originalTitle ?? '').trim();
  if (original.isNotEmpty &&
      original.toLowerCase() != primary &&
      seen.add(original.toLowerCase())) {
    aliases.add(original);
  }
  return aliases;
}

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
  if (value.startsWith('india · ')) return 'IN';
  switch (value) {
    case 'us':
    case 'united states':
    case 'usa':
    case 'hollywood and us':
      return 'US';
    case 'gb':
    case 'united kingdom':
    case 'uk':
      return 'GB';
    case 'in':
    case 'india':
      return 'IN';
    case 'jp':
    case 'japan':
    case 'japanese':
      return 'JP';
    case 'kr':
    case 'south korea':
    case 'korea':
    case 'korean':
      return 'KR';
    case 'cn':
    case 'china':
    case 'chinese':
      return 'CN';
    case 'fr':
    case 'france':
    case 'french':
      return 'FR';
    case 'de':
    case 'germany':
    case 'german':
      return 'DE';
    case 'es':
    case 'spain':
    case 'spanish':
      return 'ES';
    case 'it':
    case 'italy':
      return 'IT';
    case 'ca':
    case 'canada':
      return 'CA';
    case 'au':
    case 'australia':
      return 'AU';
    case 'nz':
    case 'new zealand':
      return 'NZ';
    case 'th':
    case 'thailand':
    case 'thai':
      return 'TH';
    case 'tr':
    case 'turkey':
    case 'turkish':
      return 'TR';
    case 'pk':
    case 'pakistan':
    case 'pakistani':
      return 'PK';
    case 'tw':
    case 'taiwan':
      return 'TW';
    case 'ph':
    case 'philippines':
      return 'PH';
    case 'id':
    case 'indonesia':
      return 'ID';
    default:
      return null;
  }
}

/// CR-74: original-language filter values shown by the sheet. Codes are the
/// ISO 639-1 values TMDB accepts; unknown values are dropped.
const List<String> kTmdbLanguageNames = <String>[
  'English',
  'Hindi',
  'Japanese',
  'Korean',
  'Chinese',
  'Spanish',
  'French',
  'German',
  'Tamil',
  'Telugu',
  'Malayalam',
  'Kannada',
  'Bengali',
  'Punjabi',
  'Thai',
  'Turkish',
  'Urdu',
  'Portuguese',
  'Italian',
];

String tmdbLanguageName(String? code) {
  if (code == null || code.trim().isEmpty) return '';
  switch (code.trim().toLowerCase()) {
    case 'en':
      return 'English';
    case 'hi':
      return 'Hindi';
    case 'ja':
      return 'Japanese';
    case 'ko':
      return 'Korean';
    case 'zh':
      return 'Chinese';
    case 'es':
      return 'Spanish';
    case 'fr':
      return 'French';
    case 'de':
      return 'German';
    case 'ta':
      return 'Tamil';
    case 'te':
      return 'Telugu';
    case 'ml':
      return 'Malayalam';
    case 'kn':
      return 'Kannada';
    case 'bn':
      return 'Bengali';
    case 'pa':
      return 'Punjabi';
    case 'th':
      return 'Thai';
    case 'tr':
      return 'Turkish';
    case 'ur':
      return 'Urdu';
    case 'pt':
      return 'Portuguese';
    case 'it':
      return 'Italian';
    case 'ar':
      return 'Arabic';
    case 'ru':
      return 'Russian';
    case 'id':
      return 'Indonesian';
    case 'vi':
      return 'Vietnamese';
    case 'tl':
      return 'Tagalog';
    case 'ms':
      return 'Malay';
    case 'nl':
      return 'Dutch';
    case 'sv':
      return 'Swedish';
    case 'da':
      return 'Danish';
    case 'no':
      return 'Norwegian';
    case 'nb':
      return 'Norwegian';
    case 'nn':
      return 'Norwegian';
    case 'fi':
      return 'Finnish';
    case 'pl':
      return 'Polish';
    case 'cs':
      return 'Czech';
    case 'sk':
      return 'Slovak';
    case 'hu':
      return 'Hungarian';
    case 'ro':
      return 'Romanian';
    case 'el':
      return 'Greek';
    case 'he':
      return 'Hebrew';
    case 'fa':
      return 'Persian';
    case 'uk':
      return 'Ukrainian';
    case 'sr':
      return 'Serbian';
    case 'hr':
      return 'Croatian';
    case 'sl':
      return 'Slovenian';
    case 'bg':
      return 'Bulgarian';
    case 'lt':
      return 'Lithuanian';
    case 'lv':
      return 'Latvian';
    case 'et':
      return 'Estonian';
    case 'ca':
      return 'Catalan';
    case 'is':
      return 'Icelandic';
    case 'sq':
      return 'Albanian';
    case 'mk':
      return 'Macedonian';
    case 'bs':
      return 'Bosnian';
    case 'af':
      return 'Afrikaans';
    case 'sw':
      return 'Swahili';
    case 'ne':
      return 'Nepali';
    case 'si':
      return 'Sinhala';
    case 'mr':
      return 'Marathi';
    case 'gu':
      return 'Gujarati';
    case 'or':
      return 'Odia';
    case 'as':
      return 'Assamese';
    case 'sd':
      return 'Sindhi';
    case 'my':
      return 'Burmese';
    case 'km':
      return 'Khmer';
    case 'lo':
      return 'Lao';
    case 'mn':
      return 'Mongolian';
    case 'kk':
      return 'Kazakh';
    case 'uz':
      return 'Uzbek';
    case 'az':
      return 'Azerbaijani';
    case 'ka':
      return 'Georgian';
    case 'hy':
      return 'Armenian';
    case 'mt':
      return 'Maltese';
    case 'ga':
      return 'Irish';
    case 'cy':
      return 'Welsh';
    case 'yi':
      return 'Yiddish';
    case 'ku':
      return 'Kurdish';
    case 'ps':
      return 'Pashto';
    case 'so':
      return 'Somali';
    case 'ha':
      return 'Hausa';
    case 'yo':
      return 'Yoruba';
    case 'ig':
      return 'Igbo';
    case 'zu':
      return 'Zulu';
    case 'jv':
      return 'Javanese';
    case 'su':
      return 'Sundanese';
    case 'eo':
      return 'Esperanto';
    default:
      // Unknown codes never become a fake uppercase badge such as `SV`.
      return '';
  }
}

String? tmdbLanguageCode(String name) {
  switch (name.trim().toLowerCase()) {
    case 'en':
    case 'english':
      return 'en';
    case 'hi':
    case 'hindi':
      return 'hi';
    case 'ja':
    case 'japanese':
      return 'ja';
    case 'ko':
    case 'korean':
      return 'ko';
    case 'zh':
    case 'chinese':
      return 'zh';
    case 'es':
    case 'spanish':
      return 'es';
    case 'fr':
    case 'french':
      return 'fr';
    case 'de':
    case 'german':
      return 'de';
    case 'ta':
    case 'tamil':
      return 'ta';
    case 'te':
    case 'telugu':
      return 'te';
    case 'ml':
    case 'malayalam':
      return 'ml';
    case 'kn':
    case 'kannada':
      return 'kn';
    case 'bn':
    case 'bengali':
      return 'bn';
    case 'pa':
    case 'punjabi':
      return 'pa';
    case 'th':
    case 'thai':
      return 'th';
    case 'tr':
    case 'turkish':
      return 'tr';
    case 'ur':
    case 'urdu':
      return 'ur';
    case 'pt':
    case 'portuguese':
      return 'pt';
    case 'it':
    case 'italian':
      return 'it';
    case 'uk':
    case 'ukrainian':
      return 'uk';
    case 'ru':
    case 'russian':
      return 'ru';
    case 'ar':
    case 'arabic':
      return 'ar';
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
    cast: <AniListCharacter>[
      for (final TmdbCastMember member in details.cast)
        AniListCharacter(
          id: member.id,
          name: member.name,
          image: NetworkAllowlist.tmdbImage(
            member.profilePath,
            size: 'w185',
          )?.toString(),
          role: 'MAIN',
          characterName: member.character,
        ),
    ],
    tmdb: details,
    externalLinks: media.externalLinks,
  );
}

/// The content type of a TMDB title is always Movies & Series. This helper
/// exists so mapping call sites do not hard-code the enum.
ContentType get tmdbContentType => ContentType.movieTv;
