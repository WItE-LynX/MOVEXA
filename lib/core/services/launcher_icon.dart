import 'dart:io';

import 'package:flutter/services.dart';

import '../settings/app_settings.dart';

/// CR-37 native launcher switch. Calls the local Android activity-alias
/// channel; on any other platform, a test, or a missing handler it reports
/// false so the UI can stay truthful and keep the in-app choice.
class LauncherIcon {
  LauncherIcon._();

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/launcher');

  static Future<bool> apply(AppFace face) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'setLauncherIcon',
            <String, String>{'design': face.name},
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
