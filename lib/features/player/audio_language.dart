import 'package:media_kit/media_kit.dart';

import '../sources/source_capabilities.dart';

/// ISO 639-2/B codes libmpv/containers write in stream metadata, keyed by the
/// canonical lower-case English language name.
const Map<String, String> _isoCodeByName = <String, String>{
  'english': 'eng',
  'hindi': 'hin',
  'tamil': 'tam',
  'telugu': 'tel',
  'malayalam': 'mal',
  'kannada': 'kan',
  'bengali': 'ben',
  'marathi': 'mar',
  'punjabi': 'pan',
  'gujarati': 'guj',
  'urdu': 'urd',
  'japanese': 'jpn',
  'korean': 'kor',
  'chinese': 'chi',
  'mandarin': 'chi',
  'cantonese': 'chi',
  'spanish': 'spa',
  'portuguese': 'por',
  'french': 'fre',
  'german': 'ger',
  'italian': 'ita',
  'arabic': 'ara',
  'russian': 'rus',
  'turkish': 'tur',
  'indonesian': 'ind',
  'thai': 'tha',
  'vietnamese': 'vie',
  'malay': 'may',
  'nepali': 'nep',
  'sinhala': 'sin',
  'swahili': 'swa',
  'dutch': 'dut',
  'polish': 'pol',
  'persian': 'per',
  'filipino': 'fil',
  'tagalog': 'tgl',
  'odia': 'ori',
  'assamese': 'asm',
  'bhojpuri': 'bho',
};

/// Names libmpv also accepts in `alang` but whose codes differ from the
/// default `name -> code` mapping (e.g. Cantonese often arrives as `yue`).
const Map<String, String> _extraCodesByName = <String, String>{
  'cantonese': 'yue',
};

const Set<String> _nonLanguageLabels = <String>{
  'auto',
  'original',
  'none',
  'default',
  'dub',
  'sub',
  'dubbed',
  'subbed',
};

/// Chooses the audio preference: an explicit manual pick, then the language a
/// download was saved with, then the player-wide default. Blank values are
/// skipped; `Auto` means no specific language preference.
String resolvePreferredAudio({
  String? manual,
  String? downloaded,
  String? playerDefault,
}) {
  for (final String? candidate in <String?>[
    manual,
    downloaded,
    playerDefault,
  ]) {
    final String value = candidate?.trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  return 'Auto';
}

/// Canonical lower-case language names extracted from [raw].
///
/// Accepts full names (`Hindi`), display labels (`Hindi Dub`), ISO 639-1 and
/// 639-2 codes (`hi`, `hin`). Format words such as `Original`, `Auto`, `Dub`
/// and `Sub` carry no language and return an empty set.
Set<String> audioLanguageNames(String? raw) {
  if (raw == null || raw.trim().isEmpty) return <String>{};
  final Set<String> names = <String>{};
  for (final String word in audioLanguagesFromText(raw)) {
    if (!_nonLanguageLabels.contains(word)) names.add(word);
  }
  final String? canonical = canonicalLanguage(raw);
  if (canonical != null &&
      canonical.isNotEmpty &&
      !_nonLanguageLabels.contains(canonical)) {
    if (_isoCodeByName.containsKey(canonical) ||
        _extraCodesByName.containsKey(canonical)) {
      names.add(canonical);
    } else if (names.isEmpty) {
      names.add(canonical);
    }
  }
  return names;
}

/// Best ISO code for [raw] that mpv understands (`Hindi` / `hin` -> `hin`).
String? audioIsoCode(String? raw) {
  for (final String name in audioLanguageNames(raw)) {
    final String? extra = _extraCodesByName[name];
    if (extra != null) return extra;
    final String? code = _isoCodeByName[name];
    if (code != null) return code;
  }
  return null;
}

/// Display label for an mpv audio track: its title, then its language, then a
/// numbered fallback.
String audioTrackLabel(AudioTrack track, {int? index}) {
  final String? title = track.title?.trim();
  if (title != null && title.isNotEmpty) return title;
  final String? language = track.language?.trim();
  if (language != null && language.isNotEmpty) return language;
  return index == null ? 'Audio track' : 'Audio ${index + 1}';
}

/// Picks the embedded audio track that matches [preferred].
///
/// mpv's own `auto`/`no` pseudo tracks are ignored. Exact ISO-code matches
/// win over name-only matches, and the first tied track is kept so playback
/// order stays stable.
AudioTrack? pickAudioTrack(List<AudioTrack> tracks, String? preferred) {
  final Set<String> wantedNames = audioLanguageNames(preferred);
  final String? wantedCode = audioIsoCode(preferred);
  if (wantedNames.isEmpty && wantedCode == null) return null;
  AudioTrack? best;
  int bestScore = 0;
  for (final AudioTrack track in tracks) {
    if (track.id == 'auto' || track.id == 'no') continue;
    int score = 0;
    final Set<String> trackNames = <String>{
      ...audioLanguageNames(track.language),
      ...audioLanguageNames(track.title),
    };
    final String? trackCode =
        audioIsoCode(track.language) ?? audioIsoCode(track.title);
    if (wantedCode != null && trackCode == wantedCode) score += 2;
    if (trackNames.intersection(wantedNames).isNotEmpty) score += 1;
    if (score > bestScore) {
      bestScore = score;
      best = track;
    }
  }
  return best;
}
