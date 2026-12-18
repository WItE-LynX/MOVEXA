import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/app_settings.dart';
import '../ui/app_messenger.dart';

/// Android notification permission as exposed by [FirebaseMessaging].
enum PushPermissionStatus {
  /// Firebase/FCM did not start or the platform channel is absent (tests).
  unavailable,

  /// Android has not asked the user yet.
  notRequested,

  /// The user denied the prompt, but Android may still show it again.
  denied,

  /// The user denied the prompt and only system settings can re-enable it.
  deniedPermanently,

  /// Notifications are allowed.
  granted,
}

/// Background isolate entry point. Notification payloads are painted by the
/// FCM SDK itself; this handler only keeps Firebase alive for data messages.
@pragma('vm:entry-point')
Future<void> movexaPushBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error) {
    debugPrint('MOVEXA_PUSH background Firebase unavailable: $error');
  }
  debugPrint('MOVEXA_PUSH background id=${message.messageId}');
}

/// Free Firebase Cloud Messaging delivery.
///
/// No server is required for testing: the token is logged as `MOVEXA_PUSH
/// token=...` and a message can be sent from the Firebase console. Background
/// notifications use the system tray; foreground messages become an in-app
/// banner because Android does not paint FCM notifications while the app is
/// visible.
class MovexaPush {
  MovexaPush._();

  static final MovexaPush instance = MovexaPush._();

  /// Live permission state for the notification settings row.
  final ValueNotifier<PushPermissionStatus> permission =
      ValueNotifier<PushPermissionStatus>(PushPermissionStatus.unavailable);

  AppSettingsController? _settings;
  bool _ready = false;
  bool _listening = false;

  /// Test seams. They never touch Firebase or the platform channel.
  @visibleForTesting
  bool? debugAvailable;

  @visibleForTesting
  Future<PushPermissionStatus> Function()? debugRefreshPermission;

  @visibleForTesting
  Future<PushPermissionStatus> Function()? debugRequestPermission;

  @visibleForTesting
  void Function(String title, String body)? debugDeliver;

  bool get isAvailable => debugAvailable ?? _ready;

  /// Starts FCM once. Failures leave the rest of the app untouched.
  Future<void> initialize({required AppSettingsController settings}) async {
    _settings = settings;
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(movexaPushBackgroundHandler);
      _listen();
      _ready = true;
      await refreshPermission();
      unawaited(_logToken());
    } catch (error) {
      _ready = false;
      permission.value = PushPermissionStatus.unavailable;
      debugPrint('MOVEXA_PUSH unavailable: $error');
    }
  }

  /// Reads the current Android permission without prompting.
  Future<PushPermissionStatus> refreshPermission() async {
    final Future<PushPermissionStatus> Function()? debug =
        debugRefreshPermission;
    if (debug != null) {
      permission.value = await debug();
      return permission.value;
    }
    if (!_ready) {
      permission.value = PushPermissionStatus.unavailable;
      return permission.value;
    }
    try {
      final NotificationSettings settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      permission.value = _map(settings.authorizationStatus);
    } catch (error) {
      debugPrint('MOVEXA_PUSH permission unavailable: $error');
      permission.value = PushPermissionStatus.unavailable;
    }
    return permission.value;
  }

  /// Shows the Android 13+ prompt (or returns the existing decision).
  Future<PushPermissionStatus> requestPermission() async {
    final Future<PushPermissionStatus> Function()? debug =
        debugRequestPermission;
    if (debug != null) {
      permission.value = await debug();
      return permission.value;
    }
    if (!_ready) {
      permission.value = PushPermissionStatus.unavailable;
      return permission.value;
    }
    try {
      final NotificationSettings settings =
          await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      permission.value = _map(settings.authorizationStatus);
      if (permission.value == PushPermissionStatus.granted) {
        unawaited(_logToken());
      }
    } catch (error) {
      debugPrint('MOVEXA_PUSH request failed: $error');
    }
    return permission.value;
  }

  /// Opens Android's notification page for this app (permanent denial path).
  Future<void> openSystemSettings() async {
    try {
      await const MethodChannel('com.lynxd.movexa/device')
          .invokeMethod<bool>('openNotificationSettings');
    } catch (error) {
      debugPrint('MOVEXA_PUSH settings unavailable: $error');
    }
  }

  /// Whether a message tagged with [rawCategory] is allowed by local prefs.
  ///
  /// Unknown or untagged messages are delivered; account and security stays
  /// locked on in [AppSettingsController] itself.
  bool allowsCategory(String? rawCategory) {
    final AppSettingsController? settings = _settings;
    final String? raw = rawCategory?.trim();
    if (settings == null || raw == null || raw.isEmpty) return true;
    for (final NotificationCategory category in NotificationCategory.values) {
      if (category.name == raw) {
        return settings.isNotificationEnabled(category);
      }
    }
    return true;
  }

  @visibleForTesting
  void debugAttachSettings(AppSettingsController settings) {
    _settings = settings;
  }

  void _listen() {
    if (_listening) return;
    _listening = true;
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('MOVEXA_PUSH opened id=${message.messageId}');
    });
    // Classic FCM registration token: the Firebase console's test-message
    // target accepts it directly. The newer FID registration is opt-in.
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen((String token) {
      debugPrint('MOVEXA_PUSH token refresh=$token');
    });
  }

  void _onForegroundMessage(RemoteMessage message) {
    final String title =
        (message.notification?.title ?? message.data['title'] ?? 'MOVEXA')
            .toString();
    final String body =
        (message.notification?.body ?? message.data['body'] ?? '').toString();
    final String? category = message.data['category']?.toString();
    debugPrint(
      'MOVEXA_PUSH foreground id=${message.messageId} '
      'category=${category ?? 'all'}',
    );
    if (!allowsCategory(category)) return;

    final void Function(String title, String body)? debug = debugDeliver;
    if (debug != null) {
      debug(title, body);
      return;
    }

    final ScaffoldMessengerState? messenger = appMessengerKey.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (body.isNotEmpty) Text(body),
          ],
        ),
      ),
    );
  }

  Future<void> _logToken() async {
    try {
      // ignore: deprecated_member_use
      final String? token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        debugPrint('MOVEXA_PUSH token=$token');
      }
    } catch (error) {
      debugPrint('MOVEXA_PUSH token unavailable: $error');
    }
  }

  PushPermissionStatus _map(AuthorizationStatus status) {
    switch (status) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return PushPermissionStatus.granted;
      case AuthorizationStatus.notDetermined:
        return PushPermissionStatus.notRequested;
      case AuthorizationStatus.denied:
        return PushPermissionStatus.denied;
      case AuthorizationStatus.deniedPermanently:
        return PushPermissionStatus.deniedPermanently;
    }
  }
}
