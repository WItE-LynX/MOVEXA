import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'player_settings.dart';

/// Bundled Anime4K v4.0.1 shaders and the runtime copy libmpv reads.
///
/// The assets are registered under `assets/shaders/anime4k/`. Android cannot
/// hand an asset key to libmpv, so the first playback copies the preset chains
/// into `getApplicationSupportDirectory()/shaders/anime4k` and the player
/// applies those native paths through mpv's `glsl-shaders` property.
class Anime4kShaders {
  const Anime4kShaders._();

  static const String assetRoot = 'assets/shaders/anime4k';

  /// Anime4K v4.0.1 "Mode A (Fast)" chain from GLSL_Instructions.md.
  static const List<String> fast = <String>[
    'Anime4K_Clamp_Highlights.glsl',
    'Anime4K_Restore_CNN_M.glsl',
    'Anime4K_Upscale_CNN_x2_M.glsl',
    'Anime4K_AutoDownscalePre_x2.glsl',
    'Anime4K_AutoDownscalePre_x4.glsl',
    'Anime4K_Upscale_CNN_x2_S.glsl',
  ];

  /// Anime4K v4.0.1 "Mode B (HQ)" chain: soft restore + VL upscale. Heavy on a
  /// mobile GPU, so it is opt-in and the sheet recommends Mode A first.
  static const List<String> quality = <String>[
    'Anime4K_Clamp_Highlights.glsl',
    'Anime4K_Restore_CNN_Soft_VL.glsl',
    'Anime4K_Upscale_CNN_x2_VL.glsl',
    'Anime4K_AutoDownscalePre_x2.glsl',
    'Anime4K_AutoDownscalePre_x4.glsl',
    'Anime4K_Upscale_CNN_x2_M.glsl',
  ];

  static Future<Directory>? _ready;

  static List<String> filesFor(PlayerAiUpscale mode) {
    switch (mode) {
      case PlayerAiUpscale.fast:
        return fast;
      case PlayerAiUpscale.quality:
        return quality;
      case PlayerAiUpscale.off:
        return const <String>[];
    }
  }

  /// Returns mpv's separator for a string-list option. Android/Linux use `:`;
  /// Windows uses `;`. Absolute paths contain neither on Android.
  static String separator() => Platform.isWindows ? ';' : ':';

  static Future<Directory> ensureExtracted() => _ready ??= _extract();

  static Future<Directory> _extract() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory target = Directory(
      '${support.path}${Platform.pathSeparator}shaders'
      '${Platform.pathSeparator}anime4k',
    );
    await target.create(recursive: true);
    final Set<String> names = <String>{...fast, ...quality};
    for (final String name in names) {
      final File file = File(
        '${target.path}${Platform.pathSeparator}$name',
      );
      if (await file.exists() && await file.length() > 0) continue;
      final ByteData data = await rootBundle.load('$assetRoot/$name');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return target;
  }

  static Future<List<String>> pathsFor(PlayerAiUpscale mode) async {
    final List<String> names = filesFor(mode);
    if (names.isEmpty) return const <String>[];
    final Directory directory = await ensureExtracted();
    return <String>[
      for (final String name in names)
        '${directory.path}${Platform.pathSeparator}$name',
    ];
  }

  @visibleForTesting
  static Future<void> resetForTest() async {
    _ready = null;
  }
}
