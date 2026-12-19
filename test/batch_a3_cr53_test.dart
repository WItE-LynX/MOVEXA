import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/app_strings.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/share/share_service.dart';
import 'package:movexa/features/profiles/profile_dance.dart';
import 'package:movexa/features/profiles/profile_home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  test('share line and payload are exact constants', () {
    expect(AppStrings.shareLine, 'Loving MOVEXA? Share it with your friends!');
    expect(
      AppStrings.sharePayload,
      'MOVEXA: Your Gateway to Endless Fantasies.',
    );
    // The PR phrase was "if you like this app than pls..."; the shipping copy
    // must be grammatical and must not keep it.
    expect(AppStrings.shareLine, isNot(contains(' than ')));
  });

  testWidgets('profile V2 adds the pencil badge, the lift and the share line',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final double screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('profile-avatar-edit-badge')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('profile-share-line')),
      findsOneWidget,
    );
    expect(find.text(AppStrings.shareLine), findsOneWidget);

    // The banner height, picture and fade are unchanged: the banner still
    // occupies 44 % of the screen plus the 24 px overscan.
    final Size banner = tester.getSize(
      find.byKey(const ValueKey<String>('profile-banner')),
    );
    expect(banner.height, closeTo(screenHeight * 0.44 + 24, 1));

    // CR-53 asks for an extra 3-5 % of the screen height on top of the
    // existing CR-31 lift. At 390x844 that puts the avatar between 238.6 and
    // 255.4 logical pixels from the top.
    final double avatarTop = tester
        .getTopLeft(find.byKey(const ValueKey<String>('profile-avatar')))
        .dy;
    final double base = screenHeight * 0.44 - 88 * 0.55 - screenHeight * 0.05;
    expect(avatarTop, greaterThanOrEqualTo(base - screenHeight * 0.05 - 1));
    expect(avatarTop, lessThanOrEqualTo(base - screenHeight * 0.03 + 1));

    // The name, bio and stat cards ride up with the avatar.
    final double nameTop = tester
        .getTopLeft(find.byKey(const ValueKey<String>('profile-name')))
        .dy;
    final double statsTop = tester
        .getTopLeft(find.byKey(const ValueKey<String>('profile-stat-myList')))
        .dy;
    expect(nameTop, greaterThan(avatarTop));
    expect(statsTop, greaterThan(nameTop));
  });

  testWidgets('share chip sends the exact payload and falls back to copy',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
    await tester.pumpAndSettle();

    String? shared;
    String? copied;
    bool nativeShare = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ShareService.channel,
      (MethodCall call) async {
        if (call.method != 'shareText') return null;
        shared = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        return nativeShare;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ShareService.channel, null);
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final Finder share = find.byKey(const ValueKey<String>('profile-share'));
    await tester.scrollUntilVisible(
      share,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(share);
    await tester.pumpAndSettle();
    expect(shared, AppStrings.sharePayload);

    nativeShare = false;
    await tester.tap(share);
    await tester.pumpAndSettle();
    expect(copied, AppStrings.sharePayload);
    expect(find.text('Share text copied to the clipboard.'), findsOneWidget);
  });

  testWidgets('dance plays only when allowed and shows a still otherwise',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TickerMode(
          enabled: false,
          child: Center(
            child: ProfileDance(width: 200, reduceMotion: true),
          ),
        ),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('profile-dance')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('profile-dance-frame-60')),
      findsOneWidget,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ProfileDance(enabled: false)),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('profile-dance')), findsNothing);
  });

  testWidgets('dance playback advances frames and holds the still when paused',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ProfileDance(width: 200)),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('profile-dance-frame-0')),
      findsOneWidget,
    );

    // One second at 12 fps advances the 20 s loop to frame 12.
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('profile-dance-frame-12')),
      findsOneWidget,
    );

    // Pausing on reduce motion switches to the still frame and stays there:
    // no late controller tick may overwrite it with a playback frame.
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ProfileDance(width: 200, reduceMotion: true)),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('profile-dance-frame-60')),
      findsOneWidget,
    );
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const ValueKey<String>('profile-dance-frame-60')),
      findsOneWidget,
    );
  });

  test('profile dance setting persists', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.profileDanceEnabled, isFalse);
    settings.setProfileDanceEnabled(true);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettingsController restored = AppSettingsController(prefs);
    expect(restored.profileDanceEnabled, isTrue);
  });

  testWidgets('dance frame cut is 240 lossy transparent WebP frames under 8 MB',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      int total = 0;
      for (int index = 0; index < profileDanceFrameCount; index++) {
        final ByteData data =
            await rootBundle.load(profileDanceFrameAsset(index));
        expect(data.lengthInBytes, greaterThan(500));
        total += data.lengthInBytes;
      }
      expect(total, lessThanOrEqualTo(8 * 1024 * 1024));

      final ByteData first = await rootBundle.load(profileDanceFrameAsset(0));
      final ui.Codec codec = await ui.instantiateImageCodec(
        first.buffer.asUint8List(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      expect(frame.image.width, 360);
      expect(frame.image.height, 386);
      final ByteData rgba = (await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final Uint8List pixels = rgba.buffer.asUint8List();
      expect(pixels[3], 0, reason: 'corner must be transparent');
      frame.image.dispose();
      codec.dispose();
    });
  });
}
