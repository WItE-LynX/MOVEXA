import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/tokens/token_service.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/likes/like_service.dart';
import 'package:movexa/features/notifications/notifications_screen.dart';
import 'package:movexa/features/premium/tokens_premium_screen.dart';
import 'package:movexa/features/settings/notification_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('CR-61 token economy v2', () {
    test('daily reward claims once, increments and resets on a missed day',
        () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();

      expect(service.dailyReward.available, isTrue);
      expect(service.dailyReward.day, 1);
      expect(service.dailyReward.claimedToday, isFalse);
      expect(service.claimDailyReward().amount, 3);
      expect(service.claimDailyReward().ok, isFalse);

      service.devAdvanceClock(const Duration(days: 1));
      expect(service.dailyReward.day, 2);
      expect(service.claimDailyReward().amount, 3);

      // Jump to day 7, which carries the +7 bonus.
      for (int day = 3; day <= 7; day++) {
        service.devAdvanceClock(const Duration(days: 1));
        expect(service.dailyReward.day, day);
        final RewardClaim claim = service.claimDailyReward();
        expect(claim.amount, day == 7 ? 10 : 3);
      }
      expect(service.balance, 28);

      // One missed day resets the streak.
      service.devAdvanceClock(const Duration(days: 2));
      expect(service.dailyReward.day, 1);
      expect(service.claimDailyReward().amount, 3);
    });

    test('rewarded ads are one token, capped at five and have a cooldown',
        () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();

      expect(service.claimAdReward().amount, 1);
      expect(service.adReward.coolingDown, isTrue);
      expect(service.claimAdReward().ok, isFalse);

      service.devClearAdCooldown();
      expect(service.claimAdReward().ok, isTrue);
      expect(service.adReward.adsToday, 2);

      for (int index = 2; index < 5; index++) {
        service.devClearAdCooldown();
        expect(service.claimAdReward().ok, isTrue);
      }
      expect(service.adReward.capped, isTrue);
      expect(service.claimAdReward().ok, isFalse);
      expect(service.balance, 5);

      service.devAdvanceClock(const Duration(days: 1));
      expect(service.adReward.adsToday, 0);
      expect(service.claimAdReward().ok, isTrue);
    });

    test('Kids Mode refuses ads and invites', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      settings.setProfileKidsMode(true);

      expect(service.adReward.kidsMode, isTrue);
      expect(service.claimAdReward().ok, isFalse);
      expect(service.claimInviteReward().ok, isFalse);
      expect(service.balance, 0);
      expect(service.premiumActive, isFalse);

      settings.setProfileKidsMode(false);
      expect(service.claimAdReward().ok, isTrue);
    });

    test('invites add one Premium day, stack and stop at 10/month and 30 total',
        () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();

      final DateTime before = DateTime.now();
      expect(service.claimInviteReward().ok, isTrue);
      expect(service.premiumActive, isTrue);
      expect(
        service.premiumUntil!.difference(before).inHours,
        greaterThanOrEqualTo(23),
      );

      for (int index = 1; index < 10; index++) {
        expect(service.claimInviteReward().ok, isTrue);
      }
      expect(service.inviteReward.thisMonth, 10);
      expect(service.claimInviteReward().ok, isFalse);
      expect(service.inviteReward.premiumDays, 10);

      // The monthly cap resets after the calendar moves on.
      service.devAdvanceClock(const Duration(days: 31));
      for (int index = 0; index < 10; index++) {
        expect(service.claimInviteReward().ok, isTrue);
      }
      service.devAdvanceClock(const Duration(days: 31));
      for (int index = 0; index < 10; index++) {
        expect(service.claimInviteReward().ok, isTrue);
      }
      expect(service.inviteReward.premiumDays, 30);
      expect(service.claimInviteReward().ok, isFalse);
      expect(
        service.history
            .where((TokenLedgerEntry row) => row.kind == TokenEntryKind.invite)
            .length,
        30,
      );
    });

    test('release authority exposes designed unavailable states', () {
      const ReadOnlyTokenService service = ReadOnlyTokenService();
      expect(service.dailyReward.available, isFalse);
      expect(service.adReward.available, isFalse);
      expect(service.inviteReward.available, isFalse);
      expect(service.dailyReward.amount, 3);
      expect(service.claimDailyReward().ok, isFalse);
      expect(service.claimAdReward().ok, isFalse);
      expect(service.claimInviteReward().ok, isFalse);
      expect(service.balance, 0);
      expect(service.history, isEmpty);
    });

    testWidgets('the Tokens tab shows the three cards and no watch copy',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      await tester.pumpWidget(
        testApp(TokensPremiumScreen(tokenService: service), settings),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey<String>('tokens-daily-card')),
        findsOneWidget,
      );
      expect(find.textContaining('30 min'), findsNothing);
      expect(find.textContaining('formula'), findsNothing);
      expect(find.textContaining('2 hours'), findsNothing);
      expect(find.textContaining('Simulate 30 min'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('tokens-daily-claim')),
      );
      await _settle(tester);
      expect(service.balance, 3);
      expect(find.textContaining('Claimed today'), findsWidgets);

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('tokens-ad-card')),
        const ValueKey<String>('tokens-scroll'),
      );
      expect(
        find.byKey(const ValueKey<String>('tokens-ad-card')),
        findsOneWidget,
      );
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('tokens-invite-card')),
        const ValueKey<String>('tokens-scroll'),
      );
      expect(
        find.byKey(const ValueKey<String>('tokens-invite-card')),
        findsOneWidget,
      );
    });

    testWidgets('Kids Mode hides the ad and invite cards',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setProfileKidsMode(true);
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      await tester.pumpWidget(
        testApp(TokensPremiumScreen(tokenService: service), settings),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey<String>('tokens-daily-card')),
        findsOneWidget,
      );
      await tester.drag(
        find.byKey(const ValueKey<String>('tokens-scroll')),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tokens-ad-card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('tokens-invite-card')),
        findsNothing,
      );
      expect(find.textContaining('Watch an ad'), findsNothing);
      expect(find.textContaining('Invite friends'), findsNothing);
    });

    testWidgets('release cards say coming with accounts and cannot claim',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const TokensPremiumScreen(tokenService: ReadOnlyTokenService()),
          settings,
        ),
      );
      await _settle(tester);

      expect(find.textContaining('Coming with accounts'), findsWidgets);
      expect(find.textContaining('Read-only'), findsWidgets);
      final FilledButton daily = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('tokens-daily-claim')),
      );
      expect(daily.onPressed, isNull);
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('tokens-ad-claim')),
        const ValueKey<String>('tokens-scroll'),
      );
      final FilledButton ad = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('tokens-ad-claim')),
      );
      expect(ad.onPressed, isNull);
      expect(
        find.byKey(const ValueKey<String>('tokens-dev-grant')),
        findsNothing,
      );
    });
  });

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
