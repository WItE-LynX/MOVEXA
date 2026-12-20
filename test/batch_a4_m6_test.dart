import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/likes/like_service.dart';
import 'package:movexa/features/notifications/notifications_screen.dart';
import 'package:movexa/features/settings/notification_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('CR-62 likes', () {
    test('likes persist per profile and title and hide counts as configured',
        () async {
      final AppSettingsController settings = await testSettings();
      final LocalLikeService service =
          LocalLikeService(settings, demoCounts: true);

      expect(service.isLiked('astra-vale'), isFalse);
      expect(service.likeCount('astra-vale'), isNotNull);
      expect(service.toggle('astra-vale'), isTrue);
      expect(service.isLiked('astra-vale'), isTrue);
      expect(settings.getPref<bool>('likes.local.astra-vale', false), isTrue);
      expect(service.isLiked('neon-koi'), isFalse);
      expect(service.toggle('astra-vale'), isFalse);

      final LocalLikeService releaseLike =
          LocalLikeService(settings, demoCounts: false);
      expect(releaseLike.isLiked('astra-vale'), isFalse);
      expect(releaseLike.likeCount('astra-vale'), isNull);

      settings.setProfileKidsMode(true);
      expect(service.likeCount('astra-vale'), isNull);
      service.toggle('astra-vale');
      expect(service.isLiked('astra-vale'), isTrue);
    });

    testWidgets('the heart toggles and shows a demo count only when supplied',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final CatalogueEntry entry = MockCatalogue.entryFor('astra-vale')!;
      final LocalLikeService service =
          LocalLikeService(settings, demoCounts: true);
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(entry: entry, likeService: service),
          settings,
        ),
      );
      await _settle(tester);

      final Finder like = find.byKey(const ValueKey<String>('detail-like'));
      await tester.ensureVisible(like);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: like,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: like, matching: find.byType(Text)),
        findsOneWidget,
      );

      await tester.tap(like);
      await tester.pump(const Duration(milliseconds: 300));
      expect(service.isLiked(entry.id), isTrue);
      expect(
        find.descendant(
          of: like,
          matching: find.byIcon(Icons.favorite_rounded),
        ),
        findsOneWidget,
      );

      final LocalLikeService releaseLike =
          LocalLikeService(settings, demoCounts: false);
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(entry: entry, likeService: releaseLike),
          settings,
        ),
      );
      await _settle(tester);
      final Finder releaseHeart =
          find.byKey(const ValueKey<String>('detail-like'));
      await tester.ensureVisible(releaseHeart);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: releaseHeart, matching: find.byType(Text)),
        findsNothing,
      );
      expect(releaseLike.isLiked(entry.id), isTrue);
    });
  });

  group('CR-62 notification preferences and inbox filters', () {
    test('the master and three toggles persist and reset', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.myActivityNotificationsEnabled, isFalse);
      for (final MyActivityNotification kind in MyActivityNotification.values) {
        expect(settings.myActivitySelection(kind), isTrue);
        expect(settings.isMyActivityNotificationEnabled(kind), isFalse);
      }

      settings.setMyActivityNotificationsEnabled(true);
      expect(
        settings.isMyActivityNotificationEnabled(
          MyActivityNotification.likesOnMyComments,
        ),
        isTrue,
      );
      settings.setMyActivityNotificationEnabled(
        MyActivityNotification.likesOnMyComments,
        false,
      );
      expect(
        settings.isMyActivityNotificationEnabled(
          MyActivityNotification.likesOnMyComments,
        ),
        isFalse,
      );

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController restored = AppSettingsController(prefs);
      expect(restored.myActivityNotificationsEnabled, isTrue);
      expect(
        restored.myActivitySelection(
          MyActivityNotification.likesOnMyComments,
        ),
        isFalse,
      );

      restored.resetNotifications();
      expect(restored.myActivityNotificationsEnabled, isFalse);
      expect(
        restored.myActivitySelection(
          MyActivityNotification.likesOnMyComments,
        ),
        isTrue,
      );
    });

    testWidgets('the settings group works and gates the S14 fixtures',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const NotificationSettingsScreen(), settings),
      );
      await _settle(tester);

      final Finder master =
          find.byKey(const ValueKey<String>('notification-myActivity'));
      final Finder likes = find.byKey(
        const ValueKey<String>('notification-myActivity-likesOnMyComments'),
      );
      await scrollUntilFound(
        tester,
        master,
        const ValueKey<String>('settings-page-Notification settings'),
      );
      expect(master, findsOneWidget);
      expect(likes, findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(master).value,
        isFalse,
      );
      expect(
        tester.widget<SwitchListTile>(likes).onChanged,
        isNull,
      );

      await tester.ensureVisible(master);
      await tester.tap(master);
      await tester.pumpAndSettle();
      expect(settings.myActivityNotificationsEnabled, isTrue);
      expect(
        tester.widget<SwitchListTile>(likes).onChanged,
        isNotNull,
      );

      await tester.ensureVisible(likes);
      await tester.tap(likes);
      await tester.pumpAndSettle();
      expect(
        settings.myActivitySelection(
          MyActivityNotification.likesOnMyComments,
        ),
        isFalse,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('S14 hides social fixtures until the group is enabled',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const NotificationsScreen(), settings));
      await _settle(tester);

      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-reply-to-comment'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('notification-notif-astra-7')),
        findsOneWidget,
      );

      settings.setMyActivityNotificationsEnabled(true);
      await tester.pumpAndSettle();
      await scrollUntilFound(
        tester,
        find.byKey(
          const ValueKey<String>('notification-notif-reply-to-comment'),
        ),
        const ValueKey<String>('notifications-list'),
      );
      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-reply-to-comment'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-like-on-comment'),
        ),
        findsOneWidget,
      );

      settings.setMyActivityNotificationEnabled(
        MyActivityNotification.likesOnMyComments,
        false,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-like-on-comment'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-reply-to-comment'),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('release inbox has a designed empty state and no fake rows',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const NotificationsScreen(demoInbox: false), settings),
      );
      await _settle(tester);

      expect(find.text('No notifications'), findsOneWidget);
      expect(find.text('Restore local samples'), findsNothing);
      expect(find.textContaining('accounts'), findsWidgets);
      expect(
        find.byKey(
          const ValueKey<String>('notification-notif-astra-7'),
        ),
        findsNothing,
      );
    });
  });
}
