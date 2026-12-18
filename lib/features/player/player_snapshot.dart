import 'dart:ui';

/// A cheap, immutable snapshot of the media_kit player state used by the
/// existing player widgets. libmpv emits position updates many times per
/// second; copying only the fields the UI needs keeps those rebuilds small.
class PlayerSnapshot {
  const PlayerSnapshot({
    this.isInitialized = false,
    this.isBuffering = false,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.size = Size.zero,
  });

  final bool isInitialized;
  final bool isBuffering;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Size size;

  double get aspectRatio =>
      size.width <= 0 || size.height <= 0 ? 0 : size.width / size.height;
}
