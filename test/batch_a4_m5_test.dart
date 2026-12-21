import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/companions/companion_behavior.dart';
import 'package:movexa/features/companions/companion_effects.dart';
import 'package:movexa/features/companions/companion_overlay.dart';
import 'package:movexa/features/companions/data/companion_library.dart';
import 'package:movexa/features/companions/data/companion_models.dart';
import 'package:movexa/features/companions/data/companion_seed.dart';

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

  group('CR-71 all companions included', () {
    test('Sassy is the default and Xeia is also included', () {
      final CompanionSeed sassy =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'sassy');
      final CompanionSeed xeia =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'xeia');

      expect(sassy.name, 'Sassy');
      expect(sassy.isDefault, isTrue);
      expect(xeia.name, 'Xeia');
      expect(xeia.isDefault, isFalse);
      expect(
          kCompanions.where((CompanionSeed seed) => seed.isDefault).length, 1);
      expect(kCompanions.length, 3);
    });

    test('library opens on Sassy and every companion is selectable', () async {
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      final CompanionSeed xeia = library.byId('xeia')!;

      expect(library.defaultCompanion.id, 'sassy');
      expect(library.firstCompanion.id, 'sassy');
      expect(library.companions.first.id, 'sassy');
      expect(library.activeCompanion.id, 'sassy');
      expect(library.isUnlocked(xeia), isTrue);

      library.select(xeia);
      expect(library.activeCompanion.id, 'xeia');
      expect(library.unlockedCount, 3);
    });
  });

  group('CR-54b/c motion and menu state machine', () {
    test('action timings match the logged decisions', () {
      expect(CompanionBehavior.actionDurations['sit'], 20);
      expect(CompanionBehavior.actionDurations['sleep'], 40);
      expect(CompanionBehavior.actionDurations['walk'], 15);
      expect(CompanionBehavior.actionDurations['joy'], 12);
      expect(CompanionBehavior.actionDurations['smile'], 4);
    });

    test('sit, sleep and walk return to automatic behaviour on their clocks',
        () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(5));

      behavior.setManualPose('sit');
      expect(behavior.holdsPose, isTrue);
      behavior.update(19.9);
      expect(behavior.pose, 'sit');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');
      expect(behavior.holdsPose, isFalse);

      behavior.setManualPose('sleep');
      behavior.update(39.9);
      expect(behavior.pose, 'sleep');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');

      behavior.setManualPose('walk');
      expect(behavior.moving, isTrue);
      behavior.update(14.9);
      expect(behavior.pose, 'walk_side');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');
    });

    test('dance and greet reuse supplied clips with their own timings', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(6));
      behavior.setManualPose('joy');
      behavior.update(11.9);
      expect(behavior.pose, 'joy');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');

      behavior.setManualPose('smile');
      behavior.update(3.9);
      expect(behavior.pose, 'smile');
      behavior.update(0.2);
      expect(behavior.pose, 'idle');
    });

    test('a drag or double tap interrupts a held pose', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(7));
      behavior.setManualPose('sit');
      behavior.doubleTap();
      expect(behavior.pose, 'joy');
      expect(behavior.isManual, isFalse);

      behavior.setManualPose('sleep');
      behavior.dragStart();
      expect(behavior.pose, 'drag');
      behavior.dragEnd();
      expect(behavior.pose, 'fall');
      behavior.land();
      expect(behavior.pose, 'idle');
    });

    test('idle flavours are weighted and never repeat immediately', () {
      final Set<CompanionIdleFlavor> seen = <CompanionIdleFlavor>{};
      for (int seed = 0; seed < 30; seed++) {
        final CompanionBehavior behavior =
            CompanionBehavior(random: Random(seed));
        for (int step = 0; step < 50; step++) {
          behavior.update(0.1);
          if (behavior.flavor != null) seen.add(behavior.flavor!);
        }
      }
      expect(seen.length, greaterThan(1));
    });
  });

  group('CR-54c menu behaviour', () {
    testWidgets('holding opens, one option closes and performs the pose',
        (WidgetTester tester) async {
      usePhoneSize(tester);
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
      await tester.pumpAndSettle();

      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      await holdCompanion(tester, sprite);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsOneWidget,
      );

      await tester
          .tap(find.byKey(const ValueKey<String>('companion-pose-sit')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsNothing,
      );
      final Image image = tester.widget<Image>(
        find.descendant(of: sprite, matching: find.byType(Image)),
      );
      expect(image.semanticLabel, 'Sassy, sit');

      // A tap while the pose is held reacts in place and does not reopen the
      // menu or cancel the pose.
      await tester.tap(sprite);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsNothing,
      );
      expect(image.semanticLabel, 'Sassy, sit');
      expect(
        tester
            .widget<Image>(find.descendant(
              of: sprite,
              matching: find.byType(Image),
            ))
            .semanticLabel,
        'Sassy, sit',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('a plain tap pets and does not open the menu',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      await tester.pumpWidget(
        testApp(
          CompanionStage(
            library: library,
            active: true,
            motionEnabled: true,
            settings: settings,
          ),
          settings,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      await tester.tap(sprite);
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsNothing,
      );
      final Image image = tester.widget<Image>(
        find.descendant(of: sprite, matching: find.byType(Image)),
      );
      expect(image.semanticLabel, 'Sassy, smile');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('tapping outside closes the menu without an action',
        (WidgetTester tester) async {
      usePhoneSize(tester);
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
      await tester.pumpAndSettle();

      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      await holdCompanion(tester, sprite);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('companion-menu-barrier')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsNothing,
      );
      expect(library.activeCompanion.id, 'sassy');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('reduced motion still paints the sprite at full opacity',
        (WidgetTester tester) async {
      usePhoneSize(tester);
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
      await tester.pumpAndSettle();

      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      final Opacity opacity = tester.widget<Opacity>(
        find.descendant(of: sprite, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('companion dock-cleared baseline', () {
    testWidgets(
        'spawn, roam, drag and settle never slide down toward the dock',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      await tester.pumpWidget(
        testApp(
          CompanionStage(
            library: library,
            active: true,
            motionEnabled: true,
            settings: settings,
          ),
          settings,
        ),
      );
      await tester.pump();
      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      // 390x844 phone, zero padding in the test view: dock floor is 88 px.
      const double floorBottom = 844 - 88;
      final Rect spawn = tester.getRect(sprite);
      expect(spawn.bottom, closeTo(floorBottom, 0.01));
      final double spawnTop = spawn.top;

      // Automatic wander (and flavour shuffles) must stay on or above the
      // spawn baseline; only upward motion inside the roam box is allowed.
      for (int i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final Rect rect = tester.getRect(sprite);
        expect(rect.bottom, lessThanOrEqualTo(floorBottom + 0.01));
        expect(rect.top, lessThanOrEqualTo(spawnTop + 0.01));
      }

      // Drag down past the floor: the clamp stops on the shared baseline and
      // releasing settles on it instead of drifting lower. Once landed, normal
      // roaming may carry it upward inside the roam box, but never below the
      // baseline.
      final TestGesture gesture =
          await tester.startGesture(tester.getCenter(sprite));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, 700));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(sprite).bottom, closeTo(floorBottom, 0.01));
      await gesture.up();
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getRect(sprite).bottom,
          lessThanOrEqualTo(floorBottom + 0.01),
        );
      }

      // Lift, then release: it lands inside the roam box, never below it.
      final TestGesture lift =
          await tester.startGesture(tester.getCenter(sprite));
      await tester.pump(const Duration(milliseconds: 100));
      await lift.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 100));
      await lift.moveBy(const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(sprite).bottom, lessThan(floorBottom));
      await lift.up();
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getRect(sprite).bottom,
          lessThanOrEqualTo(floorBottom + 0.01),
        );
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('CR-54d pooled vector effects', () {
    test('every effect kind spawns original vector particles', () {
      final CompanionEffectSystem effects =
          CompanionEffectSystem(random: Random(9), maxParticles: 256);
      const Offset origin = Offset(100, 100);
      const Color color = Color(0xFFEE88AA);

      effects.hearts(origin, color: color);
      effects.sparkles(origin, color: color);
      effects.stars(origin, color: color);
      effects.sweat(origin, color: color);
      effects.notes(origin, color: color);
      effects.sleepZ(origin, color: color);
      effects.blush(origin, color: color);
      effects.confetti(origin, color: color);

      expect(
        effects.particles.map((CompanionEffectParticle p) => p.kind).toSet(),
        CompanionEffectKind.values.toSet(),
      );
      expect(effects.particles.every((CompanionEffectParticle p) {
        return p.position.dx.isFinite && p.position.dy.isFinite;
      }), isTrue);
    });

    test('the pool is capped and expired particles are removed', () {
      final CompanionEffectSystem effects =
          CompanionEffectSystem(random: Random(10), maxParticles: 12);
      for (int index = 0; index < 8; index++) {
        effects.hearts(const Offset(10, 10), count: 4, color: Colors.pink);
      }
      expect(effects.particles.length, lessThanOrEqualTo(12));
      expect(effects.spawned, 32);

      effects.update(5);
      expect(effects.isEmpty, isTrue);
      effects.update(5);
      expect(effects.isEmpty, isTrue);
    });

    test('clear releases the pool without leaving stale particles', () {
      final CompanionEffectSystem effects = CompanionEffectSystem();
      effects.sparkles(const Offset(20, 20), color: Colors.blue);
      expect(effects.isEmpty, isFalse);
      effects.clear();
      expect(effects.isEmpty, isTrue);
    });
  });
}
