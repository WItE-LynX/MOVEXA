import 'package:flutter/material.dart';

/// One named clip from a supplied companion package.
///
/// The artwork is a frame sequence on a shared transparent canvas. `hold`
/// means the last frame stays on screen instead of looping, matching the
/// supplied metadata (for example the box pose).
@immutable
class CompanionClip {
  const CompanionClip({
    required this.frames,
    required this.fps,
    this.hold = false,
    this.scale = 1.0,
    this.y = 0.0,
  });

  final List<int> frames;
  final double fps;
  final bool hold;
  final double scale;
  final double y;

  bool get isStill => frames.length <= 1;
}

/// Immutable metadata for one supplied companion.
@immutable
class CompanionSeed {
  const CompanionSeed({
    required this.id,
    required this.name,
    required this.source,
    required this.tagline,
    required this.accent,
    required this.order,
    required this.free,
    required this.tokenPrice,
    required this.canvas,
    required this.previewFrame,
    required this.frameCount,
    required this.clips,
  });

  final String id;
  final String name;
  final String source;
  final String tagline;

  /// ARGB colour from the supplied accent hex.
  final int accent;
  final int order;
  final bool free;
  final int tokenPrice;
  final int canvas;
  final int previewFrame;
  final int frameCount;
  final Map<String, CompanionClip> clips;

  Color get accentColor => Color(accent);

  CompanionClip get idle => clip('idle');

  CompanionClip clip(String name) => clips[name] ?? clips['idle']!;

  String frameAsset(int frame) =>
      'assets/companions/$id/frame${frame.toString().padLeft(2, '0')}.png';

  String get previewAsset => frameAsset(previewFrame);

  /// Every distinct frame used by any clip, in ascending order.
  List<int> get usedFrames {
    final Set<int> frames = <int>{};
    for (final CompanionClip clip in clips.values) {
      frames.addAll(clip.frames);
    }
    frames.add(previewFrame);
    return frames.toList()..sort();
  }
}
