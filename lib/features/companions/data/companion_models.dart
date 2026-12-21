import 'dart:io';

import 'package:flutter/material.dart';

/// File name used for one sprite frame inside a companion package.
String companionFrameFileName(int frame) =>
    'frame${frame.toString().padLeft(2, '0')}.png';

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

/// One open-eye box in source-canvas pixels, used for the blink overlay.
@immutable
class CompanionEye {
  const CompanionEye(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;
}

/// The used-pixel rectangle of one source frame, in canvas pixels.
@immutable
class CompanionRect {
  const CompanionRect(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  double get centerX => left + width * 0.5;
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
    this.isDefault = false,
    required this.canvas,
    required this.previewFrame,
    required this.frameCount,
    required this.clips,
    this.poseLabels = const <String, String>{},
    this.eyes = const <int, List<CompanionEye>>{},
    this.frameRects = const <int, CompanionRect>{},
    this.skin = 0xFFFDEAE4,
    this.lash = 0xFF5A3542,
    this.importedDirectory,
  });

  final String id;
  final String name;
  final String source;
  final String tagline;

  /// ARGB colour from the supplied accent hex.
  final int accent;
  final int order;

  /// Sassy is the default and opens the gallery first; the flag only selects
  /// that default.
  final bool isDefault;
  final int canvas;
  final int previewFrame;
  final int frameCount;
  final Map<String, CompanionClip> clips;

  /// Optional pose-menu label overrides supplied by a companion pack.
  final Map<String, String> poseLabels;

  /// Supplied open-eye boxes by source frame number.
  final Map<int, List<CompanionEye>> eyes;

  /// Supplied used-pixel rectangles by source frame number.
  final Map<int, CompanionRect> frameRects;

  /// Supplied skin and lash colours used by the blink overlay.
  final int skin;
  final int lash;

  /// App-private folder holding an imported companion's frames. Built-in
  /// companions keep this null and load their frames from the asset bundle.
  final String? importedDirectory;

  bool get isImported => importedDirectory != null;

  Color get accentColor => Color(accent);
  Color get skinColor => Color(skin);
  Color get lashColor => Color(lash);

  CompanionClip get idle => clip('idle');

  CompanionClip clip(String name) => clips[name] ?? clips['idle']!;

  String poseLabel(String key, String fallback) => poseLabels[key] ?? fallback;

  List<CompanionEye> eyesFor(int frame) =>
      eyes[frame] ?? const <CompanionEye>[];

  CompanionRect? frameRect(int frame) => frameRects[frame];

  /// Horizontal correction in source-canvas pixels: the Godot renderer centres
  /// each frame's used rectangle instead of the full transparent canvas, which
  /// stops walking frames from popping sideways.
  double frameShift(int frame) {
    final CompanionRect? rect = frameRects[frame];
    if (rect == null) return 0;
    return canvas * 0.5 - rect.centerX;
  }

  bool get canBlink => eyes.isNotEmpty;

  String frameAsset(int frame) =>
      'assets/companions/$id/${companionFrameFileName(frame)}';

  String get previewAsset => frameAsset(previewFrame);

  /// Runtime image source: bundled assets for built-ins, app-private files for
  /// imported companions. [decodePx] bounds the decoded square like the old
  /// `cacheWidth`/`cacheHeight` pair.
  ImageProvider<Object> frameImage(int frame, {int? decodePx}) {
    final ImageProvider<Object> base = isImported
        ? FileImage(
            File(
              '$importedDirectory${Platform.pathSeparator}frames'
              '${Platform.pathSeparator}${companionFrameFileName(frame)}',
            ),
          )
        : AssetImage(frameAsset(frame));
    if (decodePx == null || decodePx <= 0) return base;
    return ResizeImage(
      base,
      width: decodePx,
      height: decodePx,
      policy: ResizeImagePolicy.fit,
    );
  }

  ImageProvider<Object> previewImage({int? decodePx}) =>
      frameImage(previewFrame, decodePx: decodePx);

  /// Human-readable frame source used in error reporting.
  String frameSource(int frame) => isImported
      ? '$id/frames/${companionFrameFileName(frame)}'
      : frameAsset(frame);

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
