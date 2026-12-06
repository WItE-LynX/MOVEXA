import 'package:flutter/material.dart';

import '../../features/catalogue/data/mock_catalogue.dart';
import '../theme/app_theme.dart';
import 'content_filters.dart';
import 'content_type.dart';

/// CR-60: the one universal filter sheet. Ten collapsible sections, one row
/// each with the current value, a live result count on Apply and removable
/// chips in the bar outside the sheet.
class FilterSheetV3 extends StatefulWidget {
  const FilterSheetV3({
    super.key,
    required this.initial,
    required this.entries,
    required this.type,
    this.remote = false,
  });

  final ContentFilters initial;
  final List<CatalogueEntry> entries;
  final ContentType? type;

  /// Batch A6 CR-74: live TMDB results cannot be filtered locally. The sheet
  /// keeps every canonical option visible and applies through the query layer.
  final bool remote;

  @override
  State<FilterSheetV3> createState() => _FilterSheetV3State();
}

class _FilterSheetV3State extends State<FilterSheetV3> {
  late ContentFilters _filters = widget.initial;
  late final ContentType? _type = _effectiveType();
  late final List<FilterFacet> _facets =
      buildFilterFacets(_type, widget.entries, includeEmpty: widget.remote);
  late final List<YearFacetOption> _years =
      buildYearFacet(widget.entries, includeEmpty: widget.remote);
  final Set<String> _expanded = <String>{};
  final TextEditingController _genreQuery = TextEditingController();
  final TextEditingController _languageQuery = TextEditingController();

  static const Map<String, Set<String>> _kindOrigins = <String, Set<String>>{
    'Anime (Japan)': <String>{'Japanese'},
    'Donghua (China)': <String>{'Chinese'},
    'Korean animation': <String>{'Korean'},
    'Western animation': <String>{'Hollywood and US', 'UK', 'Other'},
    'Manga': <String>{'Japanese'},
    'Manhwa': <String>{'Korean'},
    'Manhua': <String>{'Chinese'},
    'Comics': <String>{'Hollywood and US', 'UK', 'Other'},
    'Webcomic': <String>{'Japanese', 'Korean', 'Chinese', 'Other'},
    'Webtoon vertical': <String>{'Japanese', 'Korean', 'Chinese', 'Other'},
    'Light novel': <String>{'Japanese'},
    'Web novel': <String>{'Hollywood and US', 'UK', 'Other'},
    'Chinese web novel': <String>{'Chinese'},
    'Korean novel': <String>{'Korean'},
    'Western fiction': <String>{'Hollywood and US', 'UK', 'Other'},
  };

  @override
  void dispose() {
    _genreQuery.dispose();
    _languageQuery.dispose();
    super.dispose();
  }

  ContentType? _effectiveType() {
    if (widget.type != null) return widget.type;
    final Set<ContentType> types =
        widget.entries.map((CatalogueEntry entry) => entry.contentType).toSet();
    return types.length == 1 ? types.single : null;
  }

  FilterFacet? _facet(FilterFacetId id) {
    for (final FilterFacet facet in _facets) {
      if (facet.id == id) return facet;
    }
    return null;
  }

  void _update(ContentFilters next) => setState(() => _filters = next);

  void _toggleSection(String id) {
    setState(() {
      if (!_expanded.remove(id)) _expanded.add(id);
    });
  }

  Widget _section({
    required String id,
    required String label,
    required String summary,
    required Widget child,
    bool available = true,
  }) {
    if (!available) return const SizedBox.shrink();
    final bool expanded = _expanded.contains(id);
    return Container(
      key: ValueKey<String>('filter-section-$id'),
      margin: const EdgeInsets.only(bottom: AppSpacing.x2),
      decoration: BoxDecoration(
        color: AppPalette.of(context).surface2,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            key: ValueKey<String>('filter-section-toggle-$id'),
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => _toggleSection(id),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x3,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(label, style: AppText.overline),
                        const SizedBox(height: AppSpacing.x1),
                        Text(
                          summary,
                          style: AppText.caption.copyWith(
                            color: AppPalette.of(context).textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: AppDurations.fast,
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppDurations.fast,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.x4,
                      0,
                      AppSpacing.x4,
                      AppSpacing.x4,
                    ),
                    child: child,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _chips(List<Widget> children) {
    return Wrap(
      spacing: AppSpacing.x2,
      runSpacing: AppSpacing.x2,
      children: children,
    );
  }

  Widget _sortSection() {
    const List<ContentSort> options = <ContentSort>[
      ContentSort.popular,
      ContentSort.trending,
      ContentSort.rating,
      ContentSort.newest,
      ContentSort.az,
    ];
    final ContentSort selected =
        _filters.sort.isPopular ? ContentSort.popular : _filters.sort;
    return _section(
      id: 'sort',
      label: 'Sort by',
      summary: selected.label,
      child: _chips(<Widget>[
        for (final ContentSort sort in options)
          ChoiceChip(
            key: ValueKey<String>('filter-sort-${sort.name}'),
            label: Text(sort.label),
            selected: selected == sort,
            onSelected: (_) => _update(_filters.copyWith(sort: sort)),
          ),
      ]),
    );
  }

  Widget _yearSection() {
    final int currentYear = DateTime.now().year;
    final int firstYear = currentYear < 2026 ? currentYear : 2026;
    final List<int> years = <int>[
      for (int year = firstYear; year >= 1950; year--) year,
    ];
    final String summary = switch (_filters.release) {
      ReleasePreset.any => 'Any time',
      ReleasePreset.custom =>
        '${_filters.fromYear ?? 1950}–${_filters.toYear ?? currentYear}',
      _ => _filters.release.label,
    };
    return _section(
      id: 'year',
      label: 'Year',
      summary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _chips(<Widget>[
            ChoiceChip(
              key: const ValueKey<String>('filter-release-any'),
              label: const Text('Any time'),
              selected: _filters.release == ReleasePreset.any,
              onSelected: (_) => _update(
                _filters.copyWith(
                  release: ReleasePreset.any,
                  clearYears: true,
                ),
              ),
            ),
            for (final YearFacetOption option in _years)
              ChoiceChip(
                key: ValueKey<String>('filter-release-${option.preset.name}'),
                label: Text(option.label),
                selected: _filters.release == option.preset,
                onSelected: (_) => _update(
                  _filters.copyWith(
                    release: option.preset,
                    clearYears: true,
                  ),
                ),
              ),
          ]),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: const ValueKey<String>('filter-year-from'),
                  initialValue: _filters.fromYear ?? firstYear,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'From'),
                  items: <DropdownMenuItem<int>>[
                    for (final int year in years)
                      DropdownMenuItem<int>(
                        value: year,
                        child: Text('$year'),
                      ),
                  ],
                  onChanged: (int? value) {
                    if (value == null) return;
                    final int to = _filters.toYear ?? currentYear;
                    _update(
                      _filters.copyWith(
                        release: ReleasePreset.custom,
                        fromYear: value,
                        toYear: value > to ? value : to,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: const ValueKey<String>('filter-year-to'),
                  initialValue: _filters.toYear ?? currentYear,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'To'),
                  items: <DropdownMenuItem<int>>[
                    for (final int year in years)
                      DropdownMenuItem<int>(
                        value: year,
                        child: Text('$year'),
                      ),
                  ],
                  onChanged: (int? value) {
                    if (value == null) return;
                    final int from = _filters.fromYear ?? 1950;
                    _update(
                      _filters.copyWith(
                        release: ReleasePreset.custom,
                        fromYear: value < from ? value : from,
                        toYear: value,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusSection() {
    final FilterFacet? facet = _facet(FilterFacetId.status);
    if (facet == null) return const SizedBox.shrink();
    final Set<String> selected = _filters.statuses;
    return _section(
      id: 'status',
      label: 'Status',
      summary: selected.isEmpty ? 'Any status' : selected.join(', '),
      child: _chips(<Widget>[
        for (final FilterFacetOption option in facet.options)
          FilterChip(
            key: ValueKey<String>('filter-option-status-${option.value}'),
            label: Text(option.label),
            selected: selected.contains(option.value),
            onSelected: (_) => _update(
              _filters.toggleValue(FilterFacetId.status, option.value),
            ),
          ),
      ]),
    );
  }

  Widget _scoreSection() {
    final bool hasScores =
        widget.remote ||
        widget.entries.any((CatalogueEntry entry) => entry.title.rating > 0);
    final double value = _filters.minimumScore;
    return _section(
      id: 'score',
      label: 'Minimum score',
      summary: value <= 0 ? 'Any score' : '${value.toStringAsFixed(1)}+',
      available: hasScores,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Slider(
            key: const ValueKey<String>('filter-score-slider'),
            min: 0,
            max: 10,
            divisions: 20,
            value: value.clamp(0, 10),
            label: value <= 0 ? 'Any' : '${value.toStringAsFixed(1)}+',
            onChanged: (double next) => _update(
              _filters.copyWith(
                minimumScore: next,
                rating: RatingPreset.any,
              ),
            ),
          ),
          Text(
            value <= 0 ? 'Any score' : '${value.toStringAsFixed(1)} and above',
            style: AppText.caption.copyWith(
              color: AppPalette.of(context).textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _seasonSection() {
    final FilterFacet? facet = _facet(FilterFacetId.season);
    if (facet == null) return const SizedBox.shrink();
    final Set<String> selected = _filters.seasons;
    return _section(
      id: 'season',
      label: 'Season',
      summary: selected.isEmpty ? 'Any season' : selected.join(', '),
      child: _chips(<Widget>[
        for (final FilterFacetOption option in facet.options)
          FilterChip(
            key: ValueKey<String>('filter-option-season-${option.value}'),
            label: Text(option.label),
            selected: selected.contains(option.value),
            onSelected: (_) => _update(
              _filters.toggleValue(FilterFacetId.season, option.value),
            ),
          ),
      ]),
    );
  }

  Widget _formatSection() {
    final FilterFacet? facet = _facet(FilterFacetId.format);
    if (facet == null) return const SizedBox.shrink();
    final Set<String> selected = _filters.formats;
    return _section(
      id: 'format',
      label: 'Format',
      summary: selected.isEmpty ? 'Any format' : selected.join(', '),
      child: _chips(<Widget>[
        for (final FilterFacetOption option in facet.options)
          FilterChip(
            key: ValueKey<String>('filter-option-format-${option.value}'),
            label: Text(option.label),
            selected: selected.contains(option.value),
            onSelected: (_) => _update(
              _filters.toggleValue(FilterFacetId.format, option.value),
            ),
          ),
      ]),
    );
  }

  Widget _genreSection() {
    final FilterFacet? facet = _facet(FilterFacetId.genre);
    if (facet == null) return const SizedBox.shrink();
    final String query = _genreQuery.text.trim().toLowerCase();
    final List<FilterFacetOption> visible = facet.options
        .where(
          (FilterFacetOption option) =>
              query.isEmpty || option.label.toLowerCase().contains(query),
        )
        .toList(growable: false);
    final Set<String> selected = _filters.genres;
    return _section(
      id: 'genres',
      label: 'Genres',
      summary: selected.isEmpty ? 'Any genre' : selected.join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            key: const ValueKey<String>('filter-genre-search'),
            controller: _genreQuery,
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search_rounded, size: 18),
              hintText: 'Search genres',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.x3),
          _chips(<Widget>[
            for (final FilterFacetOption option in visible)
              FilterChip(
                key: ValueKey<String>(
                  'filter-option-genre-${option.value}',
                ),
                label: Text(option.label),
                selected: selected.contains(option.value),
                onSelected: (_) => _update(
                  _filters.toggleValue(FilterFacetId.genre, option.value),
                ),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _originalLanguageSection() {
    final FilterFacet? facet = _facet(FilterFacetId.originalLanguage);
    if (facet == null) return const SizedBox.shrink();
    final String query = _languageQuery.text.trim().toLowerCase();
    final List<FilterFacetOption> visible = facet.options
        .where(
          (FilterFacetOption option) =>
              query.isEmpty || option.label.toLowerCase().contains(query),
        )
        .toList(growable: false);
    final Set<String> selected = _filters.originalLanguages;
    return _section(
      id: 'original-language',
      label: 'Original language',
      summary: selected.isEmpty ? 'Any language' : selected.join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            key: const ValueKey<String>('filter-language-search'),
            controller: _languageQuery,
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search_rounded, size: 18),
              hintText: 'Search languages',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.x3),
          _chips(<Widget>[
            for (final FilterFacetOption option in visible)
              FilterChip(
                key: ValueKey<String>(
                  'filter-option-language-${option.value}',
                ),
                label: Text(option.label),
                selected: selected.contains(option.value),
                onSelected: (_) => _update(
                  _filters.toggleValue(
                    FilterFacetId.originalLanguage,
                    option.value,
                  ),
                ),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _languageSection() {
    final FilterFacet? facet = _facet(FilterFacetId.audio);
    if (facet == null) return const SizedBox.shrink();
    final Set<String> selected = _filters.audioLanguages;
    return _section(
      id: 'language',
      label: 'Language',
      summary: selected.isEmpty ? 'Any language' : selected.join(', '),
      child: _chips(<Widget>[
        for (final FilterFacetOption option in facet.options)
          FilterChip(
            key: ValueKey<String>('filter-option-audio-${option.value}'),
            label: Text(option.label),
            selected: selected.contains(option.value),
            onSelected: (_) => _update(
              _filters.toggleValue(FilterFacetId.audio, option.value),
            ),
          ),
      ]),
    );
  }

  Widget _countrySection() {
    final FilterFacet? facet = _facet(FilterFacetId.origin);
    if (facet == null) return const SizedBox.shrink();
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
    final FilterFacet? kindFacet = _facet(FilterFacetId.kind);
    return _section(
      id: 'country',
      label: 'Country',
      summary: selected.isEmpty ? 'Any country' : selected.join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (kindFacet != null) ...<Widget>[
            Text(
              'Kind',
              style: AppText.caption.copyWith(
                color: AppPalette.of(context).textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            _chips(<Widget>[
              for (final FilterFacetOption option in kindFacet.options)
                FilterChip(
                  key: ValueKey<String>(
                    'filter-option-kind-${option.value}',
                  ),
                  label: Text(option.label),
                  selected: _filters.kinds.contains(option.value),
                  onSelected: (_) => _update(_toggleKind(option.value)),
                ),
            ]),
            const SizedBox(height: AppSpacing.x3),
          ],
          _chips(<Widget>[
            for (final FilterFacetOption option in main)
              FilterChip(
                key: ValueKey<String>(
                  'filter-option-origin-${option.value}',
                ),
                label: Text(option.label),
                selected: selected.contains(option.value),
                onSelected: (_) => _update(_toggleOrigin(option.value)),
              ),
          ]),
          if (india.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            Text(
              'India region',
              style: AppText.caption.copyWith(
                color: AppPalette.of(context).textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            _chips(<Widget>[
              for (final FilterFacetOption option in india)
                FilterChip(
                  key: ValueKey<String>(
                    'filter-option-origin-${option.value}',
                  ),
                  label: Text(option.label),
                  selected: selected.contains(option.value),
                  onSelected: (_) => _update(_toggleOrigin(option.value)),
                ),
            ]),
          ],
        ],
      ),
    );
  }

  ContentFilters _toggleKind(String value) {
    if (_filters.kinds.contains(value)) {
      return _filters.copyWith(kinds: const <String>{});
    }
    final Set<String>? countries = _kindOrigins[value];
    return _filters.copyWith(
      kinds: <String>{value},
      origins: countries ?? _filters.origins,
    );
  }

  ContentFilters _toggleOrigin(String value) {
    final Set<String> next = Set<String>.of(_filters.origins);
    if (next.remove(value)) {
      return _filters.copyWith(origins: next);
    }
    if (value == 'India') {
      next.removeAll(kIndiaRegionValues);
    } else if (value.startsWith('India · ')) {
      next.remove('India');
    }
    next.add(value);
    Set<String> kinds = _filters.kinds;
    if (kinds.isNotEmpty) {
      final Set<String>? allowed = _kindOrigins[kinds.first];
      if (allowed != null && !allowed.contains(value)) {
        kinds = const <String>{};
      }
    }
    return _filters.copyWith(origins: next, kinds: kinds);
  }

  Widget _lengthSection() {
    final bool hasLength = widget.remote ||
        widget.entries.any(
          (CatalogueEntry entry) =>
              entry.title.episodes > 0 || entry.title.durationMinutes > 0,
        );
    return _section(
      id: 'length',
      label: 'Length',
      summary: _filters.contentLength == ContentLength.any
          ? 'Any length'
          : _filters.contentLength.label,
      available: hasLength,
      child: _chips(<Widget>[
        for (final ContentLength length in ContentLength.values)
          ChoiceChip(
            key: ValueKey<String>('filter-length-${length.name}'),
            label: Text(length.label),
            selected: _filters.contentLength == length,
            onSelected: (_) => _update(
              _filters.copyWith(contentLength: length),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey<String>('filter-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sortSection(),
        _yearSection(),
        _statusSection(),
        _scoreSection(),
        _seasonSection(),
        _formatSection(),
        _genreSection(),
        _originalLanguageSection(),
        _languageSection(),
        _countrySection(),
        _lengthSection(),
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
                child: Text(
                  widget.remote
                      ? 'Apply'
                      : 'Apply · ${applyContentFilters(widget.entries, _filters).length}',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
      ],
    );
  }
}
