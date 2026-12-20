import 'dart:convert';

import '../../home/models/home_models.dart';
import 'tmdb_models.dart';

/// Typed subset of the AniList `Media` object used by MOVEXA. Unknown or
/// missing fields stay null; the mapper hides them rather than inventing data.
class AniListDate {
  const AniListDate({this.year, this.month, this.day});

  final int? year;
  final int? month;
  final int? day;

  String get iso {
    if (year == null) return '';
    final String m = (month ?? 1).toString().padLeft(2, '0');
    final String d = (day ?? 1).toString().padLeft(2, '0');
    return '$year-$m-$d';
  }

  String get label {
    if (year == null) return '';
    if (month == null) return '$year';
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[(month! - 1).clamp(0, 11)]} $year';
  }

  static AniListDate? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return AniListDate(
      year: _int(value['year']),
      month: _int(value['month']),
      day: _int(value['day']),
    );
  }
}

class AniListTitleNames {
  const AniListTitleNames({
    this.romaji,
    this.english,
    this.native,
    this.full,
  });

  final String? romaji;
  final String? english;
  final String? native;

  /// Character and staff names arrive as `name { full }` from AniList; media
  /// titles use romaji/english/native. Keeping both shapes in one type avoids
  /// dropping live cast rows.
  final String? full;

  String get preferred => english ?? romaji ?? full ?? native ?? '';

  static AniListTitleNames fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const AniListTitleNames();
    return AniListTitleNames(
      romaji: _string(value['romaji']),
      english: _string(value['english']),
      native: _string(value['native']),
      full: _string(value['full']),
    );
  }
}

class AniListImage {
  const AniListImage({this.large, this.medium, this.color});

  final String? large;
  final String? medium;
  final String? color;

  String? get best => large ?? medium;

  static AniListImage? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return AniListImage(
      large: _string(value['extraLarge']) ?? _string(value['large']),
      medium: _string(value['medium']),
      color: _string(value['color']),
    );
  }
}

class AniListTrailer {
  const AniListTrailer({this.id, this.site, this.thumbnail});

  final String? id;
  final String? site;
  final String? thumbnail;

  bool get isYoutube =>
      id != null && id!.isNotEmpty && (site ?? '').toLowerCase() == 'youtube';

  static AniListTrailer? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return AniListTrailer(
      id: _string(value['id']),
      site: _string(value['site']),
      thumbnail: _string(value['thumbnail']),
    );
  }
}

class AniListTag {
  const AniListTag({
    required this.name,
    this.rank = 0,
    this.isMediaSpoiler = false,
    this.isGeneralSpoiler = false,
    this.category,
  });

  final String name;
  final int rank;
  final bool isMediaSpoiler;
  final bool isGeneralSpoiler;
  final String? category;

  static AniListTag fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const AniListTag(name: '');
    return AniListTag(
      name: _string(value['name']) ?? '',
      rank: _int(value['rank']) ?? 0,
      isMediaSpoiler: value['isMediaSpoiler'] == true,
      isGeneralSpoiler: value['isGeneralSpoiler'] == true,
      category: _string(value['category']),
    );
  }
}

class AniListStudio {
  const AniListStudio({required this.id, required this.name});

  final int id;
  final String name;

  static AniListStudio fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      return const AniListStudio(id: 0, name: '');
    }
    return AniListStudio(
      id: _int(value['id']) ?? 0,
      name: _string(value['name']) ?? '',
    );
  }
}

class AniListStreamingEpisode {
  const AniListStreamingEpisode({
    this.title,
    this.thumbnail,
    this.url,
    this.site,
  });

  final String? title;
  final String? thumbnail;
  final String? url;
  final String? site;

  static AniListStreamingEpisode? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String? title = _string(value['title']);
    if (title == null || title.isEmpty) return null;
    return AniListStreamingEpisode(
      title: title,
      thumbnail: _string(value['thumbnail']),
      url: _string(value['url']),
      site: _string(value['site']),
    );
  }
}

class AniListExternalLink {
  const AniListExternalLink({
    required this.url,
    this.site,
    this.type,
    this.id,
  });

  final String url;
  final String? site;
  final String? type;
  final int? id;

  static AniListExternalLink? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final String? url = _string(value['url']);
    if (url == null || url.isEmpty) return null;
    return AniListExternalLink(
      url: url,
      site: _string(value['site']),
      type: _string(value['type']),
      id: _int(value['id']),
    );
  }
}

class AniListRelation {
  const AniListRelation({
    required this.relationType,
    required this.media,
  });

  final String relationType;
  final AniListMedia media;
}

class AniListCharacter {
  const AniListCharacter({
    required this.id,
    required this.name,
    this.image,
    this.role = 'SUPPORTING',
    this.voiceActors = const <AniListVoiceActor>[],
    this.characterName,
  });

  final int id;
  final String name;
  final String? image;
  final String role;
  final List<AniListVoiceActor> voiceActors;

  /// CR-75: TMDB credits name the played character. AniList has no equivalent,
  /// so this stays null there and the UI keeps the role label.
  final String? characterName;
}

class AniListVoiceActor {
  const AniListVoiceActor({
    required this.id,
    required this.name,
    this.image,
    this.language,
  });

  final int id;
  final String name;
  final String? image;
  final String? language;
}

class AniListStaff {
  const AniListStaff({
    required this.id,
    required this.name,
    this.image,
    this.role,
  });

  final int id;
  final String name;
  final String? image;
  final String? role;
}

class AniListNextAiring {
  const AniListNextAiring({
    required this.episode,
    required this.airingAt,
    required this.timeUntilAiring,
  });

  final int episode;
  final int airingAt;
  final int timeUntilAiring;
}

class AniListMedia {
  const AniListMedia({
    required this.id,
    required this.title,
    this.description,
    this.coverImage,
    this.bannerImage,
    this.type,
    this.format,
    this.status,
    this.season,
    this.seasonYear,
    this.startDate,
    this.endDate,
    this.episodes,
    this.chapters,
    this.volumes,
    this.duration,
    this.countryOfOrigin,
    this.source,
    this.averageScore,
    this.popularity,
    this.favourites,
    this.rank,
    this.genres = const <String>[],
    this.tags = const <AniListTag>[],
    this.studios = const <AniListStudio>[],
    this.trailer,
    this.externalLinks = const <AniListExternalLink>[],
    this.synonyms = const <String>[],
    this.nextAiringEpisode,
    this.streamingEpisodes = const <AniListStreamingEpisode>[],
    this.relations = const <AniListRelation>[],
    this.recommendations = const <AniListMedia>[],
    this.characters = const <AniListCharacter>[],
    this.staff = const <AniListStaff>[],
    this.isAdult = false,
    this.siteUrl,
  });

  final int id;
  final AniListTitleNames title;
  final String? description;
  final AniListImage? coverImage;
  final String? bannerImage;

  /// AniList `type` (ANIME, MANGA) plus the format. Relations use both to pick
  /// the app content type without guessing from the title.
  final String? type;
  final String? format;
  final String? status;
  final String? season;
  final int? seasonYear;
  final AniListDate? startDate;
  final AniListDate? endDate;
  final int? episodes;
  final int? chapters;
  final int? volumes;
  final int? duration;
  final String? countryOfOrigin;
  final String? source;
  final int? averageScore;
  final int? popularity;
  final int? favourites;
  final int? rank;
  final List<String> genres;
  final List<AniListTag> tags;
  final List<AniListStudio> studios;
  final AniListTrailer? trailer;
  final List<AniListExternalLink> externalLinks;
  final List<String> synonyms;
  final AniListNextAiring? nextAiringEpisode;
  final List<AniListStreamingEpisode> streamingEpisodes;
  final List<AniListRelation> relations;
  final List<AniListMedia> recommendations;
  final List<AniListCharacter> characters;
  final List<AniListStaff> staff;
  final bool isAdult;
  final String? siteUrl;

  String get preferredTitle => title.preferred;

  static AniListMedia fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a media object');
    }
    final Map<String, dynamic>? cover =
        value['coverImage'] is Map<String, dynamic>
            ? value['coverImage'] as Map<String, dynamic>
            : null;
    return AniListMedia(
      id: _int(value['id']) ?? 0,
      title: AniListTitleNames.fromJson(value['title']),
      description: _stripHtml(_string(value['description'])),
      coverImage: AniListImage.fromJson(cover),
      bannerImage: _string(value['bannerImage']),
      type: _string(value['type']),
      format: _string(value['format']),
      status: _string(value['status']),
      season: _string(value['season']),
      seasonYear: _int(value['seasonYear']),
      startDate: AniListDate.fromJson(value['startDate']),
      endDate: AniListDate.fromJson(value['endDate']),
      episodes: _int(value['episodes']),
      chapters: _int(value['chapters']),
      volumes: _int(value['volumes']),
      duration: _int(value['duration']),
      countryOfOrigin: _string(value['countryOfOrigin']),
      source: _string(value['source']),
      averageScore: _int(value['averageScore']),
      popularity: _int(value['popularity']),
      favourites: _int(value['favourites']),
      rank: _bestRank(value['rankings']),
      genres: _strings(value['genres']),
      tags: _list(value['tags'], AniListTag.fromJson),
      studios: _studioNodes(value['studios']),
      trailer: AniListTrailer.fromJson(value['trailer']),
      externalLinks:
          _list(value['externalLinks'], AniListExternalLink.fromJson),
      synonyms: _strings(value['synonyms']),
      nextAiringEpisode: _nextAiring(value['nextAiringEpisode']),
      streamingEpisodes:
          _list(value['streamingEpisodes'], AniListStreamingEpisode.fromJson),
      relations: _relations(value['relations']),
      recommendations: _recommendations(value['recommendations']),
      characters: _characters(value['characters']),
      staff: _staff(value['staff']),
      isAdult: value['isAdult'] == true,
      siteUrl: _string(value['siteUrl']),
    );
  }
}

/// Extra detail data that does not belong in the lightweight [MediaTitle].
class TitleMetadataBundle {
  const TitleMetadataBundle({
    required this.media,
    this.cast = const <AniListCharacter>[],
    this.staff = const <AniListStaff>[],
    this.relations = const <AniListRelation>[],
    this.recommendations = const <AniListMedia>[],
    this.streamingEpisodes = const <AniListStreamingEpisode>[],
    this.externalLinks = const <AniListExternalLink>[],
    this.tmdb,
  });

  final AniListMedia media;
  final List<AniListCharacter> cast;
  final List<AniListStaff> staff;
  final List<AniListRelation> relations;
  final List<AniListMedia> recommendations;
  final List<AniListStreamingEpisode> streamingEpisodes;
  final List<AniListExternalLink> externalLinks;

  /// Batch A6 CR-73: full typed TMDB details when the provider is TMDB.
  /// Null for every AniList and local title.
  final TmdbTitleDetails? tmdb;

  bool get isTmdb => tmdb != null;
}

/// One upcoming AniList airing slot. [media] is the same [MediaTitle] the Home
/// rails use, so Schedule can open the normal detail page without a second
/// mapping path. Times are stored as AniList's UTC epoch seconds and exposed as
/// local [airTime] for the device timezone.
class AiringScheduleSlot {
  const AiringScheduleSlot({
    required this.airingAt,
    required this.episode,
    required this.media,
  });

  final int airingAt;
  final int episode;
  final MediaTitle media;

  DateTime get airTime =>
      DateTime.fromMillisecondsSinceEpoch(airingAt * 1000, isUtc: true)
          .toLocal();

  bool get isAdult => media.adultRated;
}

const Set<String> kMatureTagNames = <String>{
  'Hentai',
  'Ecchi',
  'Sexual Content',
  'Nudity',
  'Gore',
  'Borderline Hentai',
  'Mature',
};

bool isMatureMedia(AniListMedia media) {
  if (media.isAdult) return true;
  if (media.genres.any(
    (String g) => g.toLowerCase() == 'hentai' || g.toLowerCase() == 'ecchi',
  )) {
    return true;
  }
  return media.tags.any(
    (AniListTag tag) => kMatureTagNames.contains(tag.name),
  );
}

String _stripHtml(String? value) {
  if (value == null || value.isEmpty) return '';
  return value
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}

String? _string(Object? value) => value is String ? value : null;
int? _int(Object? value) => value is num ? value.toInt() : null;

/// AniList exposes a list of rankings (rated/popular, all-time/season). The UI
/// has one rank row, so use the best (lowest) numeric rank. Ties keep the order
/// AniList returned; a missing list keeps the row hidden.
int? _bestRank(Object? value) {
  if (value is! List<Object?>) return null;
  int? best;
  for (final Object? entry in value) {
    if (entry is! Map<String, dynamic>) continue;
    final int? rank = _int(entry['rank']);
    if (rank == null || rank <= 0) continue;
    if (best == null || rank < best) best = rank;
  }
  return best;
}

List<String> _strings(Object? value) {
  if (value is! List) return const <String>[];
  return <String>[
    for (final Object? item in value)
      if (item is String) item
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

List<AniListStudio> _studioNodes(Object? value) {
  if (value is! Map<String, dynamic>) return const <AniListStudio>[];
  final Object? nodes = value['nodes'];
  if (nodes is! List) return const <AniListStudio>[];
  return <AniListStudio>[
    for (final Object? node in nodes)
      if (AniListStudio.fromJson(node).name.isNotEmpty)
        AniListStudio.fromJson(node),
  ];
}

AniListNextAiring? _nextAiring(Object? value) {
  if (value is! Map<String, dynamic>) return null;
  final int? episode = _int(value['episode']);
  final int? airingAt = _int(value['airingAt']);
  if (episode == null || airingAt == null) return null;
  return AniListNextAiring(
    episode: episode,
    airingAt: airingAt,
    timeUntilAiring: _int(value['timeUntilAiring']) ?? 0,
  );
}

List<AniListRelation> _relations(Object? value) {
  if (value is! Map<String, dynamic>) return const <AniListRelation>[];
  final Object? edges = value['edges'];
  if (edges is! List) return const <AniListRelation>[];
  final List<AniListRelation> out = <AniListRelation>[];
  for (final Object? edge in edges) {
    if (edge is! Map<String, dynamic>) continue;
    final Object? node = edge['node'];
    if (node is! Map<String, dynamic>) continue;
    final AniListMedia media = AniListMedia.fromJson(node);
    if (media.id == 0) continue;
    out.add(
      AniListRelation(
        relationType: _string(edge['relationType']) ?? 'RELATED',
        media: media,
      ),
    );
  }
  return out;
}

List<AniListMedia> _recommendations(Object? value) {
  if (value is! Map<String, dynamic>) return const <AniListMedia>[];
  final Object? nodes = value['nodes'];
  if (nodes is! List) return const <AniListMedia>[];
  final List<AniListMedia> out = <AniListMedia>[];
  for (final Object? node in nodes) {
    if (node is! Map<String, dynamic>) continue;
    final Object? rec = node['mediaRecommendation'];
    if (rec is! Map<String, dynamic>) continue;
    final AniListMedia media = AniListMedia.fromJson(rec);
    if (media.id != 0) out.add(media);
  }
  return out;
}

List<AniListCharacter> _characters(Object? value) {
  if (value is! Map<String, dynamic>) return const <AniListCharacter>[];
  final Object? edges = value['edges'];
  if (edges is! List) return const <AniListCharacter>[];
  final List<AniListCharacter> out = <AniListCharacter>[];
  for (final Object? edge in edges) {
    if (edge is! Map<String, dynamic>) continue;
    final Object? node = edge['node'];
    if (node is! Map<String, dynamic>) continue;
    final String name = AniListTitleNames.fromJson(node['name']).preferred;
    if (name.isEmpty) continue;
    final List<AniListVoiceActor> voices = <AniListVoiceActor>[];
    final Object? actors = edge['voiceActors'];
    if (actors is List) {
      for (final Object? actor in actors) {
        if (actor is! Map<String, dynamic>) continue;
        final String actorName =
            AniListTitleNames.fromJson(actor['name']).preferred;
        if (actorName.isEmpty) continue;
        voices.add(
          AniListVoiceActor(
            id: _int(actor['id']) ?? 0,
            name: actorName,
            image: AniListImage.fromJson(actor['image'])?.best,
            language: _string(actor['languageV2']),
          ),
        );
      }
    }
    out.add(
      AniListCharacter(
        id: _int(node['id']) ?? 0,
        name: name,
        image: AniListImage.fromJson(node['image'])?.best,
        role: _string(edge['role']) ?? 'SUPPORTING',
        voiceActors: voices,
      ),
    );
  }
  return out;
}

List<AniListStaff> _staff(Object? value) {
  if (value is! Map<String, dynamic>) return const <AniListStaff>[];
  final Object? edges = value['edges'];
  if (edges is! List) return const <AniListStaff>[];
  final List<AniListStaff> out = <AniListStaff>[];
  for (final Object? edge in edges) {
    if (edge is! Map<String, dynamic>) continue;
    final Object? node = edge['node'];
    if (node is! Map<String, dynamic>) continue;
    final String name = AniListTitleNames.fromJson(node['name']).preferred;
    if (name.isEmpty) continue;
    out.add(
      AniListStaff(
        id: _int(node['id']) ?? 0,
        name: name,
        image: AniListImage.fromJson(node['image'])?.best,
        role: _string(edge['role']),
      ),
    );
  }
  return out;
}

/// JSON helpers used by tests and the cache.
String encodeMediaJson(AniListMedia media) => jsonEncode(<String, Object?>{
      'id': media.id,
      'title': <String, Object?>{
        'romaji': media.title.romaji,
        'english': media.title.english,
        'native': media.title.native,
      },
      'siteUrl': media.siteUrl,
    });
