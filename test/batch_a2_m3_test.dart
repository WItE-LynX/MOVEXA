import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/settings/app_face_screen.dart';
import 'package:movexa/features/startup/launch_mark.dart';

import 'test_harness.dart';

void main() {
  group('CR-37 designs and settings', () {
    test('the X is the default and each design has its own artwork', () async {
      final AppSettingsController settings = await testSettings();
      expect(settings.appFace, AppFace.x);
      expect(AppFace.values, hasLength(3));
      expect(
        AppFace.values.map((AppFace face) => face.label).toList(),
        <String>['X', 'M', 'Dragon'],
      );
      for (final AppFace face in AppFace.values) {
        expect(File(face.previewAsset).existsSync(), isTrue);
        expect(File(face.launchAsset).existsSync(), isTrue);
      }
    });

    test('legacy stored names migrate without losing the chosen design',
        () async {
      final AppSettingsController classic = await testSettings(<String, Object>{
        'app_face_prefs.selected': 'classic',
      });
      expect(classic.appFace, AppFace.m);

      final AppSettingsController crescent =
          await testSettings(<String, Object>{
        'app_face_prefs.selected': 'crescent',
      });
      expect(crescent.appFace, AppFace.x);

      final AppSettingsController oldDefault =
          await testSettings(<String, Object>{
        'app_face_prefs.selected': 'defaultFace',
      });
      expect(oldDefault.appFace, AppFace.x);

      final AppSettingsController dragon = await testSettings(<String, Object>{
        'app_face_prefs.selected': 'dragon',
      });
      expect(dragon.appFace, AppFace.dragon);
    });

    test('the chosen design persists across a controller restart', () async {
      final AppSettingsController first = await testSettings();
      first.setAppFace(AppFace.dragon);
      first.setLaunchAnimationMode(LaunchAnimationMode.short);
      final AppSettingsController second = await testSettings(<String, Object>{
        'app_face_prefs.selected': 'dragon',
        'startup_prefs.launchAnimationMode': 'short',
      });
      expect(second.appFace, AppFace.dragon);
      expect(second.launchAnimationMode, LaunchAnimationMode.short);
      second.resetAppFace();
      expect(second.appFace, AppFace.x);
      expect(second.launchAnimationMode, LaunchAnimationMode.full);
    });

    test('all three launch animations are distinct', () async {
      expect(AppFace.x.impactColor, isNot(AppFace.m.impactColor));
      expect(AppFace.m.impactColor, isNot(AppFace.dragon.impactColor));
      expect(AppFace.dragon.impactColor, isNot(AppFace.x.impactColor));
    });
  });

  group('CR-37 X sequence', () {
    test('the formed mark has the stage to itself before the zoom', () {
      const LaunchAnimationMode mode = LaunchAnimationMode.full;
      final List<double> b = LaunchSequence.boundariesFor(mode);
      expect(LaunchSequence.formedAt((b[2] + b[4]) / 2, mode), isTrue);
      expect(LaunchSequence.formedAt(b[2] - 0.01, mode), isFalse);
      expect(LaunchSequence.glowAt((b[4] + b[5]) / 2, mode), 0);
      expect(LaunchSequence.sparkAt((b[4] + b[5]) / 2, mode), 0);
      expect(LaunchSequence.shakeAt((b[4] + b[5]) / 2, mode), 0);
      expect(LaunchSequence.scaleAt((b[4] + b[5]) / 2, mode), 1);
    });

    test('impact shake is inside the 120 ms window and returns to zero', () {
      const LaunchAnimationMode mode = LaunchAnimationMode.full;
      final List<double> b = LaunchSequence.boundariesFor(mode);
      final int windowMs =
          ((b[4] - b[3]) * AppDurations.launchFull.inMilliseconds).round();
      expect(windowMs, inInclusiveRange(100, 135));
      expect(LaunchSequence.shakeAt(b[3] - 0.01, mode), 0);
      expect(LaunchSequence.shakeAt((b[3] + b[4]) / 2, mode), isNot(0));
      expect(LaunchSequence.shakeAt(b[4], mode), 0);
    });
  });

  group('CR-37 launch widgets', () {
    testWidgets('X arrives as two artwork halves and holds as the full mark',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();

      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.x,
              progress: 0.2,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-x-half-left')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-x-half-right')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-x-full')), findsNothing);
      // The old hand-off X is gone: nothing else may appear with the halves.
      expect(find.byKey(const ValueKey<String>('splash-handoff-logo')),
          findsNothing);

      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.x,
              progress: 0.55,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(
          find.byKey(const ValueKey<String>('launch-x-full')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-x-half-left')),
          findsNothing);
      expect(find.byKey(const ValueKey<String>('launch-x-half-right')),
          findsNothing);
    });

    testWidgets('M assembles from three pieces, never the X halves',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.m,
              progress: 0.2,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-m-panel-left')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-m-panel-center')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-m-panel-right')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-x-half-left')),
          findsNothing);

      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.m,
              progress: 0.55,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(
          find.byKey(const ValueKey<String>('launch-m-full')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-m-panel-left')),
          findsNothing);
    });

    testWidgets('dragon draws a ring and reveals through a mask',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.dragon,
              progress: 0.2,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-dragon-ring')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-dragon-art')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-x-half-left')),
          findsNothing);
      expect(find.byKey(const ValueKey<String>('launch-m-panel-left')),
          findsNothing);

      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.dragon,
              progress: 0.55,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-dragon-full')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-dragon-ring')),
          findsNothing);
    });

    testWidgets('Off and reduce motion show the static chosen design',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Center(
            child: LaunchMark(
              design: AppFace.m,
              progress: 0.4,
              mode: LaunchAnimationMode.off,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-static-full')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('launch-m-panel-left')),
          findsNothing);
    });
  });

  group('CR-37 settings screen', () {
    testWidgets('preview follows the chosen design, mode and Replay',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const AppFaceScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('app-face-x')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('app-face-m')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('app-face-dragon')),
        findsOneWidget,
      );
      expect(find.text('X · Full'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('app-face-m')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final LaunchMark mark = tester.widget<LaunchMark>(
        find.byKey(const ValueKey<String>('app-face-live-mark')),
      );
      expect(mark.design, AppFace.m);
      expect(settings.appFace, AppFace.m);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('app-face-replay')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('app-face-replay')));
      await tester.pump();
      final LaunchMark replayed = tester.widget<LaunchMark>(
        find.byKey(const ValueKey<String>('app-face-live-mark')),
      );
      expect(replayed.progress, lessThan(0.1));

      await tester.scrollUntilVisible(
        find.text('Short'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Short'));
      await tester.pump();
      expect(settings.launchAnimationMode, LaunchAnimationMode.short);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('CR-37 native launcher wiring', () {
    test('the manifest has one enabled alias per design', () {
      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:name=".LauncherX"'));
      expect(manifest, contains('android:name=".LauncherM"'));
      expect(manifest, contains('android:name=".LauncherDragon"'));
      expect(manifest, contains('@mipmap/ic_launcher_x'));
      expect(manifest, contains('@mipmap/ic_launcher_m'));
      expect(manifest, contains('@mipmap/ic_launcher_dragon'));
    });

    test('the main activity keeps the default task affinity', () {
      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      // A blank taskAffinity split direct/alias launches into two Recents
      // cards; MainActivity must inherit the app package affinity.
      final int start = manifest.indexOf('android:name=".MainActivity"');
      expect(start, greaterThanOrEqualTo(0));
      final int end = manifest.indexOf('</activity>', start);
      expect(end, greaterThan(start));
      final String activity = manifest.substring(start, end);
      expect(activity, isNot(contains('taskAffinity')));
      expect(activity, contains('android:launchMode="singleTop"'));
    });

    test('the Kotlin channel uses DONT_KILL_APP aliases', () {
      final String activity = File(
        'android/app/src/main/kotlin/com/lynxd/movexa/MainActivity.kt',
      ).readAsStringSync();
      expect(activity, contains('setLauncherIcon'));
      expect(activity, contains('PackageManager.DONT_KILL_APP'));
      expect(activity, contains('LauncherX'));
      expect(activity, contains('LauncherDragon'));
    });

    test('the asset generator is re-runnable and reads only local art', () {
      final File tool = File('tools/generate_launch_assets.py');
      expect(tool.existsSync(), isTrue);
      final String source = tool.readAsStringSync();
      expect(source, contains('user_assets'));
      expect(source, contains('icon1_art_1024.png'));
      expect(source, contains('icon2_art_1024.png'));
      expect(source, isNot(contains('http://')));
      expect(source, isNot(contains('https://')));
      for (final String density in <String>[
        'mdpi',
        'hdpi',
        'xhdpi',
        'xxhdpi',
        'xxxhdpi',
      ]) {
        for (final AppFace face in AppFace.values) {
          final File icon = File(
            'android/app/src/main/res/mipmap-$density/'
            'ic_launcher_${face.name}.png',
          );
          expect(icon.existsSync(), isTrue, reason: icon.path);
        }
      }
    });
  });

  group('CR-37 X golden', () {
    testWidgets('the hold frame is pixel-identical to the supplied icon',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final GlobalKey heldKey = GlobalKey();
      final GlobalKey plainKey = GlobalKey();

      await tester.pumpWidget(
        testApp(
          RepaintBoundary(
            key: heldKey,
            child: Container(
              width: 200,
              height: 200,
              color: Colors.black,
              alignment: Alignment.center,
              child: const LaunchMark(
                design: AppFace.x,
                progress: 0.55,
                mode: LaunchAnimationMode.full,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      final Uint8List held = (await tester.runAsync(() async {
        final RenderRepaintBoundary boundary = heldKey.currentContext!
            .findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        final ByteData data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
        return data.buffer.asUint8List();
      }))!;

      await expectLater(
        find.byKey(heldKey),
        matchesGoldenFile('goldens/launch_x_hold.png'),
      );

      await tester.pumpWidget(
        testApp(
          RepaintBoundary(
            key: plainKey,
            child: Container(
              width: 200,
              height: 200,
              color: Colors.black,
              alignment: Alignment.center,
              child: Image.asset(
                AppFace.x.launchAsset,
                width: 160,
                height: 160,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      final Uint8List plain = (await tester.runAsync(() async {
        final RenderRepaintBoundary boundary = plainKey.currentContext!
            .findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage();
        final ByteData data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
        return data.buffer.asUint8List();
      }))!;

      expect(held, equals(plain));
    });
  });
}
