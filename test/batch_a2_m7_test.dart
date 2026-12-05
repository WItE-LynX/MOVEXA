import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/services/app_cache.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/tokens/token_service.dart';
import 'package:movexa/features/player/local_video_player_screen.dart';
import 'package:movexa/features/player/player_settings.dart';
import 'package:movexa/features/player/subtitle_parser.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';
import 'package:movexa/features/settings/player_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CR-43 player preference parsers', () {
    test('defaults match the shipped local player', () async {
      final AppSettingsController settings = await testSettings();
      expect(PlayerSettings.orientation(settings), 'Auto');
      expect(PlayerSettings.lockControls(settings), isFalse);
      expect(PlayerSettings.gestures(settings), isTrue);
      expect(PlayerSettings.seekSeconds(settings), 10);
      expect(PlayerSettings.defaultSpeed(settings), 1);
      expect(PlayerSettings.speedOptions(settings), <double>[
        0.5,
        0.75,
        1,
        1.25,
        1.5,
        2,
      ]);
      expect(PlayerSettings.resumePrompt(settings), isTrue);
      expect(PlayerSettings.showSubtitlesControl(settings), isTrue);
      expect(PlayerSettings.subtitleSize(settings), 18);
      expect(PlayerSettings.subtitleColour(settings), Colors.white);
      expect(PlayerSettings.subtitleOutline(settings), SubtitleOutline.outline);
      expect(
        PlayerSettings.subtitleBackground(settings),
        SubtitleBackground.translucent,
      );
      expect(
          PlayerSettings.subtitlePosition(settings), SubtitlePosition.bottom);
      expect(PlayerSettings.subtitleDelay(settings), 0);
      expect(PlayerSettings.aspect(settings), PlayerAspect.fit);
      expect(PlayerSettings.controlsHide(settings), const Duration(seconds: 5));
      expect(PlayerSettings.showClock(settings), isTrue);
      expect(PlayerSettings.showBattery(settings), isTrue);
      expect(PlayerSettings.showRemaining(settings), isTrue);
      expect(PlayerSettings.keepScreenOn(settings), isTrue);
      expect(PlayerSettings.brightnessSensitivity(settings), 0.5);
      expect(PlayerSettings.volumeSensitivity(settings), 0.5);
    });

    test('every stored player value reaches its typed consumer', () async {
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('player.orientation', 'Landscape');
      settings.setPrefBool('player.lock', true);
      settings.setPrefBool('player.gestures', false);
      settings.setPrefString('player.seekStep', '30 s');
      settings.setPrefString('player.defaultSpeed', '1.5×');
      settings.setPrefString('player.speedList', 'Extended');
      settings.setPrefBool('player.resumePrompt', false);
      settings.setPrefString('player.subtitleSize', 'Large');
      settings.setPrefString('player.subtitleColour', 'Yellow');
      settings.setPrefString('player.subtitleOutline', 'Shadow');
      settings.setPrefString('player.subtitleBackground', 'Solid');
      settings.setPrefString('player.subtitlePosition', 'Top');
      settings.setPrefDouble('player.subtitleDelay', 1.5);
      settings.setPrefString('player.aspect', '4:3');
      settings.setPrefString('player.controlsHide', 'Never');
      settings.setPrefBool('player.showClock', false);
      settings.setPrefBool('player.showBattery', false);
      settings.setPrefBool('player.showRemaining', false);
      settings.setPrefBool('player.keepScreenOn', false);
      settings.setPrefDouble('player.brightnessSensitivity', 0.8);
      settings.setPrefDouble('player.volumeSensitivity', 0.9);

      expect(PlayerSettings.orientation(settings), 'Landscape');
      expect(PlayerSettings.lockControls(settings), isTrue);
      expect(PlayerSettings.gestures(settings), isFalse);
      expect(PlayerSettings.seekSeconds(settings), 30);
      expect(PlayerSettings.defaultSpeed(settings), 1.5);
      expect(PlayerSettings.speedOptions(settings).length, 10);
      expect(PlayerSettings.speedOptions(settings), contains(0.25));
      expect(PlayerSettings.speedOptions(settings), contains(3));
      expect(PlayerSettings.resumePrompt(settings), isFalse);
      expect(PlayerSettings.subtitleSize(settings), 24);
      expect(PlayerSettings.subtitleColour(settings), const Color(0xFFFFF176));
      expect(PlayerSettings.subtitleOutline(settings), SubtitleOutline.shadow);
      expect(
        PlayerSettings.subtitleBackground(settings),
        SubtitleBackground.solid,
      );
      expect(PlayerSettings.subtitlePosition(settings), SubtitlePosition.top);
      expect(PlayerSettings.subtitleDelay(settings), 1.5);
      expect(PlayerSettings.aspect(settings), PlayerAspect.ratio43);
      expect(PlayerSettings.controlsHide(settings), isNull);
      expect(PlayerSettings.showClock(settings), isFalse);
      expect(PlayerSettings.showBattery(settings), isFalse);
      expect(PlayerSettings.showRemaining(settings), isFalse);
      expect(PlayerSettings.keepScreenOn(settings), isFalse);
      expect(PlayerSettings.brightnessSensitivity(settings), 0.8);
      expect(PlayerSettings.volumeSensitivity(settings), 0.9);
    });

    test('malformed stored values fall back instead of breaking playback',
        () async {
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('player.seekStep', 'soon');
      settings.setPrefString('player.defaultSpeed', 'fast');
      settings.setPrefString('player.controlsHide', 'later');
      expect(PlayerSettings.seekSeconds(settings), 10);
      expect(PlayerSettings.defaultSpeed(settings), 1);
      expect(PlayerSettings.controlsHide(settings), const Duration(seconds: 5));
      expect(PlayerSettings.parseSpeed('9×'), 3);
      expect(PlayerSettings.parseSpeed('0.1x'), 0.25);
      expect(PlayerSettings.speedLabel(1), '1×');
      expect(PlayerSettings.speedLabel(1.25), '1.25×');
      expect(PlayerSettings.speedLabel(1.5), '1.5×');
    });
  });

  group('CR-43 subtitle files', () {
    test('SRT and VTT cues are parsed and active at the right time', () {
      const String raw = '\uFEFF1\r\n'
          '00:00:01,000 --> 00:00:03,500\r\n'
          '<i>Hello</i> there\r\n'
          'second line\r\n'
          '\r\n'
          '2\r\n'
          '00:00:04.000 --> 00:00:06.000\r\n'
          'Later\r\n'
          '\r\n'
          'not a cue\r\n';
      final List<SubtitleCue> cues = SubtitleParser.parse(raw);
      expect(cues.length, 2);
      expect(cues.first.start, const Duration(seconds: 1));
      expect(cues.first.end, const Duration(milliseconds: 3500));
      expect(cues.first.text, 'Hello there\nsecond line');
      expect(
        SubtitleParser.activeAt(cues, const Duration(seconds: 2))?.text,
        'Hello there\nsecond line',
      );
      expect(SubtitleParser.activeAt(cues, const Duration(seconds: 4))?.text,
          'Later');
      expect(SubtitleParser.activeAt(cues, const Duration(seconds: 8)), isNull);
    });

    test('positive delay shifts cues later and negative delay earlier', () {
      const String raw = '00:00:02.000 --> 00:00:04.000\nDelayed\n';
      final List<SubtitleCue> cues = SubtitleParser.parse(raw);
      expect(
        SubtitleParser.activeAt(
          cues,
          const Duration(seconds: 2, milliseconds: 500),
          offset: const Duration(seconds: 1),
        ),
        isNull,
      );
      expect(
        SubtitleParser.activeAt(
          cues,
          const Duration(seconds: 3, milliseconds: 500),
          offset: const Duration(seconds: 1),
        )?.text,
        'Delayed',
      );
      expect(
        SubtitleParser.activeAt(
          cues,
          const Duration(seconds: 1),
          offset: const Duration(seconds: -1),
        )?.text,
        'Delayed',
      );
    });

    test('duration labels cover minutes, hours and clamping', () {
      expect(SubtitleParser.format(const Duration(seconds: 5)), '0:05');
      expect(SubtitleParser.format(const Duration(minutes: 12, seconds: 9)),
          '12:09');
      expect(SubtitleParser.format(const Duration(hours: 1, seconds: 3)),
          '1:00:03');
      expect(SubtitleParser.format(const Duration(seconds: -4)), '0:00');
    });
  });

  group('CR-43 local cache', () {
    test('cache labels map to real image-cache budgets', () {
      AppCache.applyImageLimit('256 MB');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        256 * 1024 * 1024,
      );
      AppCache.applyImageLimit('1 GB');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        1024 * 1024 * 1024,
      );
      AppCache.applyImageLimit('2 GB');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        2048 * 1024 * 1024,
      );
      AppCache.applyImageLimit('unknown');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        512 * 1024 * 1024,
      );
    });

    test('byte formatter is honest at every scale', () {
      expect(AppCache.formatBytes(0), '0 B');
      expect(AppCache.formatBytes(512), '512 B');
      expect(AppCache.formatBytes(2048), '2.0 KB');
      expect(AppCache.formatBytes(3 * 1024 * 1024), '3.0 MB');
      expect(AppCache.formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
    });
  });

  group('CR-44 shared mock token ledger', () {
    test('legacy companion balance migrates once into tokens.balance',
        () async {
      final AppSettingsController settings = await testSettings(
        <String, Object>{'settings_prefs.companion.mockTokens': 30},
      );
      final MockTokenService service = MockTokenService(settings);
      expect(service.balance, 30);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('settings_prefs.tokens.balance'), 30);
      expect(prefs.containsKey('settings_prefs.companion.mockTokens'), isFalse);
    });

    test('grant, spend and refusal keep one append-only history', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      expect(service.grant(20), 20);
      expect(service.spend(15, title: 'Companion unlock', detail: 'Dazai'),
          isTrue);
      expect(service.spend(6), isFalse);
      expect(service.balance, 5);
      expect(service.history.length, 2);
      expect(service.history.first.kind, TokenEntryKind.spent);
      expect(service.history.first.delta, -15);
      expect(service.history.first.title, 'Companion unlock');
      expect(service.history.last.kind, TokenEntryKind.granted);
      expect(service.history.last.delta, 20);
      expect(service.spend(0), isFalse);
      expect(service.grant(0), 5);
    });

    test('daily reward and demo ads respect their limits', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      expect(service.claimDailyReward().amount, 3);
      expect(service.claimDailyReward().ok, isFalse);
      expect(service.balance, 3);

      for (int index = 0; index < 5; index++) {
        expect(service.claimAdReward().ok, isTrue);
        service.devClearAdCooldown();
      }
      expect(service.balance, 8);
      expect(service.claimAdReward().ok, isFalse);
      expect(service.adReward.capped, isTrue);
    });

    test('Premium redeems 169/549 and stacks onto an active expiry', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      expect(service.redeemPremium(tokens: 169, days: 7), isFalse);
      expect(service.balance, 0);

      service.grant(1000);
      expect(service.redeemPremium(tokens: 169, days: 7), isTrue);
      expect(service.premiumActive, isTrue);
      final DateTime first = service.premiumUntil!;
      expect(first.difference(DateTime.now()).inDays, greaterThanOrEqualTo(6));

      expect(service.redeemPremium(tokens: 549, days: 30), isTrue);
      expect(service.premiumUntil!.isAfter(first), isTrue);
      expect(service.balance, 282);
      expect(
        service.history
            .where((TokenLedgerEntry row) => row.kind == TokenEntryKind.spent)
            .length,
        2,
      );

      settings.setPrefString(
        'tokens.premiumUntil',
        DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      );
      expect(service.premiumActive, isFalse);
    });

    test('a new day resets the daily reward and ad counters', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService service = MockTokenService(settings);
      service.resetMock();
      expect(service.claimDailyReward().amount, 3);
      expect(service.claimAdReward().ok, isTrue);
      service.grant(37);
      expect(service.balance, 41);

      service.devAdvanceClock(const Duration(days: 1));
      expect(service.adReward.adsToday, 0);
      expect(service.dailyReward.claimedToday, isFalse);
      expect(service.claimDailyReward().amount, 3);
      expect(service.balance, 44);
    });

    test('release service is read-only and always empty', () {
      const ReadOnlyTokenService service = ReadOnlyTokenService();
      expect(service.balance, 0);
      expect(service.isMock, isFalse);
      expect(service.premiumActive, isFalse);
      expect(service.premiumUntil, isNull);
      expect(service.history, isEmpty);
      expect(service.dailyReward.available, isFalse);
      expect(service.adReward.available, isFalse);
      expect(service.inviteReward.available, isFalse);
      expect(service.spend(1), isFalse);
      expect(service.claimDailyReward().ok, isFalse);
      expect(service.claimAdReward().ok, isFalse);
      expect(service.claimInviteReward().ok, isFalse);
      expect(service.redeemPremium(tokens: 169, days: 7), isFalse);
    });
  });

  group('CR-43 wired surfaces', () {
    testWidgets('subtitle preview reflects size, colour, outline and position',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('player.subtitleSize', 'Large');
      settings.setPrefString('player.subtitleColour', 'Yellow');
      settings.setPrefString('player.subtitleOutline', 'Shadow');
      settings.setPrefString('player.subtitleBackground', 'Solid');
      settings.setPrefString('player.subtitlePosition', 'Top');

      await tester.pumpWidget(testApp(const PlayerSettingsScreen(), settings));
      await tester.pumpAndSettle();
      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('player-subtitle-preview')),
        const ValueKey<String>('player-settings-scroll'),
        step: 320,
        maxSteps: 30,
      );

      final Finder preview = find.text('Local subtitles preview');
      expect(preview, findsOneWidget);
      Text text = tester.widget<Text>(preview);
      expect(text.style?.fontSize, 24);
      expect(text.style?.color, const Color(0xFFFFF176));
      expect(text.style?.shadows?.length, 1);
      final Container frame = tester.widget<Container>(
        find.byKey(const ValueKey<String>('player-subtitle-preview')),
      );
      expect(frame.alignment, Alignment.topCenter);

      settings.setPrefString('player.subtitleSize', 'Small');
      settings.setPrefString('player.subtitleColour', 'White');
      settings.setPrefString('player.subtitleOutline', 'None');
      settings.setPrefString('player.subtitleBackground', 'Off');
      settings.setPrefString('player.subtitlePosition', 'Bottom');
      await tester.pumpAndSettle();
      text = tester.widget<Text>(preview);
      expect(text.style?.fontSize, 14);
      expect(text.style?.color, Colors.white);
      expect(text.style?.shadows, isNull);
      final Container bottomFrame = tester.widget<Container>(
        find.byKey(const ValueKey<String>('player-subtitle-preview')),
      );
      expect(bottomFrame.alignment, Alignment.center);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('the local player starts at the system picker scaffold',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('local-player-picker')),
        findsOneWidget,
      );
      expect(find.text('Play a local video'), findsOneWidget);
      expect(find.text('Choose video file'), findsOneWidget);
      expect(find.textContaining('Nothing is uploaded'), findsOneWidget);
      expect(find.textContaining('provider'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('startup content type is applied after Who is watching',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('app.startupType', 'Anime');
      settings.setContentType(ContentType.movieTv);

      await tester.pumpWidget(
        testApp(const ProfilePickerScreen(), settings),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      expect(settings.profileSelected, isTrue);
      expect(settings.contentType, ContentType.anime);
      expect(find.byType(RootShell), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('startup dock tab is selected on first build',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefString('app.startTab', 'Tokens');

      await tester.pumpWidget(testApp(const RootShell(), settings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      expect(
        find.byKey(const ValueKey<String>('tokens-premium-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('home-scroll')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
