import 'package:flutter/material.dart';

import '../../features/catalogue/data/mock_catalogue.dart';
import '../../features/home/models/home_models.dart';
import '../theme/app_theme.dart';
import '../ui/app_sheet.dart';
import 'content_type.dart';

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
  relevance('Relevance'),
  newest('Newest'),
  rating('Rating'),
  az('A to Z');

  const ContentSort(this.label);

  final String label;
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

/// The multi-select facets. Year, rating and sort are deliberately not here:
/// they are single choices and get their own controls.
enum FilterFacetId {
  kind,
  format,
  origin,
  audio,
  genre,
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

/// Immutable filter state shared by See All, Search, Genres and provider pages.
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
    this.colours = const <String>{},
    this.statuses = const <String>{},
    this.demographics = const <String>{},
    this.seasons = const <String>{},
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
  final Set<String> colours;
  final Set<String> statuses;
  final Set<String> demographics;
  final Set<String> seasons;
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
    if (release != ReleasePreset.any) count++;
    if (rating != RatingPreset.any) count++;
    if (sort != ContentSort.relevance) count++;
    return count;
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
        return copyWith(genres: values);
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
    Set<String>? colours,
    Set<String>? statuses,
    Set<String>? demographics,
    Set<String>? seasons,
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
      colours: colours ?? this.colours,
      statuses: statuses ?? this.statuses,
      demographics: demographics ?? this.demographics,
      seasons: seasons ?? this.seasons,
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
        if (title.format == 'Movie' || title.format == 'Series') {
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
      if (type != ContentType.movieTv) return const <String>{};
      return _originValues(title);
    case FilterFacetId.audio:
      if (!_isWatching(type)) return const <String>{};
      return title.dubLanguages.toSet();
    case FilterFacetId.genre:
      return title.genres.toSet();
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
      return const <String>{'Airing', 'Finished', 'Upcoming'}.contains(status)
          ? <String>{status}
          : const <String>{};
    case ContentType.manga:
    case ContentType.novel:
      return const <String>{'Ongoing', 'Completed', 'Hiatus'}.contains(status)
          ? <String>{status}
          : const <String>{};
    case ContentType.movieTv:
      return const <String>{};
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
        FilterFacetId.origin,
        FilterFacetId.audio,
        FilterFacetId.genre,
      ];
    case ContentType.anime:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.format,
        FilterFacetId.status,
        FilterFacetId.season,
        FilterFacetId.audio,
        FilterFacetId.genre,
      ];
    case ContentType.manga:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.colour,
        FilterFacetId.status,
        FilterFacetId.demographic,
        FilterFacetId.genre,
      ];
    case ContentType.novel:
      return const <FilterFacetId>[
        FilterFacetId.kind,
        FilterFacetId.status,
        FilterFacetId.genre,
      ];
    case null:
      return const <FilterFacetId>[FilterFacetId.genre];
  }
}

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
        return const <String>['Movie', 'Series'];
      }
      if (type == ContentType.anime) {
        return const <String>['TV', 'Movie', 'OVA or ONA', 'Special'];
      }
      return const <String>[];
    case FilterFacetId.origin:
      if (type != ContentType.movieTv) return const <String>[];
      return const <String>[
        'Hollywood and US',
        'UK',
        'India',
        'India · Hindi',
        'India · South Indian',
        'India · Other Indian',
        'Korean',
        'Japanese',
        'Chinese',
        'Thai',
        'Spanish',
        'French',
        'German',
        'Turkish',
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
      return values.toList()..sort();
    case FilterFacetId.colour:
      return type == ContentType.manga
          ? const <String>['Black and white', 'Full colour']
          : const <String>[];
    case FilterFacetId.status:
      switch (type) {
        case ContentType.anime:
          return const <String>['Airing', 'Finished', 'Upcoming'];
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
  List<CatalogueEntry> entries,
) {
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
      if (count == 0) continue;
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
      return 'Origin';
    case FilterFacetId.audio:
      return 'Audio language (dubs)';
    case FilterFacetId.genre:
      return 'Genre';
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
}) {
  final int currentYear = (now ?? DateTime.now()).year;
  final List<YearFacetOption> options = <YearFacetOption>[];
  for (final ReleasePreset preset in ReleasePreset.values) {
    if (preset == ReleasePreset.any || preset == ReleasePreset.custom) continue;
    final int count = entries.where((CatalogueEntry entry) {
      final ContentFilters probe = ContentFilters(release: preset);
      return _inYearRange(entry.title.releaseYear, probe, currentYear);
    }).length;
    if (count == 0) continue;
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
    if (!_inYearRange(entry.title.releaseYear, filters, currentYear)) {
      return false;
    }
    if (filters.rating != RatingPreset.any &&
        entry.title.rating < filters.rating.minimum) {
      return false;
    }
    return true;
  }).toList();

  switch (filters.sort) {
    case ContentSort.relevance:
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
      return 'Origin · $value';
    case FilterFacetId.audio:
      return 'Audio · $value';
    case FilterFacetId.genre:
      return 'Genre · $value';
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
}) {
  return showAppSheet<ContentFilters>(
    context,
    title: title,
    glass: true,
    child: _FilterSheetBody(
      initial: initial,
      entries: entries,
      type: type,
    ),
  );
}

class _FilterSheetBody extends StatefulWidget {
  const _FilterSheetBody({
    required this.initial,
    required this.entries,
    required this.type,
  });

  final ContentFilters initial;
  final List<CatalogueEntry> entries;
  final ContentType? type;

  @override
  State<_FilterSheetBody> createState() => _FilterSheetBodyState();
}

class _FilterSheetBodyState extends State<_FilterSheetBody> {
  late ContentFilters _filters = widget.initial;
  late final ContentType? _type = _effectiveType();
  late final List<FilterFacet> _facets =
      buildFilterFacets(_type, widget.entries);
  late final List<YearFacetOption> _years = buildYearFacet(widget.entries);
  late final List<RatingFacetOption> _ratings =
      buildRatingFacet(widget.entries);

  ContentType? _effectiveType() {
    if (widget.type != null) return widget.type;
    final Set<ContentType> types =
        widget.entries.map((CatalogueEntry entry) => entry.contentType).toSet();
    return types.length == 1 ? types.single : null;
  }

  void _update(ContentFilters next) {
    setState(() => _filters = next);
  }

  Widget _section(String label, Widget child, {String? keyName}) {
    return Padding(
      key: keyName == null ? null : ValueKey<String>(keyName),
      padding: const EdgeInsets.only(bottom: AppSpacing.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: AppText.overline),
          const SizedBox(height: AppSpacing.x2),
          child,
        ],
      ),
    );
  }

  Widget _multiFacet(FilterFacet facet) {
    if (facet.isOrigin) return _originFacet(facet);
    return _section(
      facet.label,
      Wrap(
        spacing: AppSpacing.x2,
        runSpacing: AppSpacing.x2,
        children: <Widget>[
          for (final FilterFacetOption option in facet.options)
            FilterChip(
              key: ValueKey<String>(
                'filter-option-${facet.id.name}-${option.value}',
              ),
              label: Text('${option.label} · ${option.count}'),
              selected: _filters.selectedValues(facet.id).contains(
                    option.value,
                  ),
              onSelected: (_) =>
                  _update(_filters.toggleValue(facet.id, option.value)),
            ),
        ],
      ),
      keyName: 'filter-facet-${facet.id.name}',
    );
  }

  Widget _originFacet(FilterFacet facet) {
    final List<FilterFacetOption> main = facet.options
        .where(
          (FilterFacetOption option) => !option.value.startsWith('India · '),
        )
        .toList(growable: false);
    final List<FilterFacetOption> india = facet.options
        .where(
          (FilterFacetOption option) => option.value.startsWith('India · '),
        )
        .toList(growable: false);
    final Set<String> selected = _filters.origins;
    final int asianCount = main
        .where(
          (FilterFacetOption option) =>
              kAsianOriginValues.contains(option.value),
        )
        .fold(0, (int sum, FilterFacetOption option) => sum + option.count);
    final bool asianSelected =
        kAsianOriginValues.every((String value) => selected.contains(value));

    return _section(
      facet.label,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              FilterChip(
                key: const ValueKey<String>('filter-origin-asian'),
                avatar: const Icon(Icons.public_rounded, size: 16),
                label: Text('Asian · $asianCount'),
                selected: asianSelected,
                onSelected: (_) {
                  final Set<String> next = Set<String>.of(selected);
                  if (asianSelected) {
                    next.removeAll(kAsianOriginValues);
                  } else {
                    next
                      ..addAll(kAsianOriginValues)
                      ..removeAll(kIndiaRegionValues);
                  }
                  _update(_filters.copyWith(origins: next));
                },
              ),
              for (final FilterFacetOption option in main)
                FilterChip(
                  key: ValueKey<String>(
                    'filter-option-origin-${option.value}',
                  ),
                  label: Text('${option.label} · ${option.count}'),
                  selected: selected.contains(option.value),
                  onSelected: (_) => _update(
                    _toggleOrigin(option.value),
                  ),
                ),
            ],
          ),
          if (india.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            Text(
              'India region',
              style: AppText.caption.copyWith(
                color: AppPalette.of(context).textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: <Widget>[
                for (final FilterFacetOption option in india)
                  FilterChip(
                    key: ValueKey<String>(
                      'filter-option-origin-${option.value}',
                    ),
                    label: Text('${option.label} · ${option.count}'),
                    selected: selected.contains(option.value),
                    onSelected: (_) => _update(
                      _toggleOrigin(option.value),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      keyName: 'filter-facet-origin',
    );
  }

  ContentFilters _toggleOrigin(String value) {
    final Set<String> next = Set<String>.of(_filters.origins);
    if (next.remove(value)) {
      return _filters.copyWith(origins: next);
    }
    if (value == 'India') {
      // The parent means every India region, so drop narrower choices.
      next.removeAll(kIndiaRegionValues);
    } else if (value.startsWith('India · ')) {
      // A region is narrower than its parent. Keep the chip unambiguous.
      next.remove('India');
    }
    next.add(value);
    return _filters.copyWith(origins: next);
  }

  Widget _yearFacet() {
    final int currentYear = DateTime.now().year;
    return _section(
      'Year',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>('filter-release-any'),
                label: const Text('Any time'),
                selected: _filters.release == ReleasePreset.any,
                onSelected: (_) => _update(
                  _filters.copyWith(release: ReleasePreset.any),
                ),
              ),
              for (final YearFacetOption option in _years)
                ChoiceChip(
                  key: ValueKey<String>(
                    'filter-release-${option.preset.name}',
                  ),
                  label: Text('${option.label} · ${option.count}'),
                  selected: _filters.release == option.preset,
                  onSelected: (_) => _update(
                    _filters.copyWith(release: option.preset),
                  ),
                ),
              ChoiceChip(
                key: const ValueKey<String>('filter-release-custom'),
                label: const Text('Custom range'),
                selected: _filters.release == ReleasePreset.custom,
                onSelected: (_) => _update(
                  _filters.copyWith(release: ReleasePreset.custom),
                ),
              ),
            ],
          ),
          if (_filters.release == ReleasePreset.custom) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            RangeSlider(
              key: const ValueKey<String>('filter-year-range'),
              min: 1990,
              max: currentYear.toDouble(),
              divisions: currentYear - 1990,
              values: RangeValues(
                (_filters.fromYear ?? 1990).toDouble(),
                (_filters.toYear ?? currentYear).toDouble(),
              ),
              onChanged: (RangeValues values) => _update(
                _filters.copyWith(
                  fromYear: values.start.round(),
                  toYear: values.end.round(),
                ),
              ),
            ),
            Text(
              '${_filters.fromYear ?? 1990} – '
              '${_filters.toYear ?? currentYear}',
              style: AppText.caption,
            ),
          ],
        ],
      ),
      keyName: 'filter-facet-year',
    );
  }

  Widget _ratingFacet() {
    return _section(
      'Rating',
      Wrap(
        spacing: AppSpacing.x2,
        runSpacing: AppSpacing.x2,
        children: <Widget>[
          ChoiceChip(
            key: const ValueKey<String>('filter-rating-any'),
            label: const Text('Any rating'),
            selected: _filters.rating == RatingPreset.any,
            onSelected: (_) => _update(
              _filters.copyWith(rating: RatingPreset.any),
            ),
          ),
          for (final RatingFacetOption option in _ratings)
            ChoiceChip(
              key: ValueKey<String>('filter-rating-${option.rating.name}'),
              label: Text('${option.label} · ${option.count}'),
              selected: _filters.rating == option.rating,
              onSelected: (_) => _update(
                _filters.copyWith(rating: option.rating),
              ),
            ),
        ],
      ),
      keyName: 'filter-facet-rating',
    );
  }

  Widget _sortFacet() {
    return _section(
      'Sort',
      Wrap(
        spacing: AppSpacing.x2,
        runSpacing: AppSpacing.x2,
        children: <Widget>[
          for (final ContentSort sort in ContentSort.values)
            ChoiceChip(
              key: ValueKey<String>('filter-sort-${sort.name}'),
              label: Text(sort.label),
              selected: _filters.sort == sort,
              onSelected: (_) => _update(_filters.copyWith(sort: sort)),
            ),
        ],
      ),
      keyName: 'filter-facet-sort',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey<String>('filter-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final FilterFacet facet in _facets) _multiFacet(facet),
        _yearFacet(),
        _ratingFacet(),
        _sortFacet(),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                key: const ValueKey<String>('filter-reset'),
                onPressed: () => _update(const ContentFilters()),
                child: const Text('Reset'),
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: FilledButton(
                key: const ValueKey<String>('filter-apply'),
                onPressed: () => Navigator.of(context).pop(_filters),
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
      ],
    );
  }
}

/// Row of removable active-filter chips, the active count and Reset.
class ContentFilterBar extends StatelessWidget {
  const ContentFilterBar({
    super.key,
    required this.filters,
    required this.onChanged,
    required this.onOpen,
    this.count,
  });

  final ContentFilters filters;
  final ValueChanged<ContentFilters> onChanged;
  final VoidCallback onOpen;
  final int? count;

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
          if (filters.sort != ContentSort.relevance)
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
