import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';

/// CR-51: relations and recommendations carry their own media type. Format
/// NOVEL wins because AniList reports novels as MANGA with format NOVEL.
ContentType contentTypeForAniListMedia(AniListMedia media) {
  final String format = (media.format ?? '').toUpperCase();
  if (format == 'NOVEL') return ContentType.novel;
  if ((media.type ?? '').toUpperCase() == 'MANGA' ||
      format == 'MANGA' ||
      format == 'ONE_SHOT') {
    return ContentType.manga;
  }
  return ContentType.anime;
}

/// Maps AniList media to the app's lightweight [MediaTitle]. Missing data is
/// hidden, never invented: no fake dub/subtitle languages, no fake facets.
MediaTitle mapAniListMedia(
  AniListMedia media, {
  required ContentType contentType,
  bool kidsMode = false,
}) {
  final ContentType effective = contentType;
  final String country = _countryName(media.countryOfOrigin);
  final String kind = kindForCountry(effective, country);
  final String format = formatFor(media.format, effective);
  final List<String> tags = <String>[
    for (final AniListTag tag in media.tags)
      if (!tag.isMediaSpoiler && !tag.isGeneralSpoiler) tag.name,
  ];
  final int count =
      effective.isReading ? (media.chapters ?? 0) : (media.episodes ?? 0);
  final AniListTrailer? trailer = media.trailer;
  return MediaTitle(
    id: 'anilist-${media.id}',
    title: media.preferredTitle,
    alternativeTitles: _anilistAliases(media),
    searchAliases: _anilistSearchAliases(media),
    tagline: _tagline(media, kind),
    synopsis: media.description ?? '',
    type: format,
    year: media.seasonYear ?? media.startDate?.year ?? 0,
    rating: (media.averageScore ?? 0) / 10,
    genres: media.genres,
    artIndex: media.id.abs() % 12,
    episodes: count,
    status: statusFor(media.status, effective),
    audio: '',
    subtitles: '',
    source: 'Metadata provided by AniList',
    adultRated: kidsMode ? false : isMatureMedia(media),
    origin: country,
    releaseDate: media.startDate?.iso ?? '',
    kind: kind,
    colour: effective == ContentType.manga ? _colour(media) : '',
    demographic: effective == ContentType.manga ? _demographic(media.tags) : '',
    posterUrl: media.coverImage?.best,
    bannerUrl: media.bannerImage,
    trailerId: trailer != null && trailer.isYoutube ? trailer.id : null,
    providerAdult: isMatureMedia(media),
    tags: tags,
    durationMinutes: media.duration ?? 0,
  );
}

/// The same-work title spellings AniList knows for [media], primary title
/// excluded. Sources such as MovieBox index some anime by romaji while AniList
/// shows the English title, so exact matching may use all of these.
List<String> _anilistAliases(AniListMedia media) {
  final String primary = media.preferredTitle.trim().toLowerCase();
  final List<String> values = <String>[
    if (media.title.romaji != null) media.title.romaji!,
    if (media.title.english != null) media.title.english!,
    if (media.title.native != null) media.title.native!,
  ];
  final List<String> aliases = <String>[];
  final Set<String> seen = <String>{};
  for (final String value in values) {
    final String trimmed = value.trim();
    final String key = trimmed.toLowerCase();
    if (trimmed.isEmpty || key == primary || !seen.add(key)) continue;
    aliases.add(trimmed);
    if (aliases.length == 8) break;
  }
  return aliases;
}

/// AniList synonyms are user-maintained and sometimes name a *different* work
/// (`Petit Clover Advance` lists `Black Clover`). Keep them as extra search
/// queries only; they are never accepted as exact-title proof.
List<String> _anilistSearchAliases(AniListMedia media) {
  final String primary = media.preferredTitle.trim().toLowerCase();
  final Set<String> known = <String>{
    primary,
    for (final String value in _anilistAliases(media))
      value.trim().toLowerCase(),
  };
  final List<String> aliases = <String>[];
  final Set<String> seen = <String>{};
  for (final String value in media.synonyms) {
    final String trimmed = value.trim();
    final String key = trimmed.toLowerCase();
    if (trimmed.isEmpty || known.contains(key) || !seen.add(key)) continue;
    aliases.add(trimmed);
    if (aliases.length == 8) break;
  }
  return aliases;
}

String kindForCountry(ContentType type, String country) {
  switch (type) {
    case ContentType.anime:
      switch (country) {
        case 'Japan':
          return 'Anime (Japan)';
        case 'China':
          return 'Donghua (China)';
        case 'South Korea':
          return 'Korean animation';
        default:
          return _isWestern(country) ? 'Western animation' : 'Other animation';
      }
    case ContentType.manga:
      switch (country) {
        case 'Japan':
          return 'Manga';
        case 'South Korea':
          return 'Manhwa';
        case 'China':
          return 'Manhua';
        default:
          return 'Comics';
      }
    case ContentType.novel:
      switch (country) {
        case 'Japan':
          return 'Light novel';
        case 'China':
          return 'Chinese web novel';
        case 'South Korea':
          return 'Korean novel';
        default:
          return 'Novel';
      }
    case ContentType.movieTv:
      return 'Movie';
  }
}

String formatFor(String? format, ContentType type) {
  if (type == ContentType.anime) {
    switch (format) {
      case 'TV':
        return 'TV';
      case 'TV_SHORT':
        return 'TV Short';
      case 'MOVIE':
        return 'Movie';
      case 'SPECIAL':
        return 'Special';
      case 'OVA':
        return 'OVA';
      case 'ONA':
        return 'ONA';
      default:
        return 'TV';
    }
  }
  if (type == ContentType.manga) {
    if (format == 'ONE_SHOT') return 'One-shot';
    return 'Manga';
  }
  return 'Novel';
}

String statusFor(String? status, ContentType type) {
  switch (status) {
    case 'RELEASING':
      return type == ContentType.anime ? 'Airing' : 'Ongoing';
    case 'FINISHED':
      return 'Completed';
    case 'NOT_YET_RELEASED':
      return 'Upcoming';
    case 'CANCELLED':
      return 'Cancelled';
    case 'HIATUS':
      return 'Hiatus';
    default:
      return '';
  }
}

String _countryName(String? code) {
  switch (code) {
    case 'JP':
      return 'Japan';
    case 'CN':
      return 'China';
    case 'KR':
      return 'South Korea';
    case 'TW':
      return 'Taiwan';
    case 'US':
      return 'United States';
    case 'CA':
      return 'Canada';
    case 'GB':
      return 'United Kingdom';
    case 'FR':
      return 'France';
    case 'DE':
      return 'Germany';
    case 'ES':
      return 'Spain';
    case 'IT':
      return 'Italy';
    case 'IN':
      return 'India';
    case 'TH':
      return 'Thailand';
    case 'PH':
      return 'Philippines';
    case 'ID':
      return 'Indonesia';
    default:
      return code == null || code.isEmpty ? 'Other' : code;
  }
}

bool _isWestern(String country) => const <String>{
      'United States',
      'Canada',
      'United Kingdom',
      'France',
      'Germany',
      'Spain',
      'Italy',
      'Australia',
      'New Zealand',
      'Ireland',
    }.contains(country);

String _tagline(AniListMedia media, String kind) {
  if (media.season != null && media.seasonYear != null) {
    final String season =
        media.season![0] + media.season!.substring(1).toLowerCase();
    return '$season ${media.seasonYear} · $kind';
  }
  if (media.startDate?.year != null) {
    return '${media.startDate!.year} · $kind';
  }
  return kind;
}

String _colour(AniListMedia media) {
  final List<String> tags = media.tags.map((AniListTag t) => t.name).toList();
  if (tags.any((String t) => t == 'Full Colour' || t == 'Full Color')) {
    return 'Full colour';
  }
  if (tags.contains('Black and White')) return 'Black and white';
  return '';
}

String _demographic(List<AniListTag> tags) {
  for (final AniListTag tag in tags) {
    switch (tag.name) {
      case 'Shounen':
        return 'Shounen';
      case 'Shoujo':
        return 'Shoujo';
      case 'Seinen':
        return 'Seinen';
      case 'Josei':
        return 'Josei';
      case 'Kids':
        return 'Kids';
    }
  }
  return '';
}
