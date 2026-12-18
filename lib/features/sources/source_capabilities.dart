import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/settings/app_settings.dart';
import '../player/playback_source.dart';
import 'extension_host.dart';
import 'source_models.dart';

/// What one installed source was actually seen offering.
///
/// The numbers are observations, never guesses: episode sub/dub counts come
/// from `loadMedia`, audio labels from link names and subtitle languages from
/// the extension's subtitle list. A source with no observations stays at zero
/// and keeps its manual position instead of being ranked on invented data.
class SourceCapability {
  const SourceCapability({
    this.audioLanguages = const <String>{},
    this.subtitleLanguages = const <String>{},
    this.subEpisodes = 0,
    this.dubEpisodes = 0,
  });

  final Set<String> audioLanguages;
  final Set<String> subtitleLanguages;
  final int subEpisodes;
  final int dubEpisodes;

  bool get measured =>
      audioLanguages.isNotEmpty ||
      subtitleLanguages.isNotEmpty ||
      subEpisodes > 0 ||
      dubEpisodes > 0;

  /// Audio counts more than subtitles: a source with a second audio track is
  /// more useful than one with one extra subtitle file. Dubbed episodes add a
  /// small bonus so a source that advertises dubs outranks one that does not
  /// when their language counts tie.
  int get score =>
      audioLanguages.length * 4 +
      subtitleLanguages.length * 3 +
      (dubEpisodes > 0 ? 2 : 0) +
      (subEpisodes > 0 ? 1 : 0);

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'audio': audioLanguages.toList()..sort(),
      'subs': subtitleLanguages.toList()..sort(),
      'subEpisodes': subEpisodes,
      'dubEpisodes': dubEpisodes,
    };
  }

  static SourceCapability fromJson(Object? raw) {
    if (raw is! Map) return const SourceCapability();
    return SourceCapability(
      audioLanguages: _strings(raw['audio']),
      subtitleLanguages: _strings(raw['subs']),
      subEpisodes: _int(raw['subEpisodes']),
      dubEpisodes: _int(raw['dubEpisodes']),
    );
  }

  SourceCapability merge(SourceCapability other) {
    return SourceCapability(
      audioLanguages: <String>{...audioLanguages, ...other.audioLanguages},
      subtitleLanguages: <String>{
        ...subtitleLanguages,
        ...other.subtitleLanguages,
      },
      subEpisodes:
          subEpisodes > other.subEpisodes ? subEpisodes : other.subEpisodes,
      dubEpisodes:
          dubEpisodes > other.dubEpisodes ? dubEpisodes : other.dubEpisodes,
    );
  }

  static Set<String> _strings(Object? raw) {
    if (raw is! List) return <String>{};
    return <String>{
      for (final Object? value in raw)
        if (value is String && value.isNotEmpty) value,
    };
  }

  static int _int(Object? raw) => raw is num ? raw.toInt() : 0;
}

/// Persists [SourceCapability] per source id.
class SourceCapabilityStore {
  const SourceCapabilityStore(this.settings);

  final AppSettingsController settings;

  static const String _prefix = 'sources.capability.';
  static const String _titleAudioPrefix = 'sources.title.audio.';

  /// Parsed `sources.title.audio.*` lists keyed by the exact stored JSON.
  /// Poster grids read this twice per badge on every rebuild; decoding the
  /// same string over and over was pure UI-thread overhead. A changed pref
  /// produces a new string and therefore a cache miss.
  static final Map<String, Set<String>> _audioCache = <String, Set<String>>{};

  static Set<String> _parseAudio(String raw) {
    final Set<String>? cached = _audioCache[raw];
    if (cached != null) return cached;
    Set<String> parsed;
    try {
      parsed = Set<String>.unmodifiable(SourceCapability._strings(jsonDecode(raw)));
    } catch (_) {
      parsed = const <String>{};
    }
    if (_audioCache.length >= 512) _audioCache.clear();
    _audioCache[raw] = parsed;
    return parsed;
  }

  /// Bumped whenever one title's learned audio languages change. Poster
  /// language badges listen to this so a completed background scan updates the
  /// top-right pill without rebuilding the whole Home feed.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  SourceCapability read(SourceEntry source) {
    final String raw = settings.getPref<String>('$_prefix${source.id}', '');
    if (raw.isEmpty) return const SourceCapability();
    try {
      return SourceCapability.fromJson(jsonDecode(raw));
    } catch (_) {
      return const SourceCapability();
    }
  }

  void write(SourceEntry source, SourceCapability value) {
    settings.setPrefStringQuiet(
      '$_prefix${source.id}',
      jsonEncode(value.toJson()),
    );
  }

  /// Reads the audio languages installed sources have actually returned for
  /// this title (keyed by metadata title id or normalized title name).
  Set<String> audioForTitle(String titleId) {
    final String key = _titleAudioKey(titleId);
    if (key.isEmpty) return const <String>{};
    final String raw = settings.getPref<String>('$_titleAudioPrefix$key', '');
    if (raw.isEmpty) return const <String>{};
    return _parseAudio(raw);
  }

  void recordTitleAudio(String titleId, Set<String> audio) {
    if (audio.isEmpty) return;
    final String key = _titleAudioKey(titleId);
    if (key.isEmpty) return;
    final Set<String> existing = audioForTitle(key);
    final Set<String> merged = <String>{...existing, ...audio};
    if (setEquals(existing, merged)) return;
    settings.setPrefStringQuiet(
      '$_titleAudioPrefix$key',
      jsonEncode(merged.toList()..sort()),
    );
    revision.value++;
  }

  /// Reads the loaded title's sub/dub episode counts. These are the same
  /// numbers used for the Sub/Dub filters; older native builds that
  /// omit them fall back to the per-episode `dub` label.
  ///
  /// Episode labels such as `Hindi Dub` are also real language observations, so
  /// they feed the per-title audio record immediately. This lets the detail
  /// language menu and the poster HINDI badge discover a source language before
  /// the viewer has played an episode.
  void recordMedia(
    SourceEntry source,
    ExtensionMedia media, {
    String? titleId,
  }) {
    int subs = media.subCount ?? 0;
    int dubs = media.dubCount ?? 0;
    if (subs == 0 && dubs == 0) {
      for (final ExtensionEpisode episode in media.episodes) {
        final String label = (episode.dub ?? '').toLowerCase();
        if (label.contains('dub')) {
          dubs++;
        } else if (label.contains('sub')) {
          subs++;
        }
      }
    }
    final Set<String> audio = <String>{
      for (final ExtensionEpisode episode in media.episodes)
        if ((episode.dub ?? '').trim().isNotEmpty)
          ...audioLanguagesFromText(episode.dub),
    };
    if (audio.isNotEmpty) {
      recordTitleAudio(media.name, audio);
      if (titleId != null && titleId.trim().isNotEmpty) {
        recordTitleAudio(titleId, audio);
      }
    }
    if (audio.isEmpty && subs == 0 && dubs == 0) return;
    write(
      source,
      read(source).merge(
        SourceCapability(
          audioLanguages: audio,
          subEpisodes: subs,
          dubEpisodes: dubs,
        ),
      ),
    );
  }

  /// Learns the audio and subtitle languages a source returned for an episode.
  void recordLinks(
    SourceEntry source,
    List<ExtensionLink> links,
    List<ExtensionSubtitle> subtitles, {
    String? titleId,
  }) {
    final Set<String> audio = <String>{
      for (final ExtensionLink link in links)
        ...audioLanguagesFromText(link.name),
    };
    final Set<String> subs = <String>{
      for (final ExtensionSubtitle subtitle in subtitles)
        if (canonicalLanguage(subtitle.lang) != null)
          canonicalLanguage(subtitle.lang)!,
    };
    if (titleId != null) recordTitleAudio(titleId, audio);
    if (audio.isEmpty && subs.isEmpty) return;
    write(
      source,
      read(source).merge(
        SourceCapability(
          audioLanguages: audio,
          subtitleLanguages: subs,
        ),
      ),
    );
  }

  void clear(SourceEntry source) {
    settings.setPrefStringQuiet('$_prefix${source.id}', '');
  }
}

/// Stable, filesystem-safe preference key for per-title observations.
String _titleAudioKey(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Collects every known audio word in a link name (`Hindi + English Audio`).
Set<String> audioLanguagesFromText(String? text) {
  if (text == null || text.trim().isEmpty) return <String>{};
  final String lower = text.toLowerCase();
  final Set<String> result = <String>{};
  for (final String word in PlaybackSource.audioWords) {
    final String normalized = word.toLowerCase();
    // `Dub`/`Sub` are formats, not languages, and `Original` does not name one.
    if (normalized == 'dub' ||
        normalized == 'sub' ||
        normalized == 'original') {
      continue;
    }
    final String escaped = RegExp.escape(normalized);
    if (RegExp('(^|[^a-z])$escaped([^a-z]|\$)').hasMatch(lower)) {
      result.add(normalized);
    }
  }
  return result;
}

/// Audio languages a source tags directly in a result name, such as
/// `Clayface [Hindi]`, `Demon Slayer [Hindi] S1-S5` or `Tamil Dub`.
///
/// Only bracketed tags and explicit dub/audio phrases count. A title like
/// `Hindi Medium` is not a language claim, so it stays empty.
Set<String> taggedAudioLanguages(String? text) {
  if (text == null || text.trim().isEmpty) return <String>{};
  final String lower = text.toLowerCase();
  final Set<String> result = <String>{};
  for (final RegExpMatch match
      in RegExp(r'[\[\(\{]([^\]\)\}]*)[\]\)\}]').allMatches(lower)) {
    result.addAll(audioLanguagesFromText(match.group(1)));
  }
  // Some extensions write `Hindi Dub` without brackets.
  for (final RegExpMatch match in RegExp(
    r'(?:^|[^a-z])([a-z]+)\s*(?:dub(?:bed)?|audio)',
  ).allMatches(lower)) {
    result.addAll(audioLanguagesFromText(match.group(0)));
  }
  return result;
}

const Map<String, String> _languageAliases = <String, String>{
  'en': 'english',
  'eng': 'english',
  'hi': 'hindi',
  'hin': 'hindi',
  'ta': 'tamil',
  'tam': 'tamil',
  'te': 'telugu',
  'tel': 'telugu',
  'ml': 'malayalam',
  'mal': 'malayalam',
  'kn': 'kannada',
  'kan': 'kannada',
  'bn': 'bengali',
  'ben': 'bengali',
  'mr': 'marathi',
  'mar': 'marathi',
  'pa': 'punjabi',
  'pan': 'punjabi',
  'gu': 'gujarati',
  'guj': 'gujarati',
  'ur': 'urdu',
  'urd': 'urdu',
  'ja': 'japanese',
  'jpn': 'japanese',
  'ko': 'korean',
  'kor': 'korean',
  'zh': 'chinese',
  'zho': 'chinese',
  'chi': 'chinese',
  'es': 'spanish',
  'spa': 'spanish',
  'pt': 'portuguese',
  'por': 'portuguese',
  'fr': 'french',
  'fra': 'french',
  'fre': 'french',
  'de': 'german',
  'deu': 'german',
  'ger': 'german',
  'it': 'italian',
  'ita': 'italian',
  'ar': 'arabic',
  'ara': 'arabic',
  'ru': 'russian',
  'rus': 'russian',
  'tr': 'turkish',
  'tur': 'turkish',
  'id': 'indonesian',
  'ind': 'indonesian',
  'th': 'thai',
  'tha': 'thai',
  'vi': 'vietnamese',
  'vie': 'vietnamese',
  'ms': 'malay',
  'msa': 'malay',
  'may': 'malay',
};

/// Lowercases an extension language label and folds ISO codes to names.
///
/// Languages are only counted when the extension actually supplies them, so
/// this is deduplication rather than a claim about what a source offers.
String? canonicalLanguage(String? raw) {
  if (raw == null) return null;
  String value = raw.toLowerCase().trim();
  if (value.isEmpty) return null;
  value = value
      .replaceAll(RegExp(r'[\[\]\(\)\{\}]'), ' ')
      .replaceAll(RegExp(r'\b(forced|sdh|cc|full|default)\b'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (value.isEmpty) return null;
  return _languageAliases[value] ?? value;
}
