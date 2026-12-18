import 'package:flutter/services.dart';

/// Keeps the Dart download engine alive while MOVEXA is in the background.
///
/// The Android host runs a small `dataSync` foreground service. The actual
/// HTTP work still happens in this isolate; the service exists so Android does
/// not freeze or kill the app process (and its sockets) when the UI is not
/// visible. Calls are deliberately fire-and-forget: a missing plugin (tests,
/// desktop) must never break a download.
class DownloadBackground {
  DownloadBackground._();

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/downloads');

  /// Returns false when the host refused the start (for example Android 12+
  /// blocking a foreground-service start while the app is already in the
  /// background). The caller retries so the service is promoted as soon as the
  /// app is allowed to start it again.
  static Future<bool> start(String text) async {
    try {
      final bool? started = await _channel
          .invokeMethod<bool>('start', <String, Object?>{'text': text});
      return started ?? false;
    } catch (_) {
      // Background support is best-effort; downloading still works in-app.
      return false;
    }
  }

  /// Updates the ongoing card without restarting the service. [percent] is
  /// null while the total size is unknown, which shows an indeterminate bar.
  static Future<void> update({
    required String text,
    int? percent,
  }) async {
    try {
      await _channel.invokeMethod<void>('update', <String, Object?>{
        'text': text,
        'percent': percent,
      });
    } catch (_) {
      // A missing host channel (tests, desktop) must not stop a download.
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // Nothing to stop on platforms without the host channel.
    }
  }
}
