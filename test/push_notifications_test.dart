import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/notifications/push_service.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/settings/notification_settings_screen.dart';

import 'test_harness.dart';

void main() {
  setUp(() {
    MovexaPush.instance.permission.value = PushPermissionStatus.unavailable;
    MovexaPush.instance.debugRefreshPermission = null;
    MovexaPush.instance.debugRequestPermission = null;
    MovexaPush.instance.debugDeliver = null;
    MovexaPush.instance.debugAvailable = null;
  });

  tearDown(() {
    MovexaPush.instance.permission.value = PushPermissionStatus.unavailable;
    MovexaPush.instance.debugRefreshPermission = null;
    MovexaPush.instance.debugRequestPermission = null;
    MovexaPush.instance.debugDeliver = null;
    MovexaPush.instance.debugAvailable = null;
  });

  testWidgets('push categories follow the saved notification switches',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings();
    MovexaPush.instance.debugAttachSettings(settings);

    expect(MovexaPush.instance.allowsCategory(null), isTrue);
    expect(MovexaPush.instance.allowsCategory(''), isTrue);
    expect(MovexaPush.instance.allowsCategory('unknownCategory'), isTrue);
    expect(
      MovexaPush.instance.allowsCategory(
        NotificationCategory.newEpisodes.name,
      ),
      isFalse,
    );
    expect(
      MovexaPush.instance.allowsCategory(
        NotificationCategory.accountSecurity.name,
      ),
      isTrue,
    );

    settings.setNotificationEnabled(NotificationCategory.newEpisodes, true);
    expect(
      MovexaPush.instance.allowsCategory(
        NotificationCategory.newEpisodes.name,
      ),
      isTrue,
    );
  });

  testWidgets('notification permission row renders the live FCM state',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MovexaPush.instance.permission.value = PushPermissionStatus.granted;

    await tester.pumpWidget(
      testApp(const NotificationSettingsScreen(), settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enabled'), findsOneWidget);
    expect(find.text('Not configured'), findsNothing);
    expect(
      find.text(
        'Android notifications are allowed. Background messages appear in '
        'the system tray; messages received in-app appear as a banner.',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('notification permission row requests Android permission',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MovexaPush.instance.permission.value = PushPermissionStatus.notRequested;
    MovexaPush.instance.debugRequestPermission = () async {
      MovexaPush.instance.permission.value = PushPermissionStatus.granted;
      return PushPermissionStatus.granted;
    };

    await tester.pumpWidget(
      testApp(const NotificationSettingsScreen(), settings),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not enabled'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('notification-permission')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enabled'), findsOneWidget);
    expect(find.text('Notifications are enabled.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
