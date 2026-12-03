import 'package:flutter/services.dart';

/// CR-53: the system share sheet without a third-party package.
///
/// Android side is a small `ACTION_SEND` chooser in `MainActivity`. When the
/// channel is unavailable (tests, desktop, older builds) the caller falls back
/// to copying the payload so the action never dies silently.
class ShareService {
  const ShareService._();

  static const MethodChannel channel =
      MethodChannel('com.lynxd.movexa/share');

  static Future<bool> shareText(String text) async {
    try {
      final bool? shared = await channel.invokeMethod<bool>(
        'shareText',
        <String, String>{'text': text},
      );
      return shared ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
