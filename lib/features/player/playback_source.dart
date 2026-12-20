import 'package:flutter/foundation.dart';

/// One resolved playback address handed to the player.
///
/// Extensions resolve a ladder of mirrors for an episode (different formats,
/// audio languages and qualities). The player keeps the whole ladder so the
/// Sources / Quality / Audio sheets can switch without leaving playback.
@immutable
class PlaybackSource {
  const PlaybackSource({
    required this.url,
    required this.name,
    this.headers = const <String, String>{},
    this.quality,
    this.audio,
    this.format,
    this.isDash = false,
    this.isHls = false,
    this.isM3u8 = false,
    this.referer,
  });

  final String url;
  final String name;
  final Map<String, String> headers;
  final String? quality;
  final String? audio;
  final String? format;
  final bool isDash;
  final bool isHls;

  /// Kept for callers that already used the extension field name.
  final bool isM3u8;
  final String? referer;

  String get qualityLabel => normalizeQuality(quality) ?? 'Auto';

  String get audioLabel =>
      normalizeAudio(audio) ?? inferAudio(name) ?? 'Original';

  String get formatLabel {
    if (isDash) return 'DASH';
    if (isM3u8 || isHls) return 'HLS';
    final String? explicit = format?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit.toUpperCase();
    final String lower = url.toLowerCase();
    if (lower.contains('.m3u8')) return 'HLS';
    if (lower.contains('.mpd')) return 'DASH';
    return 'MP4';
  }

  /// `1080p · HLS · Hindi` — compact quality, format and audio summary.
  String get detailLabel => <String>[
        qualityLabel,
        formatLabel,
        audioLabel,
      ].where((String value) => value.isNotEmpty).join(' · ');

  /// Stable key used by the checkmark in the pickers.
  String get identity => '$url|$qualityLabel|$audioLabel|$formatLabel';

  Map<String, String> get requestHeaders => <String, String>{
        ...headers,
        if (referer != null && referer!.isNotEmpty) 'Referer': referer!,
      };

  /// First ladder entry that has not failed yet, or -1 when every entry was
  /// tried. The player uses this to move a dead mirror out of the way without
  /// asking the viewer to open the Sources sheet.
  static int firstUntriedIndex(
    List<PlaybackSource> sources,
    Set<String> tried,
  ) {
    for (int index = 0; index < sources.length; index++) {
      if (!tried.contains(sources[index].identity)) return index;
    }
    return -1;
  }

  /// Picks the source closest to the preferred quality, preferring the same
  /// audio language. Used by “Auto resolve” and by the audio/quality sheets.
  static int bestMatchIndex(
    List<PlaybackSource> sources, {
    String? audio,
    String? quality,
  }) {
    if (sources.isEmpty) return -1;
    final String wantedAudio = audio == null ? '' : normalizeAudio(audio) ?? '';
    final int wantedHeight = heightOf(quality) ?? 0;
    int bestIndex = 0;
    int bestScore = -1 << 30;
    for (int index = 0; index < sources.length; index++) {
      final PlaybackSource source = sources[index];
      int score = 0;
      if (wantedAudio.isNotEmpty) {
        if (source.audioLabel.toLowerCase() != wantedAudio.toLowerCase()) {
          score -= 1000;
        } else {
          score += 200;
        }
      }
      final int height = heightOf(source.qualityLabel) ?? 0;
      if (wantedHeight > 0 && height > 0) {
        score -= (height - wantedHeight).abs();
      } else {
        score += height ~/ 10;
      }
      if (source.formatLabel == 'HLS') score += 1;
      if (score > bestScore) {
        bestScore = score;
        bestIndex = index;
      }
    }
    return bestIndex;
  }

  /// Short label for the quality picker: a 2160p source is simply "4K".
  static String qualityDisplay(String label) {
    final int? height = heightOf(label);
    return height != null && height >= 2000 ? '4K' : label;
  }

  /// Best native 4K mirror, preferring the audio track already in use.
  /// Returns -1 when the ladder has no 2160p source; callers must not silently
  /// pretend that a 1080p stream was upscaled.
  static int bestUhdIndex(
    List<PlaybackSource> sources, {
    String? audio,
  }) {
    final String wantedAudio = audio == null ? '' : normalizeAudio(audio) ?? '';
    int bestIndex = -1;
    int bestScore = -1 << 30;
    for (int index = 0; index < sources.length; index++) {
      final PlaybackSource source = sources[index];
      final int height = heightOf(source.qualityLabel) ?? 0;
      if (height < 2000) continue;
      int score = height;
      if (wantedAudio.isNotEmpty &&
          source.audioLabel.toLowerCase() == wantedAudio.toLowerCase()) {
        score += 10000;
      }
      if (score > bestScore) {
        bestScore = score;
        bestIndex = index;
      }
    }
    return bestIndex;
  }

  /// Highest quality first; unknown qualities last.
  static List<String> qualityLadder(List<PlaybackSource> sources) {
    final Set<String> seen = <String>{};
    final List<String> values = <String>[];
    for (final PlaybackSource source in sources) {
      final String label = source.qualityLabel;
      if (seen.add(label)) values.add(label);
    }
    values.sort((String a, String b) {
      final int ah = heightOf(a) ?? 0;
      final int bh = heightOf(b) ?? 0;
      return bh.compareTo(ah);
    });
    return values;
  }

  /// Audio languages in the order the extension returned them.
  static List<String> audioTracks(List<PlaybackSource> sources) {
    final Set<String> seen = <String>{};
    final List<String> values = <String>[];
    for (final PlaybackSource source in sources) {
      final String label = source.audioLabel;
      if (seen.add(label.toLowerCase())) values.add(label);
    }
    return values;
  }

  static String? normalizeQuality(String? raw) {
    if (raw == null) return null;
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final RegExpMatch? match = RegExp(r'(\d{3,4})').firstMatch(trimmed);
    if (match == null) return trimmed;
    return '${match.group(1)}p';
  }

  static int? heightOf(String? quality) {
    if (quality == null) return null;
    final String lower = quality.toLowerCase();
    if (lower.contains('4k') || lower.contains('uhd')) return 2160;
    final RegExpMatch? match = RegExp(r'(\d{3,4})').firstMatch(quality);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static String? normalizeAudio(String? raw) {
    if (raw == null) return null;
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  static const List<String> audioWords = <String>[
    'Original',
    'English',
    'Hindi',
    'Tamil',
    'Telugu',
    'Malayalam',
    'Kannada',
    'Bengali',
    'Marathi',
    'Punjabi',
    'Gujarati',
    'Urdu',
    'Japanese',
    'Korean',
    'Chinese',
    'Mandarin',
    'Cantonese',
    'Spanish',
    'Portuguese',
    'French',
    'German',
    'Italian',
    'Arabic',
    'Russian',
    'Turkish',
    'Indonesian',
    'Thai',
    'Vietnamese',
    'Dub',
    'Sub',
  ];

  /// Best-effort audio label from a link name (`... Hindi Audio`,
  /// `... Original Audio`). Extensions do not send a dedicated field today.
  static String? inferAudio(String? text) {
    if (text == null) return null;
    final String lower = text.toLowerCase();
    for (final String word in audioWords) {
      final String escaped = RegExp.escape(word.toLowerCase());
      final String pattern = '(^|[^a-z])$escaped([^a-z]|\$)';
      if (RegExp(pattern).hasMatch(lower)) {
        return word;
      }
    }
    return null;
  }

  static PlaybackSource? fromJson(Map<String, Object?> map) {
    final Object? url = map['url'];
    if (url is! String || url.isEmpty) return null;
    final Map<String, String> headers = <String, String>{};
    final Object? rawHeaders = map['headers'];
    if (rawHeaders is Map) {
      rawHeaders.forEach((Object? key, Object? value) {
        if (key is String && value is String) headers[key] = value;
      });
    }
    return PlaybackSource(
      url: url,
      name: map['name'] is String ? map['name']! as String : 'Video',
      headers: headers,
      quality: map['quality'] is String ? map['quality']! as String : null,
      audio: map['audio'] is String ? map['audio']! as String : null,
      format: map['format'] is String ? map['format']! as String : null,
      isDash: map['isDash'] == true,
      isHls: map['isHls'] == true,
      isM3u8: map['isM3u8'] == true,
      referer: map['referer'] is String ? map['referer']! as String : null,
    );
  }
}

@immutable
class PlaybackSubtitle {
  const PlaybackSubtitle({required this.url, this.lang});

  final String url;
  final String? lang;

  String get label {
    final String? value = lang?.trim();
    if (value == null || value.isEmpty) return 'Subtitle track';
    return value;
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'url': url,
        'lang': lang,
      };

  static PlaybackSubtitle? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? url = raw['url'];
    if (url is! String || url.trim().isEmpty) return null;
    final Object? lang = raw['lang'];
    return PlaybackSubtitle(
      url: url,
      lang: lang is String && lang.trim().isNotEmpty ? lang : null,
    );
  }
}
