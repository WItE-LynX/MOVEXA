import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/backup/local_transfer.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/library/library_models.dart';
import 'package:movexa/core/navigation/app_navigator.dart';
import 'package:movexa/core/navigation/app_route.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/notifications/data/mock_notifications.dart';
import 'package:movexa/features/notifications/notifications_screen.dart';
import 'package:movexa/features/premium/tokens_premium_screen.dart';
import 'package:movexa/features/settings/import_export_screen.dart';
import 'package:movexa/features/settings/privacy_centre_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';

import 'test_harness.dart';

Map<String, Object?> _libraryRow(
  String id, {
  String type = 'movieTv',
  String status = 'watching',
  List<String> lists = const <String>[],
  String addedAt = '2026-11-20T10:00:00.000',
}) {
  return <String, Object?>{
    'titleId': id,
    'contentType': type,
    'status': status,
    'statuses': <String>[status],
    'customLists': lists,
    'addedAt': addedAt,
    'updatedAt': addedAt,
  };
}

String _envelope({
  List<Map<String, Object?>>? library,
  List<Map<String, Object?>>? customLists,
  List<Map<String, Object?>>? history,
  String app = 'MOVEXA',
  int schema = 2,
}) {
  return jsonEncode(<String, Object?>{
    'app': app,
    'schema': schema,
    'createdAt': '2026-11-30T18:00:00.000',
    'library': library ??
        <Map<String, Object?>>[
          _libraryRow('astra-vale', lists: <String>['list-comfort']),
          _libraryRow('moonlit-diner', status: 'planned'),
        ],
    'customLists': customLists ??
        <Map<String, Object?>>[
          <String, Object?>{
            'id': 'list-comfort',
            'name': 'Comfort rewatch',
            'contentType': 'movieTv',
            'createdAt': '2026-11-01T09:00:00.000',
          },
        ],
    'history': history ??
        <Map<String, Object?>>[
          <String, Object?>{
            'titleId': 'astra-vale',
            'contentType': 'movieTv',
            'unit': 'Episode 7',
            'progress': 0.62,
            'viewedAt': '2026-11-30T17:00:00.000',
          },
        ],
  });
}

Future<void> _settleLocal(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 320));
  await tester.pumpAndSettle();
}

Finder _pageScrollable() => find
    .descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _revealBuilt(WidgetTester tester, Finder target) async {
  expect(target, findsWidgets);
  await tester.ensureVisible(target.first);
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: _pageScrollable(),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollUpTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    -240,
    scrollable: _pageScrollable(),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('S14 notifications inbox', () {
    testWidgets('groups fixtures, marks all read, clears and restores',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const NotificationsScreen(), settings));
      await _settleLocal(tester);

      expect(
        find.byKey(const ValueKey<String>('notifications-screen')),
        findsOneWidget,
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.textContaining('No push permission is requested'),
          findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('notification-unread-notif-astra-7'),
        ),
        findsOneWidget,
      );
      await _scrollTo(tester, find.text('Yesterday'));
      expect(find.text('Yesterday'), findsOneWidget);
      await _scrollTo(tester, find.text('Earlier'));
      expect(find.text('Earlier'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('notifications-mark-all')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('notification-unread-notif-astra-7'),
        ),
        findsNothing,
      );
      for (final MockNotification item in mockNotifications()) {
        expect(settings.isNotificationRead(item.id), isTrue, reason: item.id);
      }

      await tester.tap(
        find.byKey(const ValueKey<String>('notifications-menu')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear inbox'));
      await tester.pumpAndSettle();
      expect(find.text('Clear notifications?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(find.text('No notifications'), findsOneWidget);
      expect(settings.isNotificationDismissed('notif-astra-7'), isTrue);

      await tester.tap(find.text('Restore local samples'));
      await tester.pumpAndSettle();
      await _scrollUpTo(tester, find.text('Today'));
      expect(find.text('Today'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('notification-unread-notif-astra-7'),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('read and dismissed ids survive reset settings',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      settings.markNotificationRead('notif-astra-7');
      settings.dismissNotification('notif-comments');
      settings.resetAllSettings();

      expect(settings.isNotificationRead('notif-astra-7'), isTrue);
      expect(settings.isNotificationDismissed('notif-comments'), isTrue);

      final AppSettingsController restored = await testSettings(
        <String, Object>{
          'notification_prefs.read': <String>['notif-astra-7'],
          'notification_prefs.dismissed': <String>['notif-comments'],
        },
      );
      expect(restored.isNotificationRead('notif-astra-7'), isTrue);
      expect(restored.isNotificationDismissed('notif-comments'), isTrue);
    });

    testWidgets('a title notification deep-links to the local detail',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const NotificationsScreen(), settings));
      await _settleLocal(tester);

      await tester.tap(
        find.byKey(const ValueKey<String>('notification-notif-astra-7')),
      );
      await tester.pumpAndSettle();
      expect(settings.isNotificationRead('notif-astra-7'), isTrue);
      expect(
        find.byKey(const ValueKey<String>('detail-screen')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('S80 Privacy Centre', () {
    testWidgets('local controls toggle incognito and clear local data',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.recordHistory(
        titleId: 'astra-vale',
        contentType: ContentType.movieTv,
        unit: 'Episode 7',
        progress: 0.62,
      );
      settings.addRecentSearch('astra');
      settings.setLibraryStatus(
        'astra-vale',
        ContentType.movieTv,
        LibraryStatus.watching,
      );

      await tester.pumpWidget(
        testApp(const PrivacyCentreScreen(), settings),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('privacy-centre-screen')),
        findsOneWidget,
      );
      expect(find.textContaining('1 history'), findsOneWidget);
      expect(find.textContaining('1 titles'), findsOneWidget);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-incognito')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-incognito')),
      );
      await tester.pumpAndSettle();
      expect(settings.incognito, isTrue);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-clear-history')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-clear-history')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clear history?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();
      expect(settings.history, isEmpty);
      expect(settings.recentSearches, <String>['astra']);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-clear-searches')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-clear-searches')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clear recent searches?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();
      expect(settings.recentSearches, isEmpty);
      expect(settings.isSaved('astra-vale'), isTrue);

      final AppSettingsController restored = await testSettings(
        <String, Object>{'history_prefs.incognito': true},
      );
      expect(restored.incognito, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('deferred controls explain what is stored and wired later',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('app.cacheSize', '256 MB');
      await tester.pumpWidget(
        testApp(const PrivacyCentreScreen(), settings),
      );
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-cache')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-cache')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cache clearing is wired later'), findsOneWidget);
      expect(find.textContaining('256 MB'), findsWidgets);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-app-lock')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-app-lock')),
      );
      await tester.pumpAndSettle();
      expect(find.text('App lock is wired later'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-export')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-export')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Account export is deferred'), findsOneWidget);
      expect(find.textContaining('local library export'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('privacy-delete')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-delete')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Account deletion is deferred'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No analytics'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('S84 local import and export', () {
    test('valid envelope parses library, lists and history', () {
      final LocalEnvelopeResult result = parseLocalEnvelope(_envelope());
      expect(result.isValid, isTrue);
      final LocalEnvelope envelope = result.envelope!;
      expect(envelope.schema, 2);
      expect(envelope.library.length, 2);
      expect(envelope.customLists.single.name, 'Comfort rewatch');
      expect(envelope.history.single.unit, 'Episode 7');
      expect(
        envelope.library
            .firstWhere((LibraryEntry entry) => entry.titleId == 'astra-vale')
            .customListIds,
        <String>{'list-comfort'},
      );
    });

    test('invalid envelopes explain the exact problem', () {
      expect(
        parseLocalEnvelope('').error,
        contains('Paste a MOVEXA export'),
      );
      expect(
        parseLocalEnvelope('null').error,
        contains('not a MOVEXA export'),
      );
      expect(
        parseLocalEnvelope(_envelope(app: 'OTHER')).error,
        contains('does not belong to MOVEXA'),
      );
      expect(
        parseLocalEnvelope(_envelope(schema: 99)).error,
        contains('newer MOVEXA build'),
      );
      expect(
        parseLocalEnvelope('{"app":').error,
        contains('not valid JSON'),
      );
      expect(
        parseLocalEnvelope('{"app":"MOVEXA","schema":0}').error,
        contains('schema is missing or invalid'),
      );
    });

    test('preview and import are additive by default', () async {
      final AppSettingsController settings = await testSettings();
      final LocalTransferPreview preview =
          settings.previewLocalImport(_envelope());
      expect(preview.valid, isTrue);
      expect(preview.newTitles, 2);
      expect(preview.existingTitles, 0);
      expect(preview.localOnlyTitles, 0);
      expect(preview.newLists, 1);
      expect(preview.newHistory, 1);

      final String raw = _envelope();
      expect(settings.importLocalEnvelope(raw), isTrue);
      expect(settings.isSaved('astra-vale'), isTrue);
      expect(settings.isSaved('moonlit-diner'), isTrue);
      expect(settings.statusFor('moonlit-diner'), LibraryStatus.planned);
      expect(settings.customLists.single.id, 'list-comfort');
      expect(settings.history.single.titleId, 'astra-vale');

      final LocalTransferPreview again = settings.previewLocalImport(raw);
      expect(again.newTitles, 0);
      expect(again.existingTitles, 2);
      expect(again.newLists, 0);
      expect(again.newHistory, 0);
    });

    test('conflicts keep local rows unless replacement is explicit', () async {
      final AppSettingsController settings = await testSettings();
      settings.setLibraryStatus(
        'astra-vale',
        ContentType.movieTv,
        LibraryStatus.completed,
      );
      final String raw = _envelope();
      final LocalTransferPreview preview = settings.previewLocalImport(raw);
      expect(preview.existingTitles, 1);
      expect(preview.conflictingTitles, 1);
      expect(preview.newTitles, 1);

      expect(settings.importLocalEnvelope(raw), isTrue);
      expect(settings.statusFor('astra-vale'), LibraryStatus.completed);
      expect(settings.statusFor('moonlit-diner'), LibraryStatus.planned);

      expect(
        settings.importLocalEnvelope(raw, replaceConflicts: true),
        isTrue,
      );
      expect(settings.statusFor('astra-vale'), LibraryStatus.watching);
    });

    test('empty envelopes preview but never apply', () async {
      final AppSettingsController settings = await testSettings();
      final String raw = _envelope(
        library: const <Map<String, Object?>>[],
        customLists: const <Map<String, Object?>>[],
        history: const <Map<String, Object?>>[],
      );
      final LocalTransferPreview preview = settings.previewLocalImport(raw);
      expect(preview.valid, isTrue);
      expect(preview.isEmpty, isTrue);
      expect(settings.importLocalEnvelope(raw), isFalse);
      expect(settings.libraryEntries, isEmpty);
    });

    testWidgets('screen creates an export and validates a pasted envelope',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setLibraryStatus(
        'astra-vale',
        ContentType.movieTv,
        LibraryStatus.watching,
      );
      await tester.pumpWidget(
        testApp(const ImportExportScreen(), settings),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('import-export-create')),
      );
      await tester.pumpAndSettle();
      final TextField export = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('import-export-envelope')),
      );
      expect(export.controller!.text, contains('"schema":2'));
      expect(export.controller!.text, contains('astra-vale'));
      final LocalTransferPreview direct =
          settings.previewLocalImport(export.controller!.text);
      expect(direct.valid, isTrue, reason: direct.error);
      expect(direct.newTitles, 0);

      // Let the "export created" snackbar finish so it cannot cover the
      // Validate button later.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('import-export-use')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('import-export-use')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await _revealBuilt(
        tester,
        find.text('PREVIEW', skipOffstage: false),
      );
      expect(find.text('PREVIEW'), findsOneWidget);
      expect(find.textContaining('existing'), findsWidgets);

      await _revealBuilt(
        tester,
        find.byKey(
          const ValueKey<String>('import-export-input'),
          skipOffstage: false,
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('import-export-input')),
        '{"app":',
      );
      await _revealBuilt(
        tester,
        find.byKey(
          const ValueKey<String>('import-export-validate'),
          skipOffstage: false,
        ),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('import-export-validate')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await _revealBuilt(
        tester,
        find.byKey(
          const ValueKey<String>('import-export-error'),
          skipOffstage: false,
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('import-export-error')),
        findsOneWidget,
      );
      expect(find.textContaining('not valid JSON'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('S74 Tokens and Premium DEV surface', () {
    testWidgets('guest state gates earning and history',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const TokensPremiumScreen(), settings),
      );
      await _settleLocal(tester);

      expect(
        find.byKey(const ValueKey<String>('tokens-premium-screen')),
        findsOneWidget,
      );
      expect(find.textContaining('DEV ONLY'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('tokens-guest-chip')),
        findsOneWidget,
      );
      expect(find.textContaining('not earning'), findsOneWidget);
      expect(find.textContaining('Login is not configured'), findsOneWidget);
      expect(find.textContaining('Buy'), findsNothing);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey<String>('tokens-redeem')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('tokens-redeem')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sign in to earn tokens'), findsOneWidget);
      expect(
        find.textContaining('Google sign-in and the token server are deferred'),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep browsing as guest'));
      await tester.pumpAndSettle();

      await _scrollUpTo(tester, find.text('History'));
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('No token history'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('signed-in mock pages and filters an append-only ledger',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const TokensPremiumScreen(), settings),
      );
      await _settleLocal(tester);

      await tester.tap(
        find.byKey(const ValueKey<String>('token-scenario-signedIn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('42'), findsOneWidget);

      await _scrollTo(tester, find.text('9 / 15 tokens'));
      expect(find.text('9 / 15 tokens'), findsOneWidget);

      await _scrollUpTo(tester, find.text('History'));
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('token-ledger-ledger-0')),
        findsOneWidget,
      );
      await _scrollTo(tester, find.text('Page 1 of 2'));
      expect(find.text('Page 1 of 2'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Page 2 of 2'), findsOneWidget);

      await _scrollUpTo(tester, find.text('Spent'));
      await tester.tap(find.text('Spent'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Episode completion'), findsNothing);
      expect(find.textContaining('7-day pass'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('premium and offline scenarios show explicit mock states',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'settings_prefs.dev.tokenScenario': 'premium'},
      );
      await tester.pumpWidget(
        testApp(const TokensPremiumScreen(), settings),
      );
      await _settleLocal(tester);
      expect(
        find.byKey(const ValueKey<String>('tokens-premium-badge')),
        findsOneWidget,
      );
      await _scrollTo(tester, find.text('Active until 8 December 2026'));
      expect(find.text('Active until 8 December 2026'), findsOneWidget);

      await _scrollUpTo(
        tester,
        find.byKey(const ValueKey<String>('token-scenario-offline')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('token-scenario-offline')),
      );
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Tokens are unavailable'));
      expect(find.text('Tokens are unavailable'), findsOneWidget);
      expect(find.textContaining('No request was made'), findsOneWidget);

      await tester.tap(find.text('Use signed-in mock'));
      await tester.pumpAndSettle();
      await _scrollUpTo(tester, find.text('42'));
      expect(find.text('42'), findsOneWidget);
      expect(
        settings.getPref<String>('dev.tokenScenario', ''),
        'signedIn',
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  test('the four M5 routes resolve to their local screens', () {
    expect(
      AppNavigator.screenFor(AppRoute.s14Subscriptions),
      isA<NotificationsScreen>(),
    );
    expect(
      AppNavigator.screenFor(AppRoute.s80PrivacyCentre),
      isA<PrivacyCentreScreen>(),
    );
    expect(
      AppNavigator.screenFor(AppRoute.s84ImportExport),
      isA<ImportExportScreen>(),
    );
    expect(
      AppNavigator.screenFor(AppRoute.s74Tokens),
      isA<TokensPremiumScreen>(),
    );
  });

  testWidgets('Settings search opens the DEV token surface',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'tokens',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tokens & Premium'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('setting-Tokens & Premium')),
    );
    await tester.pumpAndSettle();
    await _settleLocal(tester);
    expect(
      find.byKey(const ValueKey<String>('tokens-premium-screen')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
