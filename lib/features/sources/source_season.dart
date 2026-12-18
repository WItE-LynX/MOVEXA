/// Season parsing shared by matching and the detail page.
///
/// Kept free of imports so both the resolver and the season mapper can use it
/// without a dependency cycle.
final RegExp _wordSeason = RegExp(
  r'\bseason\s*(\d{1,2})\b',
  caseSensitive: false,
);
final RegExp _ordinalSeason = RegExp(
  r'\b(\d{1,2})(?:st|nd|rd|th)\s+season\b',
  caseSensitive: false,
);
final RegExp _romanSuffix = RegExp(
  r'(?:^|\s)(II|III|IV|VI|VII|VIII|IX|XI|XII|XIII|XIV|XV)$',
);

const Map<String, int> _romanValues = <String, int>{
  'II': 2,
  'III': 3,
  'IV': 4,
  'VI': 6,
  'VII': 7,
  'VIII': 8,
  'IX': 9,
  'XI': 11,
  'XII': 12,
  'XIII': 13,
  'XIV': 14,
  'XV': 15,
};

/// The explicit season marker in any spelling of [titles], or null when the
/// title does not advertise one.
///
/// Handles `Season 3`, `3rd Season` and a trailing roman numeral (`... III`).
/// One-letter roman numerals are ignored on purpose: a trailing `I` or `V` is
/// far more likely to be part of the title than a season claim.
int? seasonNumberFromTitles(Iterable<String?> titles) {
  for (final String? raw in titles) {
    final String title = (raw ?? '').trim();
    if (title.isEmpty) continue;
    final RegExpMatch? word = _wordSeason.firstMatch(title);
    final RegExpMatch? ordinal = _ordinalSeason.firstMatch(title);
    final int? number = int.tryParse(
      word?.group(1) ?? ordinal?.group(1) ?? '',
    );
    if (number != null) return number;
    final RegExpMatch? roman = _romanSuffix.firstMatch(title.toUpperCase());
    final int? value = _romanValues[roman?.group(1) ?? ''];
    if (value != null) return value;
  }
  return null;
}

/// [title] with a trailing season marker removed, or [title] unchanged when it
/// has none. Sequel pages (`Mob Psycho 100 III`) are often catalogued by
/// providers under the base title plus a range (`Mob Psycho 100 S1-S3`), so the
/// base spelling is worth one extra source search.
String baseTitleWithoutSeason(String title) {
  final String trimmed = title.trim();
  if (trimmed.isEmpty) return trimmed;
  final RegExpMatch? word = _wordSeason.firstMatch(trimmed);
  final RegExpMatch? ordinal = _ordinalSeason.firstMatch(trimmed);
  final RegExpMatch? marker = word ?? ordinal;
  if (marker != null) {
    final String base =
        '${trimmed.substring(0, marker.start)} ${trimmed.substring(marker.end)}'
            .trim();
    if (base.isNotEmpty) return base;
  }
  final RegExpMatch? roman = _romanSuffix.firstMatch(trimmed.toUpperCase());
  if (roman != null) {
    final String base = trimmed.substring(0, roman.start).trim();
    if (base.isNotEmpty) return base;
  }
  return trimmed;
}

/// Lowercase roman numerals for suffix stripping on normalized title keys.
const Map<int, String> romanSeasonSuffixes = <int, String>{
  2: 'ii',
  3: 'iii',
  4: 'iv',
  6: 'vi',
  7: 'vii',
  8: 'viii',
  9: 'ix',
  11: 'xi',
  12: 'xii',
  13: 'xiii',
  14: 'xiv',
  15: 'xv',
};
