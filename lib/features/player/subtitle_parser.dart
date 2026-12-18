/// Minimal SRT/VTT parser for user-picked subtitle files.
///
/// Local only: no download, no encoding detection beyond UTF-8 and no network.
class SubtitleCue {
  const SubtitleCue({
    required this.start,
    required this.end,
    required this.text,
  });

  final Duration start;
  final Duration end;
  final String text;

  bool isActive(Duration position, {Duration offset = Duration.zero}) {
    final Duration shifted = position - offset;
    return shifted >= start && shifted < end;
  }
}

class SubtitleParser {
  const SubtitleParser._();

  static List<SubtitleCue> parse(String raw) {
    final String normalized = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceFirst('\uFEFF', '');
    final List<SubtitleCue> cues = <SubtitleCue>[];
    for (final String block in normalized.split(RegExp(r'\n{2,}'))) {
      final List<String> lines = block
          .split('\n')
          .map((String line) => line.trimRight())
          .toList(growable: false);
      if (lines.isEmpty) continue;
      int timingIndex = lines.indexWhere((String line) => line.contains('-->'));
      if (timingIndex < 0) continue;
      final List<String> range = lines[timingIndex].split('-->');
      if (range.length != 2) continue;
      final Duration? start = _time(range[0].trim());
      final Duration? end = _time(range[1].trim().split(' ').first);
      if (start == null || end == null || end <= start) continue;
      final String text = lines
          .skip(timingIndex + 1)
          .join('\n')
          .replaceAll(RegExp(r'<[^>]+>'), '')
          .trim();
      if (text.isEmpty) continue;
      cues.add(SubtitleCue(start: start, end: end, text: text));
    }
    cues.sort((SubtitleCue a, SubtitleCue b) => a.start.compareTo(b.start));
    return cues;
  }

  static Duration? _time(String value) {
    final String normalized = value.replaceAll(',', '.');
    final List<String> parts = normalized.split(':');
    if (parts.length < 2 || parts.length > 3) return null;
    final double seconds = double.tryParse(parts.removeLast()) ?? -1;
    final int minutes = int.tryParse(parts.removeLast()) ?? -1;
    final int hours =
        parts.isEmpty ? 0 : int.tryParse(parts.removeLast()) ?? -1;
    if (seconds < 0 || minutes < 0 || hours < 0) return null;
    return Duration(
      hours: hours,
      minutes: minutes,
      milliseconds: (seconds * 1000).round(),
    );
  }

  static SubtitleCue? activeAt(
    List<SubtitleCue> cues,
    Duration position, {
    Duration offset = Duration.zero,
  }) {
    for (final SubtitleCue cue in cues) {
      if (cue.isActive(position, offset: offset)) return cue;
    }
    return null;
  }

  static String format(Duration value, {bool remaining = false}) {
    final int total = value.inSeconds.clamp(0, 359999);
    final int hours = total ~/ 3600;
    final int minutes = (total % 3600) ~/ 60;
    final int seconds = total % 60;
    final String mm = minutes.toString().padLeft(2, '0');
    final String ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mm:$ss';
    return '$minutes:$ss';
  }
}
