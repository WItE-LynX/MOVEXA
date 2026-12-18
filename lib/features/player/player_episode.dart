import 'playback_source.dart';

/// One row in the player's episode panel. Extension providers already return
/// the story blurb and a thumbnail per episode, so the panel can show real
/// content instead of inventing placeholder rows.
class PlayerEpisode {
  const PlayerEpisode({
    required this.number,
    required this.name,
    this.description,
    this.posterUrl,
  });

  /// Provider episode number when it supplied one, otherwise the 1-based
  /// position in the provider list.
  final int number;
  final String name;
  final String? description;
  final String? posterUrl;
}

/// The links needed to start one episode. Resolved lazily when the viewer taps
/// a row in the episode panel, so the list itself never blocks on the network.
class PlayerEpisodePlayback {
  const PlayerEpisodePlayback({
    required this.title,
    required this.sources,
    this.subtitles = const <PlaybackSubtitle>[],
    this.initialSourceIndex = 0,
  });

  final String title;
  final List<PlaybackSource> sources;
  final List<PlaybackSubtitle> subtitles;
  final int initialSourceIndex;
}
