import '../player/playback_source.dart';
import 'extension_host.dart';

/// Converts one extension link into the player's source model.
PlaybackSource playbackSourceFromLink(ExtensionLink link) {
  final String lower = link.url.toLowerCase();
  return PlaybackSource(
    url: link.url,
    name: link.name,
    headers: link.headers,
    quality: link.quality,
    audio: PlaybackSource.inferAudio(link.name),
    format: link.type,
    isDash: link.isDash || lower.contains('.mpd'),
    isHls: link.isM3u8 || lower.contains('.m3u8'),
    isM3u8: link.isM3u8,
    referer: link.referer,
  );
}

List<PlaybackSource> playbackSourcesFromLinks(List<ExtensionLink> links) {
  return <PlaybackSource>[
    for (final ExtensionLink link in links)
      if (link.isPlayable) playbackSourceFromLink(link),
  ];
}

List<PlaybackSubtitle> playbackSubtitlesFromLinks(
  List<ExtensionSubtitle> subtitles,
) {
  return <PlaybackSubtitle>[
    for (final ExtensionSubtitle subtitle in subtitles)
      PlaybackSubtitle(url: subtitle.url, lang: subtitle.lang),
  ];
}
