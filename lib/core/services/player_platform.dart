import 'package:flutter/services.dart';

/// Thin bridge to the Android activity for local playback and reading.
///
/// Every call is best-effort: widget tests and unsupported platforms simply
/// get the fallback instead of an exception. No network is involved.
class PlayerPlatform {
  const PlayerPlatform._();

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/player');

  static Future<int?> batteryLevel() async {
    try {
      return await _channel.invokeMethod<int>('getBatteryLevel');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<double?> volume() async {
    try {
      return await _channel.invokeMethod<double>('getVolume');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> setVolume(double value) async {
    try {
      await _channel.invokeMethod<void>('setVolume', <String, Object?>{
        'value': value.clamp(0.0, 1.0),
      });
    } on PlatformException {
      // Ignore: the player still works without a hardware volume bridge.
    } on MissingPluginException {
      // Widget tests and desktop previews.
    }
  }

  static Future<void> setBrightness(double value) async {
    try {
      await _channel.invokeMethod<void>('setBrightness', <String, Object?>{
        'value': value,
      });
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Widget tests and desktop previews.
    }
  }

  static Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setKeepScreenOn',
        <String, Object?>{'enabled': enabled},
      );
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Widget tests and desktop previews.
    }
  }

  static Future<void> setVolumeKeysEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setVolumeKeysEnabled',
        <String, Object?>{'enabled': enabled},
      );
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Widget tests and desktop previews.
    }
  }

  static void onVolumeKey(void Function(bool up) callback) {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'volumeKey') {
        callback(call.arguments == 'up');
      }
    });
  }

  static void clearVolumeKeyHandler() {
    _channel.setMethodCallHandler(null);
  }
}
