import 'package:flutter/material.dart';

import '../../features/catalogue/data/mock_catalogue.dart';
import '../../features/home/models/home_models.dart';
import '../theme/app_theme.dart';
import '../ui/app_sheet.dart';
import 'content_type.dart';
import 'title_language.dart';
import 'filter_sheet_v3.dart';

/// CR-39: year presets. The custom range is stored separately as two years.
enum ReleasePreset {
  any('Any time'),
  thisYear('This year'),
  lastFive('Last 5 years'),
  y2010s('2010s'),
  y2000s('2000s'),
  older('Older'),
  custom('Custom range');

  const ReleasePreset(this.label);

  final String label;
}

enum ContentSort {
  relevance('Popular'),
  popular('Popular'),
  trending('Trending'),
  newest('Newest'),
  rating('Top rated'),
  az('A to Z');

  const ContentSort(this.label);

  final String label;

  /// CR-60 shows one Popular row; the legacy relevance value keeps old saved
  /// filter state readable.
  bool get isPopular => this == ContentSort.relevance || this == popular;
}

/// CR-60 length buckets. The thresholds are per type and live in
/// [ContentLength.matches].
enum ContentLength {
  any('Any length'),
  short('Short'),
  medium('Medium'),
  long('Long');

  const ContentLength(this.label);

  final String label;

  bool matches({
    required ContentType? type,
    required int count,
    required int minutes,
  }) {
    if (this == ContentLength.any) return true;
    final bool reading = type == ContentType.manga || type == ContentType.novel;
    final int effectiveCount = count > 0 ? count : 0;
    final int effectiveMinutes = minutes > 0 ? minutes : 0;
    if (reading) {
      if (effectiveCount == 0) return false;
      switch (this) {
        case ContentLength.short:
          return effectiveCount <= 30;
        case ContentLength.medium:
          return effectiveCount > 30 && effectiveCount <= 100;
        case ContentLength.long:
          return effectiveCount > 100;
        case ContentLength.any:
          return true;
      }
    }
    // Movies and series use runtime; anime uses episodes, with runtime as the
    // fallback when an episode count is missing.
    final bool movie = type == ContentType.movieTv;
    if (movie) {
      if (effectiveMinutes == 0) return false;
      switch (this) {
        case ContentLength.short:
          return effectiveMinutes <= 60;
        case ContentLength.medium:
          return effectiveMinutes > 60 && effectiveMinutes <= 150;
        case ContentLength.long:
          return effectiveMinutes > 150;
        case ContentLength.any:
          return true;
      }
    }
    if (effectiveCount > 0) {
      switch (this) {
        case ContentLength.short:
          return effectiveCount <= 12;
        case ContentLength.medium:
          return effectiveCount > 12 && effectiveCount <= 26;
        case ContentLength.long:
          return effectiveCount > 26;
        case ContentLength.any:
          return true;
      }
    }
    if (effectiveMinutes == 0) return false;
    switch (this) {
      case ContentLength.short:
        return effectiveMinutes <= 60;
      case ContentLength.medium:
        return effectiveMinutes > 60 && effectiveMinutes <= 150;
      case ContentLength.long:
        return effectiveMinutes > 150;
      case ContentLength.any:
        return true;
    }
  }
}

/// CR-39: minimum-rating presets.
enum RatingPreset {
  any('Any rating', 0),
  seven('7.0+', 7),
  eight('8.0+', 8),
  nine('9.0+', 9);

  const RatingPreset(this.label, this.minimum);

  final String label;
  final double minimum;
}

/// CR-49: episode/chapter count presets. Reading titles use chapters.
enum LengthPreset {
  any('Any length'),
  upTo12('Up to 12'),
  thirteenTo24('13–24'),
  twentyFiveTo50('25–50'),
  over50('50+');

  const LengthPreset(this.label);
  final String label;

  bool matches(int count) {
    if (count <= 0) return this == LengthPreset.any;
    switch (this) {
      case LengthPreset.any:
        return true;
      case LengthPreset.upTo12:
        return count <= 12;
      case LengthPreset.thirteenTo24:
        return count >= 13 && count <= 24;
      case LengthPreset.twentyFiveTo50:
        return count >= 25 && count <= 50;
      case LengthPreset.over50:
        return count > 50;
    }
  }
}

/// CR-49: per-episode duration presets in minutes.
enum DurationPreset {
  any('Any duration'),
  under30('Under 30 min'),
  thirtyTo60('30–60 min'),
  sixtyTo120('60–120 min'),
  over120('Over 2 hours');

  const DurationPreset(this.label);
  final String label;

  bool matches(int minutes) {
    if (minutes <= 0) return this == DurationPreset.any;
    switch (this) {
      case DurationPreset.any:
        return true;
      case DurationPreset.under30:
        return minutes < 30;
      case DurationPreset.thirtyTo60:
        return minutes >= 30 && minutes <= 60;
      case DurationPreset.sixtyTo120:
        return minutes > 60 && minutes <= 120;
      case DurationPreset.over120:
        return minutes > 120;
    }
  }
}

/// The multi-select facets. Year, rating and sort are deliberately not here:
/// they are single choices and get their own controls.
enum FilterFacetId {
  kind,
  format,
  origin,
  audio,
  genre,
  originalLanguage,
  colour,
  status,
  demographic,
  season,
}

/// Five origin rows selected by the CR-39 "Asian" shortcut.
const List<String> kAsianOriginValues = <String>[
  'Korean',
  'Japanese',
  'Chinese',
  'Thai',
  'India',
];

/// The India region layer. Values are stored with their parent so a removable
/// chip can never be mistaken for a free country filter.
const List<String> kIndiaRegionValues = <String>[
  'India · Hindi',
  'India · South Indian',
  'India · Other Indian',
];

/// Immutable filter state shared by See All, Search and Genres.
///
/// Values in the sets are the labels shown by the sheet (for example
/// `Hollywood and US`, `OVA or ONA`, `India · Hindi`). Multi-select facets are
/// ORed inside one facet and ANDed with every other active facet.
class ContentFilters {
  const ContentFilters({
    this.kinds = const <String>{},
    this.formats = const <String>{},
    this.origins = const <String>{},
    this.audioLanguages = const <String>{},
    this.genres = const <String>{},
    this.originalLanguages = const <String>{},
    this.colours = const <String>{},
    this.statuses = const <String>{},
    this.demographics = const <String>{},
    this.seasons = const <String>{},
    this.excludedGenres = const <String>{},
    this.tags = const <String>{},
    this.sources = const <String>{},
    this.length = LengthPreset.any,
    this.duration = DurationPreset.any,
    this.contentLength = ContentLength.any,
    this.minimumScore = 0,
    this.release = ReleasePreset.any,
    this.fromYear,
    this.toYear,
    this.rating = RatingPreset.any,
    this.sort = ContentSort.relevance,
  });

  final Set<String> kinds;
  final Set<String> formats;
  final Set<String> origins;
  final Set<String> audioLanguages;
  final Set<String> genres;
  final Set<String> originalLanguages;
  final Set<String> colours;
  final Set<String> statuses;
  final Set<String> demographics;
  final Set<String> seasons;

  /// CR-49 tri-state genres: included values require a match, excluded values
  /// are removed, and a value in neither set is neutral.
  final Set<String> excludedGenres;
  final Set<String> tags;
  final Set<String> sources;
  final LengthPreset length;
  final DurationPreset duration;
  final ContentLength contentLength;
  final double minimumScore;
  final ReleasePreset release;
  final int? fromYear;
  final int? toYear;
  final RatingPreset rating;
  final ContentSort sort;

  bool get isActive => activeCount > 0;

  int get activeCount {
    int count = 0;
    for (final FilterFacetId facet in FilterFacetId.values) {
      count += selectedValues(facet).length;
    }
    count += excludedGenres.length;
    count += tags.length;
    count += sources.length;
    if (length != LengthPreset.any) count++;
    if (duration != DurationPreset.any) count++;
    if (contentLength != ContentLength.any) count++;
    if (minimumScore > 0) {
      count++;
    } else if (rating != RatingPreset.any) {
      count++;
    }
    if (release != ReleasePreset.any) count++;
    if (!sort.isPopular) count++;
    return count;
  }

  /// Tri-state genre: null neutral, true included, false excluded.
  bool? genreState(String value) {
    if (genres.contains(value)) return true;
    if (excludedGenres.contains(value)) return false;
    return null;
  }

  ContentFilters cycleGenre(String value) {
    final Set<String> nextIncluded = Set<String>.of(genres);
    final Set<String> nextExcluded = Set<String>.of(excludedGenres);
    if (nextIncluded.contains(value)) {
      nextIncluded.remove(value);
      nextExcluded.add(value);
    } else if (nextExcluded.contains(value)) {
      nextExcluded.remove(value);
    } else {
      nextIncluded.add(value);
    }
    return copyWith(genres: nextIncluded, excludedGenres: nextExcluded);
  }

  ContentFilters clearGenre(String value) {
    return copyWith(
      genres: Set<String>.of(genres)..remove(value),
      excludedGenres: Set<String>.of(excludedGenres)..remove(value),
    );
  }

  Set<String> selectedValues(FilterFacetId facet) {
    switch (facet) {
      case FilterFacetId.kind:
        return kinds;
      case FilterFacetId.format:
        return formats;
      case FilterFacetId.origin:
        return origins;
      case FilterFacetId.audio:
        return audioLanguages;
      case FilterFacetId.genre:
        return genres;
      case FilterFacetId.originalLanguage:
        return originalLanguages;
      case FilterFacetId.colour:
        return colours;
      case FilterFacetId.status:
        return statuses;
      case FilterFacetId.demographic:
        return demographics;
      case FilterFacetId.season:
        return seasons;
    }
  }

  ContentFilters withValues(FilterFacetId facet, Set<String> values) {
    switch (facet) {
      case FilterFacetId.kind:
        return copyWith(kinds: values);
      case FilterFacetId.format:
        return copyWith(formats: values);
      case FilterFacetId.origin:
        return copyWith(origins: values);
      case FilterFacetId.audio:
        return copyWith(audioLanguages: values);
      case FilterFacetId.genre:
        return copyWith(
          genres: values,
          excludedGenres: Set<String>.of(excludedGenres)..removeAll(values),
        );
      case FilterFacetId.originalLanguage:
        return copyWith(originalLanguages: values);
      case FilterFacetId.colour:
        return copyWith(colours: values);
      case FilterFacetId.status:
        return copyWith(statuses: values);
      case FilterFacetId.demographic:
        return copyWith(demographics: values);
      case FilterFacetId.season:
        return copyWith(seasons: values);
    }
  }

  ContentFilters toggleValue(FilterFacetId facet, String value) {
    final Set<String> next = Set<String>.of(selectedValues(facet));
    if (!next.remove(value)) next.add(value);
    return withValues(facet, next);
  }

  ContentFilters withoutValue(FilterFacetId facet, String value) {
    final Set<String> next = Set<String>.of(selectedValues(facet))
      ..remove(value);
    return withValues(facet, next);
  }

  ContentFilters copyWith({
    Set<String>? kinds,
    Set<String>? formats,
    Set<String>? origins,
    Set<String>? audioLanguages,
    Set<String>? genres,
    Set<String>? originalLanguages,
    Set<String>? colours,
    Set<String>? statuses,
    Set<String>? demographics,
    Set<String>? seasons,
    Set<String>? excludedGenres,
    Set<String>? tags,
    Set<String>? sources,
    LengthPreset? length,
    DurationPreset? duration,
    ContentLength? contentLength,
    double? minimumScore,
    ReleasePreset? release,
    int? fromYear,
    int? toYear,
    bool clearYears = false,
    RatingPreset? rating,
    ContentSort? sort,
  }) {
    return ContentFilters(
      kinds: kinds ?? this.kinds,
      formats: formats ?? this.formats,
      origins: origins ?? this.origins,
      audioLanguages: audioLanguages ?? this.audioLanguages,
      genres: genres ?? this.genres,
      originalLanguages: originalLanguages ?? this.originalLanguages,
      colours: colours ?? this.colours,
      statuses: statuses ?? this.statuses,
      demographics: demographics ?? this.demographics,
      seasons: seasons ?? this.seasons,
      excludedGenres: excludedGenres ?? this.excludedGenres,
      tags: tags ?? this.tags,
      sources: sources ?? this.sources,
      length: length ?? this.length,
      duration: duration ?? this.duration,
      contentLength: contentLength ?? this.contentLength,
      minimumScore: minimumScore ?? this.minimumScore,
      release: release ?? this.release,
      fromYear: clearYears ? null : (fromYear ?? this.fromYear),
      toYear: clearYears ? null : (toYear ?? this.toYear),
      rating: rating ?? this.rating,
      sort: sort ?? this.sort,
    );
  }

  ContentFilters cleared() => const ContentFilters();
}

/// One option generated from the current data, with its real count.
class FilterFacetOption {
  const FilterFacetOption({
    required this.value,
    required this.label,
    required this.count,
  });

  final String value;
  final String label;
  final int count;
}

/// A data-derived multi-select facet.
class FilterFacet {
  const FilterFacet({
    required this.id,
    required this.label,
    required this.options,
  });

  final FilterFacetId id;
  final String label;
  final List<FilterFacetOption> options;

  bool get isOrigin => id == FilterFacetId.origin;
}

class YearFacetOption {
  const YearFacetOption({
    required this.preset,
    required this.label,
    required this.count,
  });

  final ReleasePreset preset;
  final String label;
  final int count;
}

class RatingFacetOption {
  const RatingFacetOption({
    required this.rating,
    required this.label,
    required this.count,
  });

  final RatingPreset rating;
  final String label;
  final int count;
}

/// The display name for a Manga kind. The data keeps the short `Webtoon`
/// value; CR-39 asks for the clearer `Webtoon vertical` label.
String filterKindLabel(ContentType? type, String kind) {
  if (type == ContentType.manga && kind == 'Webtoon') {
    return 'Webtoon vertical';
  }
  return kind;
}

bool _isWatching(ContentType type) =>
    type == ContentType.anime || type == ContentType.movieTv;

/// All facet values a title can match. Public for tests that assert validity.
Set<String> filterFacetValues(CatalogueEntry entry, FilterFacetId facet) {
  final ContentType type = entry.contentType;
  final MediaTitle title = entry.title;
  switch (facet) {
    case FilterFacetId.kind:
      if (title.kind.isEmpty) return const <String>{};
      return <String>{filterKindLabel(type, title.kind)};
    case FilterFacetId.format:
      if (type == ContentType.movieTv) {
        if (const <String>{
          'Movie',
          'Series',
          'Mini-series',
          'Reality',
          'Documentary',
        }.contains(title.format)) {
          return <String>{title.format};
        }
        return const <String>{};
      }
      if (type == ContentType.anime) {
        switch (title.format) {
          case 'TV':
            return const <String>{'TV'};
          case 'Movie':
            return const <String>{'Movie'};
          case 'OVA':
          case 'ONA':
            return const <String>{'OVA or ONA'};
          case 'Special':
            return const <String>{'Special'};
        }
      }
      return const <String>{};
    case FilterFacetId.origin:
      return _originValues(title);
    case FilterFacetId.audio:
      if (!_isWatching(type)) return const <String>{};
      return languagesFor(title, type).toSet();
    case FilterFacetId.genre:
      return title.genres.toSet();
    case FilterFacetId.originalLanguage:
      if (type != ContentType.movieTv || title.originalLanguage.isEmpty) {
        return const <String>{};
      }
      return <String>{title.originalLanguage};
    case FilterFacetId.colour:
      if (type != ContentType.manga || title.colour.isEmpty) {
        return const <String>{};
      }
      return <String>{title.colour};
    case FilterFacetId.status:
      return _statusValues(type, title.status);
    case FilterFacetId.demographic:
      if (type != ContentType.manga || title.demographic.isEmpty) {
        return const <String>{};
      }
      return <String>{title.demographic};
    case FilterFacetId.season:
      if (type != ContentType.anime) return const <String>{};
      return _seasonValues(title);
  }
}

Set<String> _originValues(MediaTitle title) {
  final Set<String> values = <String>{};
  switch (title.origin) {
    case 'United States':
      values.add('Hollywood and US');
      break;
    case 'United Kingdom':
      values.add('UK');
      break;
    case 'India':
      values.add('India');
      if (title.region.isNotEmpty) values.add('India · ${title.region}');
      break;
    case 'South Korea':
      values.add('Korean');
      break;
    case 'Japan':
      values.add('Japanese');
      break;
    case 'China':
      values.add('Chinese');
      break;
    case 'Thailand':
      values.add('Thai');
      break;
    case 'Spain':
      values.add('Spanish');
      break;
    case 'France':
      values.add('French');
      break;
    case 'Germany':
      values.add('German');
      break;
    case 'Turkey':
      values.add('Turkish');
      break;
    case 'Pakistan':
      values.add('Pakistani');
      break;
    default:
      values.add('Other');
  }
  return values;
}

Set<String> _statusValues(ContentType type, String status) {
  switch (type) {
    case ContentType.anime:
      if (status == 'Ongoing') return const <String>{'Airing'};
      if (status == 'Completed' || status == 'Released') {
        return const <String>{'Finished'};
      }
      return const <String>{
        'Airing',
        'Finished',
        'Upcoming',
        'Cancelled',
      }.contains(status)
          ? <String>{status}
          : const <String>{};
    case ContentType.manga:
    case ContentType.novel:
      return const <String>{'Ongoing', 'Completed', 'Hiatus'}.contains(status)
          ? <String>{status}
          : const <String>{};
    case ContentType.movieTv:
      switch (status) {
        case 'Airing':
        case 'Returning':
          return const <String>{'Airing'};
        case 'Released':
        case 'Completed':
        case 'Finished':
          return const <String>{'Finished'};
        case 'Upcoming':
          return const <String>{'Upcoming'};
        case 'Cancelled':
          return const <String>{'Cancelled'};
        default:
          return const <String>{};
      }
  }
}

Set<String> _seasonValues(MediaTitle title) {
  final DateTime? date = title.releaseDateTime;
  if (date == null) return const <String>{};
  switch (date.month) {
    case 1:
    case 2:
    case 3:
      return const <String>{'Winter'};
    case 4:
    case 5:
    case 6:
      return const <String>{'Spring'};
    case 7:
    case 8:
    case 9:
      return const <String>{'Summer'};
    case 10:
    case 11:
    case 12:
      return const <String>{'Fall'};
  }
  return const <String>{};
}

List<FilterFacetId> multiFacetOrder(ContentType? type) {
  switch (type) {
    case ContentType.movieTv:
      return const <FilterFacetId>[
        FilterFacetId.format,
        FilterFacetId.status,
        FilterFacetId.origin,
        FilterFacetId.audio,
        FilterFacetId.genre,
        FilterFacetId.originalLanguage,
      ];
    case ContentType.anime:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.format,
        FilterFacetId.status,
        FilterFacetId.origin,
        FilterFacetId.season,
        FilterFacetId.audio,
        FilterFacetId.genre,
      ];
    case ContentType.manga:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.colour,
        FilterFacetId.status,
        FilterFacetId.origin,
        FilterFacetId.demographic,
        FilterFacetId.genre,
      ];
    case ContentType.novel:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.status,
        FilterFacetId.origin,
        FilterFacetId.genre,
      ];
    case null:
      return const <FilterFacetId>[FilterFacetId.genre, FilterFacetId.origin];
  }
}

/// TMDB movie and TV genre names. Kept in core so the Filters V3 sheet can
/// offer a real vocabulary before a remote page exists, and so Home's
/// Recommended rail can recognise genres from local library titles.
const List<String> kMovieTvGenreNames = <String>[
  'Action',
  'Action & Adventure',
  'Adventure',
  'Animation',
  'Comedy',
  'Crime',
  'Documentary',
  'Drama',
  'Family',
  'Fantasy',
  'History',
  'Horror',
  'Kids',
  'Music',
  'Mystery',
  'News',
  'Reality',
  'Romance',
  'Science Fiction',
  'Sci-Fi & Fantasy',
  'Soap',
  'Talk',
  'TV Movie',
  'Thriller',
  'War',
  'Western',
];

List<String> _canonicalValues(
  ContentType? type,
  FilterFacetId facet,
  List<CatalogueEntry> entries,
) {
  switch (facet) {
    case FilterFacetId.kind:
      switch (type) {
        case ContentType.anime:
          return const <String>[
            'Anime (Japan)',
            'Donghua (China)',
            'Korean animation',
            'Western animation',
          ];
        case ContentType.manga:
          return const <String>[
            'Manga',
            'Manhwa',
            'Manhua',
            'Comics',
            'Webcomic',
            'Webtoon vertical',
          ];
        case ContentType.novel:
          return const <String>[
            'Light novel',
            'Web novel',
            'Chinese web novel',
            'Korean novel',
            'Western fiction',
          ];
        default:
          return const <String>[];
      }
    case FilterFacetId.format:
      if (type == ContentType.movieTv) {
        return const <String>[
          'Movie',
          'Series',
          'Mini-series',
          'Reality',
          'Documentary',
        ];
      }
      if (type == ContentType.anime) {
        return const <String>['TV', 'Movie', 'OVA or ONA', 'Special'];
      }
      return const <String>[];
    case FilterFacetId.origin:
      return const <String>[
        'India',
        'India · Hindi',
        'India · South Indian',
        'India · Other Indian',
        'Japanese',
        'Korean',
        'Chinese',
        'Hollywood and US',
        'UK',
        'Thai',
        'Turkish',
        'Pakistani',
        'Spanish',
        'French',
        'German',
        'Other',
      ];
    case FilterFacetId.audio:
      final Set<String> values = <String>{};
      for (final CatalogueEntry entry in entries) {
        values.addAll(filterFacetValues(entry, FilterFacetId.audio));
      }
      return values.toList()..sort();
    case FilterFacetId.genre:
      final Set<String> values = <String>{};
      for (final CatalogueEntry entry in entries) {
        values.addAll(entry.title.genres);
      }
      // CR-74: the remote sheet needs the full TMDB genre vocabulary even
      // before a page has loaded. Local counts still hide unused genres.
      if (type == ContentType.movieTv) values.addAll(kMovieTvGenreNames);
      return values.toList()..sort();
    case FilterFacetId.originalLanguage:
      if (type != ContentType.movieTv) return const <String>[];
      return const <String>[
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
    case FilterFacetId.colour:
      return type == ContentType.manga
          ? const <String>['Black and white', 'Full colour']
          : const <String>[];
    case FilterFacetId.status:
      switch (type) {
        case ContentType.movieTv:
          return const <String>[
            'Airing',
            'Finished',
            'Upcoming',
            'Cancelled',
          ];
        case ContentType.anime:
          return const <String>['Airing', 'Finished', 'Upcoming', 'Cancelled'];
        case ContentType.manga:
        case ContentType.novel:
          return const <String>['Ongoing', 'Completed', 'Hiatus'];
        default:
          return const <String>[];
      }
    case FilterFacetId.demographic:
      return type == ContentType.manga
          ? const <String>[
              'Shonen',
              'Shojo',
              'Seinen',
              'Josei',
              'All ages',
            ]
          : const <String>[];
    case FilterFacetId.season:
      return type == ContentType.anime
          ? const <String>['Winter', 'Spring', 'Summer', 'Fall']
          : const <String>[];
  }
}

/// Builds only the facets valid for [type] (or the common facets when the set
/// mixes types, as universal search can). Options with no real result are
/// dropped, so every chip shown can be selected without freezing the sheet.
List<FilterFacet> buildFilterFacets(
  ContentType? type,
  List<CatalogueEntry> entries, {
  bool includeEmpty = false,
}) {
  final List<FilterFacet> facets = <FilterFacet>[];
  for (final FilterFacetId id in multiFacetOrder(type)) {
    final List<String> canonical = _canonicalValues(type, id, entries);
    if (canonical.isEmpty) continue;
    final Map<String, int> counts = <String, int>{};
    for (final CatalogueEntry entry in entries) {
      for (final String value in filterFacetValues(entry, id)) {
        counts[value] = (counts[value] ?? 0) + 1;
      }
    }
    final List<FilterFacetOption> options = <FilterFacetOption>[];
    for (final String value in canonical) {
      final int count = counts[value] ?? 0;
      if (count == 0 && !includeEmpty) continue;
      final String label =
          id == FilterFacetId.origin && value.startsWith('India · ')
              ? value.substring('India · '.length)
              : value;
      options.add(
        FilterFacetOption(value: value, label: label, count: count),
      );
    }
    if (options.isEmpty) continue;
    facets.add(
      FilterFacet(id: id, label: _facetLabel(id), options: options),
    );
  }
  return facets;
}

String _facetLabel(FilterFacetId id) {
  switch (id) {
    case FilterFacetId.kind:
      return 'Kind';
    case FilterFacetId.format:
      return 'Format';
    case FilterFacetId.origin:
      return 'Country';
    case FilterFacetId.audio:
      return 'Language';
    case FilterFacetId.genre:
      return 'Genre';
    case FilterFacetId.originalLanguage:
      return 'Original language';
    case FilterFacetId.colour:
      return 'Colour';
    case FilterFacetId.status:
      return 'Status';
    case FilterFacetId.demographic:
      return 'Demographic';
    case FilterFacetId.season:
      return 'Season';
  }
}

int _durationMinutes(MediaTitle title) => title.durationMinutes;

bool _inYearRange(int year, ContentFilters filters, int currentYear) {
  switch (filters.release) {
    case ReleasePreset.any:
      return true;
    case ReleasePreset.thisYear:
      return year == currentYear;
    case ReleasePreset.lastFive:
      return year >= currentYear - 4 && year <= currentYear;
    case ReleasePreset.y2010s:
      return year >= 2010 && year <= 2019;
    case ReleasePreset.y2000s:
      return year >= 2000 && year <= 2009;
    case ReleasePreset.older:
      return year < 2000;
    case ReleasePreset.custom:
      final int from = filters.fromYear ?? 1990;
      final int to = filters.toYear ?? currentYear;
      return year >= from && year <= to;
  }
}

List<YearFacetOption> buildYearFacet(
  List<CatalogueEntry> entries, {
  DateTime? now,
  bool includeEmpty = false,
}) {
  final int currentYear = (now ?? DateTime.now()).year;
  final List<YearFacetOption> options = <YearFacetOption>[];
  for (final ReleasePreset preset in ReleasePreset.values) {
    if (preset == ReleasePreset.any || preset == ReleasePreset.custom) continue;
    final int count = entries.where((CatalogueEntry entry) {
      final ContentFilters probe = ContentFilters(release: preset);
      return _inYearRange(entry.title.releaseYear, probe, currentYear);
    }).length;
    if (count == 0 && !includeEmpty) continue;
    options.add(
      YearFacetOption(preset: preset, label: preset.label, count: count),
    );
  }
  return options;
}

List<RatingFacetOption> buildRatingFacet(List<CatalogueEntry> entries) {
  final List<RatingFacetOption> options = <RatingFacetOption>[];
  for (final RatingPreset preset in RatingPreset.values) {
    if (preset == RatingPreset.any) continue;
    final int count = entries
        .where((CatalogueEntry entry) => entry.title.rating >= preset.minimum)
        .length;
    if (count == 0) continue;
    options.add(
      RatingFacetOption(rating: preset, label: preset.label, count: count),
    );
  }
  return options;
}

/// Applies every active facet, then the year, rating and sort choices.
List<CatalogueEntry> applyContentFilters(
  List<CatalogueEntry> entries,
  ContentFilters filters, {
  DateTime? now,
}) {
  final int currentYear = (now ?? DateTime.now()).year;
  final List<CatalogueEntry> result = entries.where((CatalogueEntry entry) {
    for (final FilterFacetId facet in FilterFacetId.values) {
      final Set<String> selected = filters.selectedValues(facet);
      if (selected.isEmpty) continue;
      final Set<String> values = filterFacetValues(entry, facet);
      if (!values.any(selected.contains)) return false;
    }
    if (filters.excludedGenres.any(entry.title.genres.contains)) {
      return false;
    }
    if (filters.tags.isNotEmpty &&
        !entry.title.tags.any(filters.tags.contains)) {
      return false;
    }
    if (filters.sources.isNotEmpty &&
        !filters.sources.contains(entry.title.source)) {
      return false;
    }
    if (!filters.length.matches(entry.title.episodes)) return false;
    if (!filters.duration.matches(_durationMinutes(entry.title))) {
      return false;
    }
    if (!filters.contentLength.matches(
      type: entry.contentType,
      count: entry.title.episodes,
      minutes: entry.title.durationMinutes,
    )) {
      return false;
    }
    if (!_inYearRange(entry.title.releaseYear, filters, currentYear)) {
      return false;
    }
    final double minimumScore = filters.minimumScore > 0
        ? filters.minimumScore
        : (filters.rating == RatingPreset.any ? 0 : filters.rating.minimum);
    if (entry.title.rating < minimumScore) {
      return false;
    }
    return true;
  }).toList();

  switch (filters.sort) {
    case ContentSort.relevance:
    case ContentSort.popular:
      break;
    case ContentSort.trending:
      result.sort((CatalogueEntry a, CatalogueEntry b) {
        final int year = b.title.releaseYear.compareTo(a.title.releaseYear);
        if (year != 0) return year;
        return b.title.rating.compareTo(a.title.rating);
      });
      break;
    case ContentSort.newest:
      result.sort((CatalogueEntry a, CatalogueEntry b) {
        final DateTime? left = a.title.releaseDateTime;
        final DateTime? right = b.title.releaseDateTime;
        if (left != null && right != null) return right.compareTo(left);
        return b.title.releaseYear.compareTo(a.title.releaseYear);
      });
      break;
    case ContentSort.rating:
      result.sort(
        (CatalogueEntry a, CatalogueEntry b) =>
            b.title.rating.compareTo(a.title.rating),
      );
      break;
    case ContentSort.az:
      result.sort(
        (CatalogueEntry a, CatalogueEntry b) =>
            a.title.title.toLowerCase().compareTo(b.title.title.toLowerCase()),
      );
      break;
  }
  return result;
}

/// The label used on removable chips in the filter bar.
String filterChipLabel(FilterFacetId facet, String value) {
  switch (facet) {
    case FilterFacetId.kind:
      return 'Kind · $value';
    case FilterFacetId.format:
      return 'Format · $value';
    case FilterFacetId.origin:
      return 'Country · $value';
    case FilterFacetId.audio:
      return 'Audio · $value';
    case FilterFacetId.genre:
      return 'Genre · $value';
    case FilterFacetId.originalLanguage:
      return 'Language · $value';
    case FilterFacetId.colour:
      return 'Colour · $value';
    case FilterFacetId.status:
      return 'Status · $value';
    case FilterFacetId.demographic:
      return 'Demographic · $value';
    case FilterFacetId.season:
      return 'Season · $value';
  }
}

/// Opens the shared CR-39 filter sheet. Returns null when dismissed.
Future<ContentFilters?> showContentFilterSheet(
  BuildContext context, {
  required ContentFilters initial,
  required List<CatalogueEntry> entries,
  ContentType? type,
  String title = 'Filters',
  String presetKey = 'global',
  bool remote = false,
}) {
  return showAppSheet<ContentFilters>(
    context,
    title: title,
    glass: true,
    child: FilterSheetV3(
      initial: initial,
      entries: entries,
      type: type,
      remote: remote,
    ),
  );
}

/// CR-49 local saved presets. Session memory only, scoped per page.
class SavedFilterPreset {
  const SavedFilterPreset({required this.name, required this.filters});

  final String name;
  final ContentFilters filters;
}

class SavedFilterPresets {
  SavedFilterPresets._();

  static final Map<String, List<SavedFilterPreset>> _byKey =
      <String, List<SavedFilterPreset>>{};

  static List<SavedFilterPreset> read(String key) =>
      List<SavedFilterPreset>.unmodifiable(
        _byKey[key] ?? const <SavedFilterPreset>[],
      );

  static void add(String key, SavedFilterPreset preset) {
    final List<SavedFilterPreset> list =
        List<SavedFilterPreset>.of(_byKey[key] ?? const <SavedFilterPreset>[])
          ..removeWhere((SavedFilterPreset item) => item.name == preset.name)
          ..add(preset);
    _byKey[key] = list;
  }

  static void remove(String key, String name) {
    final List<SavedFilterPreset> list =
        List<SavedFilterPreset>.of(_byKey[key] ?? const <SavedFilterPreset>[])
          ..removeWhere((SavedFilterPreset item) => item.name == name);
    _byKey[key] = list;
  }

  static void clear() => _byKey.clear();
}

/// Row of removable active-filter chips, the active count and Reset.
class ContentFilterBar extends StatelessWidget {
  const ContentFilterBar({
    super.key,
    required this.filters,
    required this.onChanged,
    required this.onOpen,
    this.count,
    this.showOpenButton = true,
  });

  final ContentFilters filters;
  final ValueChanged<ContentFilters> onChanged;
  final VoidCallback onOpen;
  final int? count;

  /// See All already has the top-right Filters button; other surfaces keep the
  /// inline chip.
  final bool showOpenButton;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x2,
      ),
      child: Wrap(
        spacing: AppSpacing.x2,
        runSpacing: AppSpacing.x2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          if (showOpenButton)
            ActionChip(
              key: const ValueKey<String>('filter-open'),
              avatar: const Icon(Icons.tune_rounded, size: 16),
              label: Text(
                filters.activeCount == 0
                    ? 'Filters'
                    : 'Filters · ${filters.activeCount}',
              ),
              onPressed: onOpen,
            ),
          for (final FilterFacetId facet in FilterFacetId.values)
            for (final String value in filters.selectedValues(facet))
              InputChip(
                key: ValueKey<String>(
                  'filter-chip-${facet.name}-$value',
                ),
                label: Text(filterChipLabel(facet, value)),
                onDeleted: () => onChanged(filters.withoutValue(facet, value)),
              ),
          for (final String value in filters.excludedGenres)
            InputChip(
              key: ValueKey<String>('filter-chip-genre-not-$value'),
              avatar: const Icon(Icons.remove_circle_outline, size: 16),
              label: Text('Not $value'),
              onDeleted: () => onChanged(filters.clearGenre(value)),
            ),
          for (final String tag in filters.tags)
            InputChip(
              key: ValueKey<String>('filter-chip-tag-$tag'),
              label: Text('Tag · $tag'),
              onDeleted: () => onChanged(
                filters.copyWith(
                  tags: Set<String>.of(filters.tags)..remove(tag),
                ),
              ),
            ),
          for (final String source in filters.sources)
            InputChip(
              key: ValueKey<String>('filter-chip-source-$source'),
              label: Text('Source · $source'),
              onDeleted: () => onChanged(
                filters.copyWith(
                  sources: Set<String>.of(filters.sources)..remove(source),
                ),
              ),
            ),
          if (filters.length != LengthPreset.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-length'),
              label: Text('Length · ${filters.length.label}'),
              onDeleted: () => onChanged(
                filters.copyWith(length: LengthPreset.any),
              ),
            ),
          if (filters.contentLength != ContentLength.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-content-length'),
              label: Text('Length · ${filters.contentLength.label}'),
              onDeleted: () => onChanged(
                filters.copyWith(contentLength: ContentLength.any),
              ),
            ),
          if (filters.minimumScore > 0)
            InputChip(
              key: const ValueKey<String>('filter-chip-score'),
              label: Text(
                'Score · ${filters.minimumScore.toStringAsFixed(1)}+',
              ),
              onDeleted: () => onChanged(
                filters.copyWith(minimumScore: 0),
              ),
            ),
          if (filters.duration != DurationPreset.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-duration'),
              label: Text('Duration · ${filters.duration.label}'),
              onDeleted: () => onChanged(
                filters.copyWith(duration: DurationPreset.any),
              ),
            ),
          if (filters.release != ReleasePreset.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-year'),
              label: Text(
                filters.release == ReleasePreset.custom
                    ? 'Year · ${filters.fromYear ?? 1990}–'
                        '${filters.toYear ?? DateTime.now().year}'
                    : 'Year · ${filters.release.label}',
              ),
              onDeleted: () => onChanged(
                filters.copyWith(
                  release: ReleasePreset.any,
                  clearYears: true,
                ),
              ),
            ),
          if (filters.rating != RatingPreset.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-rating'),
              label: Text('Rating · ${filters.rating.label}'),
              onDeleted: () => onChanged(
                filters.copyWith(rating: RatingPreset.any),
              ),
            ),
          if (!filters.sort.isPopular)
            InputChip(
              key: const ValueKey<String>('filter-chip-sort'),
              label: Text('Sort · ${filters.sort.label}'),
              onDeleted: () => onChanged(
                filters.copyWith(sort: ContentSort.relevance),
              ),
            ),
          if (filters.isActive)
            TextButton(
              key: const ValueKey<String>('filter-reset-bar'),
              onPressed: () => onChanged(filters.cleared()),
              child: const Text('Reset'),
            ),
          if (count != null)
            Text(
              '$count ${count == 1 ? 'title' : 'titles'}',
              style: AppText.pill.copyWith(color: palette.textTertiary),
            ),
        ],
      ),
    );
  }
}

/// In-memory CR-39 persistence. Filters stay with their See All page for the
/// life of the process and are never written to disk, so a fresh start is a
/// predictable reset.
class ContentFilterSession {
  ContentFilterSession._();

  static final Map<String, ContentFilters> _byKey = <String, ContentFilters>{};

  static ContentFilters? read(String key) => _byKey[key];

  static void write(String key, ContentFilters filters) {
    _byKey[key] = filters;
  }

  static void reset([String? key]) {
    if (key == null) {
      _byKey.clear();
    } else {
      _byKey.remove(key);
    }
  }
}
