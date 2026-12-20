import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

/// Device-local cache helpers for CR-43.
///
/// The app has no network image cache; the only real cache is Flutter's decoded
/// image cache plus temporary files written by the pickers and platform
/// channels. Both are measured and cleared here instead of pretending a
/// settings-only counter removes files.
class AppCache {
  const AppCache._();

  /// Maps the Settings cache-limit label to Flutter's image cache budget.
  static void applyImageLimit(String label) {
    final int megabytes = switch (label) {
      '256 MB' => 256,
      '1 GB' => 1024,
      '2 GB' => 2048,
      _ => 512,
    };
    PaintingBinding.instance.imageCache
      ..maximumSizeBytes = megabytes * 1024 * 1024
      // CR-63: a full live Home feed is nine rails of 24 posters plus the
      // hero and Continue Watching. A 240-entry cap evicted the first rails
      // while the last ones were on screen, so scrolling back re-downloaded
      // and re-decoded them. 400 keeps one full content type resident while
      // the byte limit and the 128 MB prefetch budget stay the real bounds.
      ..maximumSize = 400;
  }

  static int get imageBytes =>
      PaintingBinding.instance.imageCache.currentSizeBytes;

  static Future<int> temporaryBytes() async {
    try {
      final Directory dir = await getTemporaryDirectory();
      if (!dir.existsSync()) return 0;
      int total = 0;
      await for (final FileSystemEntity entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          try {
            total += await entity.length();
          } on FileSystemException {
            // A file can disappear while the cache is measured.
          }
        }
      }
      return total;
    } on Object {
      // Tests and platforms without a temporary directory.
      return 0;
    }
  }

  static Future<int> totalBytes() async => imageBytes + await temporaryBytes();

  /// Clears decoded images and the app's temporary directory. Returns the
  /// bytes released by the image cache; temporary bytes are measured before
  /// deletion so the UI can report a real total.
  static Future<int> clear() async {
    final int before = await totalBytes();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    try {
      final Directory dir = await getTemporaryDirectory();
      if (dir.existsSync()) {
        await for (final FileSystemEntity entity in dir.list(
          followLinks: false,
        )) {
          try {
            await entity.delete(recursive: true);
          } on FileSystemException {
            // A file in use is skipped rather than failing the whole clear.
          }
        }
      }
    } on Object {
      // Nothing to clear.
    }
    return before;
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
