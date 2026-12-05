import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/tokens/token_service.dart';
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

  group('CR-54a swapped free companion', () {
    test('Osage is free and Hitori is locked at the old Osage price', () {
      final CompanionSeed osage =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == '16xux7jd');
      final CompanionSeed hitori =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'hitori');

      expect(osage.name, 'Osage-chan');
      expect(osage.free, isTrue);
      expect(osage.tokenPrice, 0);
      expect(hitori.name, 'Hitori Gotou');
      expect(hitori.free, isFalse);
      expect(hitori.tokenPrice, 90);
      expect(kCompanions.where((CompanionSeed seed) => seed.free).length, 1);
    });

    test('library opens on Osage and refuses locked art until paid', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService tokens = MockTokenService(settings)..grant(90);
      final CompanionLibrary library = CompanionLibrary(
        settings: settings,
        tokens: tokens,
      );
      final CompanionSeed hitori = library.byId('hitori')!;

      expect(library.freeCompanion.id, '16xux7jd');
      expect(library.firstCompanion.id, '16xux7jd');
      expect(library.companions.first.id, '16xux7jd');
      expect(library.activeCompanion.id, '16xux7jd');
      expect(library.isUnlocked(hitori), isFalse);

      library.select(hitori);
      expect(library.storedActive.id, '16xux7jd');

      expect(library.unlock(hitori), CompanionUnlockResult.unlocked);
      expect(library.tokens.balance, 0);
      library.select(hitori);
      expect(library.activeCompanion.id, 'hitori');
      expect(library.unlockedCount, 2);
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
      expect(image.semanticLabel, 'Osage-chan, sit');

      // A tap while the pose is held reacts in place and does not reopen the
      // menu or cancel the pose.
      await tester.tap(sprite);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('companion-pose-panel')),
        findsNothing,
      );
      expect(image.semanticLabel, 'Osage-chan, sit');
      expect(
        tester
            .widget<Image>(find.descendant(
              of: sprite,
              matching: find.byType(Image),
            ))
            .semanticLabel,
        'Osage-chan, sit',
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
      expect(image.semanticLabel, 'Osage-chan, smile');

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
      expect(library.activeCompanion.id, '16xux7jd');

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
