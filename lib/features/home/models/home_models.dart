import '../../../core/content/content_type.dart';

/// Backwards-compatible alias. New code uses [ContentType] directly.
typedef ContentMode = ContentType;

class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.title,
    required this.tagline,
    required this.synopsis,
    required this.type,
    required this.year,
    required this.rating,
    required this.genres,
    required this.artIndex,
    this.episodes = 12,
    this.status = 'Ongoing',
    this.audio = 'Japanese',
    this.subtitles = 'English',
    this.source = 'Built-in demo source',
    this.artAsset,
    this.logoAsset,
    this.adultRated = false,
    this.origin = 'United States',
    this.releaseDate = '',
    this.dubLanguages = const <String>[],
    this.subtitleLanguages = const <String>[],
    this.translationLanguages = const <String>[],
    this.providerIds = const <String>[],
    this.kind = '',
    this.colour = '',
    this.demographic = '',
    this.region = '',
    this.posterUrl,
    this.bannerUrl,
    this.trailerId,
    this.providerAdult = false,
    this.tags = const <String>[],
    this.durationMinutes = 0,
    this.inCinemas = false,
    this.newRelease = false,
    this.originalLanguage = '',
    this.alternativeTitles = const <String>[],
    this.searchAliases = const <String>[],
  });

  final String id;
  final String title;
  final String tagline;
  final String synopsis;
  final String type;
  final int year;
  final double rating;
  final List<String> genres;
  final int artIndex;
  final int episodes;
  final String status;
  final String audio;
  final String subtitles;
  final String source;

  /// Optional local artwork. Drop a poster into `assets/art/` and set this
  /// field; the token gradient remains the fallback when the asset is absent.
  final String? artAsset;

  /// Optional local title logo for the hero. Text is used when this is null.
  final String? logoAsset;

  /// CR-18: true for the mock titles that Kids Mode hides everywhere.
  final bool adultRated;

  /// CR-29: country of origin, used by the shared filter sheet.
  final String origin;

  /// CR-29: ISO `yyyy-mm-dd` release date. Falls back to [year] when empty.
  final String releaseDate;

  /// CR-30: languages with a dub/audio track (Anime and Movies & Series).
  final List<String> dubLanguages;

  /// CR-30: subtitle languages (Anime and Movies & Series).
  final List<String> subtitleLanguages;

  /// CR-30: languages with a translation (Manga and Novels).
  final List<String> translationLanguages;

  /// CR-27: local mock provider ids that carry this title.
  final List<String> providerIds;

  /// Batch A2 CR-38: the real sub-type behind the content type. Anime uses
  /// Anime (Japan) / Donghua (China) / Korean animation / Western animation;
  /// Manga uses Manga / Manhwa / Manhua / Comics / Webcomic / Webtoon; Novels
  /// use Light novel / Web novel / Chinese web novel / Korean novel / Western
  /// fiction. Movies & Series carry their format in [type] instead.
  final String kind;

  /// Batch A2 CR-39: Manga colour facet. Empty for non-reading titles.
  final String colour;

  /// Batch A2 CR-39: Manga demographic facet. Empty when not applicable.
  final String demographic;

  /// Batch A2 CR-39: India region layer for Movies & Series. One of
  /// `Hindi`, `South Indian`, `Other Indian`, or empty outside India. This is
  /// intentionally separate from [origin] so `India` can expand into its
  /// region rows without inventing a second country.
  final String region;

  /// Batch A3 CR-48: AniList image URLs. Null for local sample titles.
  final String? posterUrl;
  final String? bannerUrl;

  /// Official YouTube trailer id from AniList. Never extracted.
  final String? trailerId;

  /// Provider adult flag (AniList `isAdult`). Kids Mode always hides it.
  final bool providerAdult;

  /// Provider tags used by the detail page and Kids Mode maturity gate.
  final List<String> tags;

  /// CR-49 duration facet; 0 when the provider supplied no runtime.
  final int durationMinutes;

  /// CR-57: true when the title is currently in cinemas. Local sample only.
  final bool inCinemas;

  /// CR-57: true for a title tagged as a new release by the local catalogue.
  final bool newRelease;

  /// Batch A6 CR-74: TMDB `original_language` as a display name. Empty when
  /// the provider has no original-language data (SAMPLE, AniList).
  final String originalLanguage;

  /// English, romaji and native spellings of this same work. Source results
  /// and language evidence may use any of these; they never replace the
  /// displayed [title].
  final List<String> alternativeTitles;

  /// Low-confidence spellings (AniList synonyms) that are useful as extra
  /// source search queries but are not proof of this exact work. A synonym can
  /// name a parent franchise — `Petit Clover Advance` lists `Black Clover` —
  /// so it must never turn another title's dub into this poster's badge.
  final List<String> searchAliases;

  /// Persists a snapshot of provider/source-backed titles the viewer saved so
  /// My List, History and Continue watching can resolve them offline after a
  /// restart. Only user actions write snapshots; no fixture data is seeded.
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'tagline': tagline,
        'synopsis': synopsis,
        'type': type,
        'year': year,
        'rating': rating,
        'genres': genres,
        'artIndex': artIndex,
        'episodes': episodes,
        'status': status,
        'audio': audio,
        'subtitles': subtitles,
        'source': source,
        'artAsset': artAsset,
        'logoAsset': logoAsset,
        'adultRated': adultRated,
        'origin': origin,
        'releaseDate': releaseDate,
        'dubLanguages': dubLanguages,
        'subtitleLanguages': subtitleLanguages,
        'translationLanguages': translationLanguages,
        'providerIds': providerIds,
        'kind': kind,
        'colour': colour,
        'demographic': demographic,
        'region': region,
        'posterUrl': posterUrl,
        'bannerUrl': bannerUrl,
        'trailerId': trailerId,
        'providerAdult': providerAdult,
        'tags': tags,
        'durationMinutes': durationMinutes,
        'inCinemas': inCinemas,
        'newRelease': newRelease,
        'originalLanguage': originalLanguage,
        'alternativeTitles': alternativeTitles,
        'searchAliases': searchAliases,
      };

  static MediaTitle? fromJson(Map<String, Object?> json) {
    final Object? rawId = json['id'];
    final Object? rawTitle = json['title'];
    if (rawId is! String || rawId.isEmpty || rawTitle is! String) return null;
    List<String> strings(Object? value) => value is List
        ? value.whereType<String>().toList(growable: false)
        : const <String>[];
    String string(Object? value, [String fallback = '']) =>
        value is String ? value : fallback;
    String? nullableString(Object? value) =>
        value is String && value.isNotEmpty ? value : null;
    int integer(Object? value, [int fallback = 0]) =>
        value is num ? value.toInt() : fallback;
    double decimal(Object? value, [double fallback = 0]) =>
        value is num ? value.toDouble() : fallback;
    bool boolean(Object? value, [bool fallback = false]) =>
        value is bool ? value : fallback;
    return MediaTitle(
      id: rawId,
      title: rawTitle,
      tagline: string(json['tagline']),
      synopsis: string(json['synopsis']),
      type: string(json['type'], 'TV'),
      year: integer(json['year']),
      rating: decimal(json['rating']),
      genres: strings(json['genres']),
      artIndex: integer(json['artIndex']),
      episodes: integer(json['episodes'], 12),
      status: string(json['status'], 'Ongoing'),
      audio: string(json['audio'], 'Japanese'),
      subtitles: string(json['subtitles'], 'English'),
      source: string(json['source']),
      artAsset: nullableString(json['artAsset']),
      logoAsset: nullableString(json['logoAsset']),
      adultRated: boolean(json['adultRated']),
      origin: string(json['origin'], 'United States'),
      releaseDate: string(json['releaseDate']),
      dubLanguages: strings(json['dubLanguages']),
      subtitleLanguages: strings(json['subtitleLanguages']),
      translationLanguages: strings(json['translationLanguages']),
      providerIds: strings(json['providerIds']),
      kind: string(json['kind']),
      colour: string(json['colour']),
      demographic: string(json['demographic']),
      region: string(json['region']),
      posterUrl: nullableString(json['posterUrl']),
      bannerUrl: nullableString(json['bannerUrl']),
      trailerId: nullableString(json['trailerId']),
      providerAdult: boolean(json['providerAdult']),
      tags: strings(json['tags']),
      durationMinutes: integer(json['durationMinutes']),
      inCinemas: boolean(json['inCinemas']),
      newRelease: boolean(json['newRelease']),
      originalLanguage: string(json['originalLanguage']),
      alternativeTitles: strings(json['alternativeTitles']),
      searchAliases: strings(json['searchAliases']),
    );
  }

  bool get hasNetworkArtwork =>
      (posterUrl != null && posterUrl!.isNotEmpty) ||
      (bannerUrl != null && bannerUrl!.isNotEmpty);

  /// CR-38: [type] is the title's format (TV, Movie, OVA, Manga, Novel...).
  String get format => type;

  DateTime? get releaseDateTime => DateTime.tryParse(releaseDate);

  int get releaseYear => releaseDateTime?.year ?? year;

  String get ratingLabel => rating.toStringAsFixed(1);

  /// Reading formats reuse [episodes] for their chapter count.
  bool get isReadingFormat {
    final String value = type.toLowerCase();
    return value.contains('manga') ||
        value.contains('manhwa') ||
        value.contains('manhua') ||
        value.contains('novel') ||
        value.contains('one-shot') ||
        value.contains('one shot') ||
        value.contains('webtoon');
  }

  String get episodeLabel {
    if (isReadingFormat) {
      if (episodes <= 0) return '';
      return '$episodes chapter${episodes == 1 ? '' : 's'}';
    }
    if (episodes <= 0) return '';
    if (episodes == 1) {
      return type.toLowerCase() == 'movie' ? 'Film' : '1 episode';
    }
    return '$episodes episodes';
  }
}

class HomeRowItem {
  const HomeRowItem(this.title, {this.progress, this.subtitle});

  final MediaTitle title;
  final double? progress;

  /// CR-28 resume label (`Episode 2 · 42%`) on the wide Continue card.
  final String? subtitle;
}

class HomeRow {
  const HomeRow({
    required this.id,
    required this.title,
    required this.items,
    this.status = HomeRowStatus.ready,
    this.error,
  });

  final String id;
  final String title;
  final List<HomeRowItem> items;

  /// Batch A6 follow-up: a rail whose remote load failed. The row stays in the
  /// feed so Home can show a retry state instead of silently dropping it.
  final HomeRowStatus status;
  final String? error;

  bool get isError => status == HomeRowStatus.error;
}

enum HomeRowStatus { ready, error }

class HomeFeed {
  const HomeFeed({
    required this.mode,
    required this.heroes,
    required this.rows,
    this.watchList = const <HomeRowItem>[],
  });

  final ContentMode mode;
  final List<MediaTitle> heroes;
  final List<HomeRow> rows;

  /// Fixed Home Watch List. It is not part of the configurable row list.
  final List<HomeRowItem> watchList;

  bool get isEmpty => heroes.isEmpty && rows.isEmpty;
}
