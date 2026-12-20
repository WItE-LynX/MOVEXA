import 'dart:math' as math;

import '../sources/extension_host.dart';
import '../sources/source_capabilities.dart' show audioLanguagesFromText;

/// Delivery format of one extension link.
enum DownloadLinkFormat { progressive, hls, dash }

class DownloadLinkChoice {
  const DownloadLinkChoice({required this.link, required this.format});

  final ExtensionLink link;
  final DownloadLinkFormat format;

  bool get isDash => format == DownloadLinkFormat.dash;
  bool get isHls => format == DownloadLinkFormat.hls;
}

/// Picks the best extension link for an offline download.
///
/// Quality wins first (so a 1080p pick is not silently replaced by a 480p
/// mirror), format breaks ties (progressive > HLS > DASH), and DRM links are
/// never offered because they cannot be saved. Unlike playback this does not
/// prefer HLS blindly: DASH is downloaded segment-by-segment for real, so it
/// no longer produces a tiny manifest file.
DownloadLinkChoice? pickDownloadLink(
  List<ExtensionLink> links, {
  String? quality,
  String? audio,
}) {
  final List<DownloadLinkChoice> candidates = <DownloadLinkChoice>[];
  for (final ExtensionLink link in links) {
    if (!link.isPlayable) continue;
    if ((link.drmKid ?? '').trim().isNotEmpty ||
        (link.drmKey ?? '').trim().isNotEmpty) {
      continue;
    }
    final DownloadLinkFormat? format = downloadFormatOf(link);
    if (format == null) continue;
    candidates.add(DownloadLinkChoice(link: link, format: format));
  }
  if (candidates.isEmpty) return null;

  final int? wanted = _heightOf(quality);
  final String? wantedAudio = _audioOf(audio);
  DownloadLinkChoice best = candidates.first;
  int bestScore = -1 << 30;
  for (final DownloadLinkChoice candidate in candidates) {
    final int score = _score(candidate, wanted, wantedAudio);
    if (score > bestScore) {
      bestScore = score;
      best = candidate;
    }
  }
  return best;
}

/// Parses a link's real delivery format. `null` means the address is not a
/// plain video stream (torrent, magnet, text answer, unknown protocol).
DownloadLinkFormat? downloadFormatOf(ExtensionLink link) {
  final String url = link.url.toLowerCase();
  if (url.startsWith('magnet:') || url.contains('.torrent')) return null;
  final String path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
  final String type = (link.type ?? '').toLowerCase();
  if (link.isDash ||
      path.endsWith('.mpd') ||
      url.contains('.mpd?') ||
      type.contains('dash')) {
    return DownloadLinkFormat.dash;
  }
  if (link.isM3u8 ||
      path.endsWith('.m3u8') ||
      url.contains('.m3u8?') ||
      type.contains('hls') ||
      type.contains('m3u8')) {
    return DownloadLinkFormat.hls;
  }
  if (path.endsWith('.mp4') ||
      path.endsWith('.mkv') ||
      path.endsWith('.webm') ||
      path.endsWith('.m4v') ||
      type.contains('video') ||
      type.contains('infer')) {
    return DownloadLinkFormat.progressive;
  }
  // Extension links without an extension are common; treat http(s) as a
  // progressive file rather than dropping it.
  return link.url.toLowerCase().startsWith('http')
      ? DownloadLinkFormat.progressive
      : null;
}

int _score(
  DownloadLinkChoice candidate,
  int? wantedHeight,
  String? wantedAudio,
) {
  final int height =
      _heightOf(candidate.link.quality) ?? _heightOf(candidate.link.name) ?? 0;
  int score;
  if (wantedHeight != null) {
    if (height > 0) {
      final int delta = (height - wantedHeight).abs();
      score = 100000 - delta * 100;
      // At the same distance prefer the track that does not overshoot the
      // requested height (smaller file, same perceived quality).
      if (height <= wantedHeight) score += 25;
    } else {
      // An unlabelled mirror is a last resort when a height was requested.
      score = 1000;
    }
  } else {
    // Auto: higher resolution wins, capped at 1080p so a 4K mirror does not
    // silently start a multi-gigabyte download.
    score = height > 0 ? math.min(height, 1080) * 100 : 0;
  }
  if (wantedAudio != null) {
    final Set<String> languages = audioLanguagesFromText(
      '${candidate.link.name} ${candidate.link.quality ?? ''}',
    );
    // A real language match outranks resolution: picking Hindi should not
    // hand the viewer an English 1080p file instead.
    if (languages.contains(wantedAudio)) score += 100000;
  }
  switch (candidate.format) {
    case DownloadLinkFormat.progressive:
      score += 3;
      break;
    case DownloadLinkFormat.hls:
      score += 2;
      break;
    case DownloadLinkFormat.dash:
      score += 1;
      break;
  }
  return score;
}

int? _heightOf(String? value) {
  if (value == null) return null;
  final RegExpMatch? match = RegExp(r'(\d{3,4})').firstMatch(value);
  final int? height = int.tryParse(match?.group(1) ?? '');
  return height != null && height >= 144 ? height : null;
}

String? _audioOf(String? audio) {
  final String? value = audio?.toLowerCase().trim();
  if (value == null || value.isEmpty) return null;
  if (value == 'all' || value == 'auto' || value == 'original') return null;
  return value;
}
