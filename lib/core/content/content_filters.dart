import 'package:flutter/material.dart';

import '../../features/catalogue/data/mock_catalogue.dart';
import '../../features/home/models/home_models.dart';
import '../theme/app_theme.dart';
import '../ui/app_sheet.dart';
import 'title_language.dart';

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

/// Shared filter state for See All, Search, Genres and provider pages.
class ContentFilters {
  const ContentFilters({
    this.language,
    this.origin,
    this.release = ReleasePreset.any,
    this.fromYear,
    this.toYear,
    this.sort = ContentSort.relevance,
  });

  final String? language;
  final String? origin;
  final ReleasePreset release;
  final int? fromYear;
  final int? toYear;
  final ContentSort sort;

  bool get isActive =>
      language != null ||
      origin != null ||
      release != ReleasePreset.any ||
      sort != ContentSort.relevance;

  int get activeCount {
    int count = 0;
    if (language != null) count++;
    if (origin != null) count++;
    if (release != ReleasePreset.any) count++;
    if (sort != ContentSort.relevance) count++;
    return count;
  }

  ContentFilters copyWith({
    String? language,
    bool clearLanguage = false,
    String? origin,
    bool clearOrigin = false,
    ReleasePreset? release,
    int? fromYear,
    int? toYear,
    ContentSort? sort,
  }) {
    return ContentFilters(
      language: clearLanguage ? null : (language ?? this.language),
      origin: clearOrigin ? null : (origin ?? this.origin),
      release: release ?? this.release,
      fromYear: fromYear ?? this.fromYear,
      toYear: toYear ?? this.toYear,
      sort: sort ?? this.sort,
    );
  }

  ContentFilters cleared() => const ContentFilters();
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

List<CatalogueEntry> applyContentFilters(
  List<CatalogueEntry> entries,
  ContentFilters filters, {
  DateTime? now,
}) {
  final int currentYear = (now ?? DateTime.now()).year;
  final List<CatalogueEntry> result = entries.where((CatalogueEntry entry) {
    final MediaTitle title = entry.title;
    if (filters.language != null) {
      final String needle = filters.language!.toLowerCase();
      final bool matches = languagesFor(title, entry.contentType)
          .any((String value) => value.toLowerCase() == needle);
      if (!matches) return false;
    }
    if (filters.origin != null && title.origin != filters.origin) return false;
    if (!_inYearRange(title.releaseYear, filters, currentYear)) return false;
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

List<String> filterLanguagesFor(List<CatalogueEntry> entries) {
  final Set<String> values = <String>{};
  for (final CatalogueEntry entry in entries) {
    values.addAll(languagesFor(entry.title, entry.contentType));
  }
  final List<String> sorted = values.toList()..sort();
  return sorted;
}

List<String> filterOriginsFor(List<CatalogueEntry> entries) {
  final Set<String> values = <String>{
    for (final CatalogueEntry entry in entries) entry.title.origin,
  };
  final List<String> sorted = values.toList()..sort();
  return sorted;
}

/// Opens the shared CR-29 filter sheet. Returns null when dismissed.
Future<ContentFilters?> showContentFilterSheet(
  BuildContext context, {
  required ContentFilters initial,
  required List<CatalogueEntry> entries,
  String title = 'Filters',
}) {
  final List<String> languages = filterLanguagesFor(entries);
  final List<String> origins = filterOriginsFor(entries);
  final int currentYear = DateTime.now().year;

  return showAppSheet<ContentFilters>(
    context,
    title: title,
    glass: true,
    child: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        ContentFilters filters = initial;
        void update(ContentFilters next) {
          setState(() => filters = next);
          initial = next;
        }

        Widget section(String label, Widget child) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x4),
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

        Widget chips<T>({
          required List<T> values,
          required T? selected,
          required String Function(T value) label,
          required String Function(T value) key,
          required ValueChanged<T?> onSelected,
        }) {
          return Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final T value in values)
                ChoiceChip(
                  key: ValueKey<String>(key(value)),
                  label: Text(label(value)),
                  selected: selected == value,
                  onSelected: (bool active) =>
                      onSelected(active ? value : null),
                ),
            ],
          );
        }

        return Column(
          key: const ValueKey<String>('filter-sheet'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (languages.isNotEmpty)
              section(
                'Language',
                chips<String>(
                  values: languages,
                  selected: filters.language,
                  label: (String value) => value,
                  key: (String value) => 'filter-language-$value',
                  onSelected: (String? value) => update(
                    value == null
                        ? filters.copyWith(clearLanguage: true)
                        : filters.copyWith(language: value),
                  ),
                ),
              ),
            if (origins.isNotEmpty)
              section(
                'Origin',
                chips<String>(
                  values: origins,
                  selected: filters.origin,
                  label: (String value) => value,
                  key: (String value) => 'filter-origin-$value',
                  onSelected: (String? value) => update(
                    value == null
                        ? filters.copyWith(clearOrigin: true)
                        : filters.copyWith(origin: value),
                  ),
                ),
              ),
            section(
              'Release date',
              chips<ReleasePreset>(
                values: ReleasePreset.values,
                selected: filters.release,
                label: (ReleasePreset value) => value.label,
                key: (ReleasePreset value) => 'filter-release-${value.name}',
                onSelected: (ReleasePreset? value) => update(
                  filters.copyWith(release: value ?? ReleasePreset.any),
                ),
              ),
            ),
            if (filters.release == ReleasePreset.custom)
              section(
                'Year range',
                Column(
                  children: <Widget>[
                    RangeSlider(
                      key: const ValueKey<String>('filter-year-range'),
                      min: 1990,
                      max: currentYear.toDouble(),
                      divisions: currentYear - 1990,
                      values: RangeValues(
                        (filters.fromYear ?? 1990).toDouble(),
                        (filters.toYear ?? currentYear).toDouble(),
                      ),
                      onChanged: (RangeValues values) => update(
                        filters.copyWith(
                          fromYear: values.start.round(),
                          toYear: values.end.round(),
                        ),
                      ),
                    ),
                    Text(
                      '${filters.fromYear ?? 1990} – '
                      '${filters.toYear ?? currentYear}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            section(
              'Sort',
              chips<ContentSort>(
                values: ContentSort.values,
                selected: filters.sort,
                label: (ContentSort value) => value.label,
                key: (ContentSort value) => 'filter-sort-${value.name}',
                onSelected: (ContentSort? value) => update(
                  filters.copyWith(sort: value ?? ContentSort.relevance),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey<String>('filter-reset'),
                    onPressed: () => update(const ContentFilters()),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('filter-apply'),
                    onPressed: () => Navigator.of(context).pop(filters),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
          ],
        );
      },
    ),
  );
}

/// Row of removable active-filter chips plus the button that reopens the sheet.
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
          if (filters.language != null)
            InputChip(
              key: const ValueKey<String>('filter-chip-language'),
              label: Text(filters.language!),
              onDeleted: () =>
                  onChanged(filters.copyWith(clearLanguage: true)),
            ),
          if (filters.origin != null)
            InputChip(
              key: const ValueKey<String>('filter-chip-origin'),
              label: Text(filters.origin!),
              onDeleted: () => onChanged(filters.copyWith(clearOrigin: true)),
            ),
          if (filters.release != ReleasePreset.any)
            InputChip(
              key: const ValueKey<String>('filter-chip-release'),
              label: Text(filters.release.label),
              onDeleted: () => onChanged(
                filters.copyWith(release: ReleasePreset.any),
              ),
            ),
          if (filters.sort != ContentSort.relevance)
            InputChip(
              key: const ValueKey<String>('filter-chip-sort'),
              label: Text(filters.sort.label),
              onDeleted: () =>
                  onChanged(filters.copyWith(sort: ContentSort.relevance)),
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
