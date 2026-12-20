import 'dart:io';

import 'package:flutter/services.dart';

/// Reads the one Android device fact the app needs for CR-45 Auto performance
/// mode. No network, no plugin, no personal data.
class DeviceProfile {
  DeviceProfile._();

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/device');

  static Future<bool> isLowRamDevice() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isLowRamDevice') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
