import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/tokens/token_service.dart';
import 'package:movexa/features/companions/companion_behavior.dart';
import 'package:movexa/features/companions/companion_blink.dart';
import 'package:movexa/features/companions/companion_effects.dart';
import 'package:movexa/features/companions/companion_overlay.dart';
import 'package:movexa/features/companions/companion_physics.dart';
import 'package:movexa/features/companions/data/companion_library.dart';
import 'package:movexa/features/companions/data/companion_models.dart';
import 'package:movexa/features/companions/data/companion_seed.dart';
import 'package:movexa/features/settings/companion_artwork_screen.dart';

import 'test_harness.dart';

Future<void> holdCompanion(WidgetTester tester, Finder sprite) async {
  final TestGesture gesture =
      await tester.startGesture(tester.getCenter(sprite));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CR-47 supplied metadata', () {
    test('every used frame has a used rectangle and centring stays available',
        () {
      expect(kCompanions.length, 143);
      int shiftedFrames = 0;
      for (final CompanionSeed seed in kCompanions) {
        for (final int frame in seed.usedFrames) {
          final CompanionRect? rect = seed.frameRect(frame);
          expect(rect, isNotNull, reason: '${seed.id} frame$frame');
          expect(rect!.width, greaterThan(0), reason: '${seed.id} frame$frame');
          expect(rect.height, greaterThan(0), reason: '${seed.id} frame$frame');
          final double shift = seed.frameShift(frame);
          if (shift.abs() > 0.01) shiftedFrames++;
          expect(shift.isFinite, isTrue, reason: '${seed.id} frame$frame');
        }
      }
      // Walking frames are not all centred in their source canvas; the
      // correction is what stops them popping sideways.
      expect(shiftedFrames, greaterThan(0));
    });

    test('only Hitori and Dazai carry blink boxes; Dazai and Gojo relabel', () {
      final CompanionSeed hitori =
          kCompanions.firstWhere((CompanionSeed s) => s.id == 'hitori');
      final CompanionSeed osage =
          kCompanions.firstWhere((CompanionSeed s) => s.id == '16xux7jd');
      final CompanionSeed dazai =
          kCompanions.firstWhere((CompanionSeed s) => s.id == 'dazai');
      final CompanionSeed gojo =
          kCompanions.firstWhere((CompanionSeed s) => s.id == 'gojo');

      expect(hitori.id, 'hitori');
      expect(hitori.free, isFalse);
      expect(hitori.tokenPrice, 90);
      expect(osage.free, isTrue);
      expect(osage.tokenPrice, 0);
      expect(hitori.eyesFor(1), isNotEmpty);
      expect(dazai.eyesFor(1), isNotEmpty);
      expect(gojo.eyes, isEmpty);
      expect(dazai.poseLabel('guitar', 'Guitar'), 'Hum');
      expect(dazai.poseLabel('box', 'Box'), 'Clone');
      expect(gojo.poseLabel('guitar', 'Guitar'), 'Energy');
      expect(gojo.poseLabel('box', 'Box'), 'Clone');
      expect(hitori.poseLabel('guitar', 'Guitar'), 'Guitar');
      expect(
        kCompanions.where((CompanionSeed seed) => seed.free).length,
        1,
      );
      expect(
        kCompanions
            .where((CompanionSeed seed) => !seed.free)
            .every((CompanionSeed seed) => seed.tokenPrice == 90),
        isTrue,
      );
      expect(hitori.skinColor.a, 1.0);
      expect(hitori.lashColor.a, 1.0);
    });
  });

  group('CR-47 blink and effects', () {
    test('blink opens for 0.13 s and only on allowed frames', () {
      final CompanionBlink blink = CompanionBlink(
        random: Random(3),
        firstWait: 0.05,
      );
      expect(blink.isBlinking, isFalse);
      blink.update(0.1, canBlink: true);
      expect(blink.isBlinking, isTrue);
      blink.update(0.05, canBlink: true);
      expect(blink.lidAlpha, greaterThan(0.9));
      blink.update(0.2, canBlink: true);
      expect(blink.isBlinking, isFalse);
      blink.update(0.5, canBlink: false);
      expect(blink.isBlinking, isFalse);
    });

    test('hearts and sparkles spawn, move, cap and expire', () {
      final CompanionEffectSystem fx = CompanionEffectSystem(
        random: Random(7),
        maxParticles: 24,
      );
      fx.hearts(Offset.zero, color: const Color(0xFFFF7FA8));
      expect(fx.particles.length, 3);
      expect(
          fx.particles.every((CompanionEffectParticle p) =>
              p.kind == CompanionEffectKind.heart),
          isTrue);
      fx.sparkles(const Offset(10, 10), color: const Color(0xFFFFE07A));
      expect(fx.particles.length, 10);
      expect(fx.particles.last.age, 0);
      fx.update(0.1);
      expect(fx.particles.first.age, closeTo(0.1, 0.0001));
      expect(fx.particles.first.position, isNot(Offset.zero));
      for (int index = 0; index < 20; index++) {
        fx.hearts(Offset.zero, color: const Color(0xFFFF7FA8));
      }
      expect(fx.particles.length, lessThanOrEqualTo(24));
      fx.update(3);
      expect(fx.isEmpty, isTrue);
    });
  });

  group('CR-47 throw physics', () {
    test('drag velocity is limited and scaled like the reference', () {
      final Offset slow = CompanionThrow.velocityFromDrag(const Offset(100, 0));
      expect(slow.dx, closeTo(55, 0.001));
      final Offset fast =
          CompanionThrow.velocityFromDrag(const Offset(2000, -2000));
      expect(fast.distance, closeTo(760 * 0.55, 0.01));
    });

    test('friction slows the throw, edges bounce and it settles', () {
      const Rect bounds = Rect.fromLTRB(0, 0, 100, 100);
      final CompanionThrowStep first = CompanionThrow.step(
        position: const Offset(50, 50),
        velocity: const Offset(300, 0),
        bounds: bounds,
        dt: 1 / 60,
      );
      expect(first.velocity.dx, lessThan(300));
      expect(first.position.dx, greaterThan(50));
      expect(first.settled, isFalse);

      final CompanionThrowStep wall = CompanionThrow.step(
        position: const Offset(95, 50),
        velocity: const Offset(400, 0),
        bounds: bounds,
        dt: 0.1,
      );
      expect(wall.position.dx, 100);
      expect(wall.velocity.dx, lessThan(0));
      expect(wall.bounced, isTrue);

      final CompanionThrowStep corner = CompanionThrow.step(
        position: const Offset(2, 2),
        velocity: const Offset(-300, -300),
        bounds: bounds,
        dt: 0.1,
      );
      expect(corner.position, Offset.zero);
      expect(corner.velocity.dx, greaterThanOrEqualTo(0));
      expect(corner.velocity.dy, greaterThanOrEqualTo(0));

      final CompanionThrowStep settled = CompanionThrow.step(
        position: const Offset(50, 50),
        velocity: const Offset(15, 0),
        bounds: bounds,
        dt: 1 / 60,
      );
      expect(settled.settled, isTrue);
      expect(settled.velocity, Offset.zero);
    });
  });

  group('CR-47 pose menu behaviour', () {
    test('menu order is fixed and manual poses use supplied durations', () {
      expect(CompanionBehavior.poseMenuOrder, <String>[
        'idle',
        'walk',
        'sit',
        'sleep',
        'smile',
        'shy',
        'joy',
        'angry',
        'sad',
        'guitar',
        'box',
        'roll',
        'close',
      ]);
      final CompanionBehavior behavior = CompanionBehavior(random: Random(4));
      behavior.setManualPose('guitar');
      expect(behavior.pose, 'guitar');
      expect(behavior.isManual, isTrue);
      behavior.update(4.9);
      expect(behavior.pose, 'guitar');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');

      behavior.setManualPose('sit');
      expect(behavior.pose, 'sit');
      behavior.update(19);
      expect(behavior.pose, 'sit');
      behavior.update(1.1);
      expect(behavior.pose, 'idle');

      behavior.setManualPose('roll');
      expect(behavior.pose, 'roll');
      expect(behavior.moving, isTrue);
    });
  });

  testWidgets('CR-47 hold opens the pose panel, labels and gallery action',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    bool gallery = false;
    await tester.pumpWidget(
      testApp(
        CompanionStage(
          library: library,
          active: true,
          motionEnabled: false,
          settings: settings,
          onOpenGallery: () => gallery = true,
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    final Finder sprite =
        find.byKey(const ValueKey<String>('companion-sprite'));
    expect(sprite, findsOneWidget);
    await holdCompanion(tester, sprite);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('companion-pose-panel')),
      findsOneWidget,
    );
    expect(find.text('Idle'), findsOneWidget);
    expect(find.text('Guitar'), findsOneWidget);
    expect(find.text('Roll'), findsOneWidget);
    expect(find.text('Companions'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('companion-pose-gallery')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(gallery, isTrue);
    expect(
      find.byKey(const ValueKey<String>('companion-pose-panel')),
      findsNothing,
    );

    await holdCompanion(tester, sprite);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('companion-pose-joy')));
    await tester.pump();
    final Image spriteImage = tester.widget<Image>(
      find.descendant(of: sprite, matching: find.byType(Image)),
    );
    expect(spriteImage.semanticLabel, 'Osage-chan, joy');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-47 Dazai pose labels use the supplied overrides',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final MockTokenService tokens = MockTokenService(settings);
    tokens.grant(90);
    final CompanionLibrary library = CompanionLibrary(
      settings: settings,
      tokens: tokens,
    );
    final CompanionSeed dazai = library.byId('dazai')!;
    expect(library.unlock(dazai), CompanionUnlockResult.unlocked);
    library.select(dazai);

    await tester.pumpWidget(
      testApp(
        CompanionStage(
          library: library,
          active: true,
          motionEnabled: false,
          settings: settings,
        ),
        settings,
      ),
    );
    await tester.pumpAndSettle();
    await holdCompanion(
      tester,
      find.byKey(const ValueKey<String>('companion-sprite')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hum'), findsOneWidget);
    expect(find.text('Clone'), findsOneWidget);
    expect(find.text('Guitar'), findsNothing);
    expect(find.text('Box'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-47 settings expose the 30 fps cap and every companion option',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const CompanionArtworkScreen(), settings),
    );
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('companion-roam')), findsOneWidget);
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('companion-fps')),
      const ValueKey<String>('settings-page-Companion and artwork'),
    );
    expect(find.text('30 fps'), findsOneWidget);
    expect(find.text('24 fps'), findsNothing);
    expect(
      settings.getPref<bool>(CompanionLibrary.roamKey, true),
      isTrue,
    );
    expect(settings.getPref<int>(CompanionLibrary.fpsKey, 30), 30);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-47 overlay pushes the full-screen gallery',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
    final CompanionRouteTracker tracker = CompanionRouteTracker();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: AppTheme.build(light: false, accent: settings.accent),
          navigatorObservers: <NavigatorObserver>[tracker],
          onGenerateRoute: (RouteSettings routeSettings) =>
              MaterialPageRoute<void>(
            settings: const RouteSettings(name: 's04Home'),
            builder: (_) => const Scaffold(body: Center(child: Text('Home'))),
          ),
          builder: (BuildContext context, Widget? child) {
            return CompanionOverlay(
              tracker: tracker,
              motionEnabled: false,
              navigatorKey: navigatorKey,
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Finder sprite =
        find.byKey(const ValueKey<String>('companion-sprite'));
    await holdCompanion(tester, sprite);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('companion-pose-gallery')),
    );
    await tester.pumpAndSettle();
    expect(find.text('143 companions'), findsOneWidget);
    expect(navigatorKey.currentState!.canPop(), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-47 uses 96 px on phones and 120 px on desktop',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final AppSettingsController settings = await testSettings();
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    await tester.pumpWidget(
      testApp(
        CompanionStage(
          library: library,
          active: true,
          motionEnabled: false,
          settings: settings,
        ),
        settings,
      ),
    );
    await tester.pump();
    final Finder sprite =
        find.byKey(const ValueKey<String>('companion-sprite'));
    expect(tester.getSize(sprite).width, closeTo(96, 0.001));
    expect(tester.getSize(sprite).height, closeTo(96, 0.001));

    library.setSize(CompanionSize.large);
    await tester.pumpWidget(
      testApp(
        CompanionStage(
          library: library,
          active: true,
          motionEnabled: false,
          settings: settings,
        ),
        settings,
      ),
    );
    await tester.pump();
    expect(tester.getSize(sprite).width, closeTo(96 * 1.35, 0.001));

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(
      testApp(
        CompanionStage(
          library: library,
          active: true,
          motionEnabled: false,
          settings: settings,
        ),
        settings,
      ),
    );
    await tester.pump();
    expect(tester.getSize(sprite).width, closeTo(120 * 1.35, 0.001));
    debugDefaultTargetPlatformOverride = null;

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
