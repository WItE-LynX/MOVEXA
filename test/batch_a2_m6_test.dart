import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/companions/companion_behavior.dart';
import 'package:movexa/features/companions/companion_overlay.dart';
import 'package:movexa/features/companions/data/companion_library.dart';
import 'package:movexa/features/companions/data/companion_models.dart';
import 'package:movexa/features/companions/data/companion_seed.dart';
import 'package:movexa/features/senpai/senpai_screen.dart';
import 'package:movexa/features/settings/companion_artwork_screen.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CR-42 seed and assets', () {
    test('Sassy, Xeia and LynX are seeded with Sassy as the default', () {
      expect(kCompanions.length, 3);
      final CompanionSeed sassy =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'sassy');
      final CompanionSeed xeia =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'xeia');
      final CompanionSeed lynx =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'lynx');
      expect(sassy.isDefault, isTrue);
      expect(xeia.isDefault, isFalse);
      expect(lynx.isDefault, isFalse);
      expect(lynx.name, 'LynX');
      expect(lynx.frameCount, 30);
      expect(
        kCompanions.where((CompanionSeed seed) => seed.isDefault).length,
        1,
      );
      final Set<String> ids = <String>{};
      for (final CompanionSeed seed in kCompanions) {
        expect(ids.add(seed.id), isTrue, reason: seed.id);
        expect(seed.clips.length, 21, reason: seed.id);
        expect(seed.usedFrames, isNotEmpty, reason: seed.id);
        expect(seed.usedFrames.length, seed.frameCount, reason: seed.id);
        expect(seed.frameAsset(seed.previewFrame), seed.previewAsset);
        expect(seed.accentColor.a, greaterThan(0));
      }
    });

    testWidgets('every preview asset is declared in pubspec and loads',
        (WidgetTester tester) async {
      for (final CompanionSeed seed in kCompanions) {
        final ByteData data = await rootBundle.load(seed.previewAsset);
        expect(data.lengthInBytes, greaterThan(0), reason: seed.previewAsset);
      }
    });
  });

  group('CR-42 library', () {
    test('default companion is active and every companion can be selected',
        () async {
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      final CompanionSeed xeia = library.byId('xeia')!;

      expect(library.activeCompanion.id, 'sassy');
      expect(library.defaultCompanion.id, 'sassy');
      expect(library.visible, isTrue);
      expect(library.isUnlocked(xeia), isTrue);
      expect(library.unlockedCount, 3);

      library.select(xeia);
      expect(library.storedActive.id, 'xeia');
      expect(library.activeCompanion.id, 'xeia');

      final CompanionLibrary restored = CompanionLibrary(settings: settings);
      expect(restored.activeCompanion.id, 'xeia');
    });

    test('reset restores presentation but keeps the selected companion',
        () async {
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      final CompanionSeed xeia = library.byId('xeia')!;
      library.select(xeia);
      library.setSize(CompanionSize.large);
      library.setSpeed(CompanionSpeed.fast);
      library.setRoamAnywhere(true);
      library.setReactions(false);
      library.setScope(CompanionShowScope.allScreens);
      library.setIdleBehaviour(CompanionIdleBehaviour.sleep);
      library.setFrameRateCap(12);
      library.setWatchTogether(true);

      library.resetPreferences();

      expect(library.activeCompanion.id, 'sassy');
      expect(library.size, CompanionSize.medium);
      expect(library.speed, CompanionSpeed.normal);
      expect(library.roamAnywhere, isTrue);
      expect(library.reactions, isTrue);
      expect(library.scope, CompanionShowScope.mainTabs);
      expect(library.idleBehaviour, CompanionIdleBehaviour.wander);
      expect(library.frameRateCap, 30);
      expect(library.watchTogether, isFalse);
    });
  });

  group('CR-42 behaviour', () {
    test('wander request is consumed once and arrival resets the pose', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(4));
      bool requested = false;
      for (int index = 0; index < 200 && !requested; index++) {
        behavior.update(0.1);
        requested = behavior.consumeWalkRequest();
      }
      expect(requested, isTrue);
      expect(behavior.pose, 'walk_side');
      expect(behavior.moving, isTrue);
      expect(behavior.consumeWalkRequest(), isFalse);

      behavior.arrive();
      expect(behavior.pose, 'idle');
      expect(behavior.moving, isFalse);
    });

    test('idle sits, then sleeps after the timed hold', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(2));
      for (int step = 0; step < 600 && behavior.pose != 'sit'; step++) {
        behavior.update(0.1);
        if (behavior.moving) behavior.arrive();
      }
      expect(behavior.pose, 'sit');
      behavior.update(19.9);
      expect(behavior.pose, 'sit');
      behavior.update(0.2);
      expect(behavior.pose, 'sleep');
    });

    test('watch together holds sit or sleep and never wanders', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(5));
      behavior.watchPose('sit');
      for (int step = 0; step < 120; step++) {
        behavior.update(1);
        expect(behavior.consumeWalkRequest(), isFalse);
      }
      expect(behavior.pose, 'sit');
      expect(behavior.moving, isFalse);

      behavior.watchPose('sleep');
      behavior.update(600);
      expect(behavior.pose, 'sleep');
      expect(behavior.moving, isFalse);
    });

    test('touch and drag rules use only supplied clips', () {
      final CompanionBehavior behavior = CompanionBehavior(random: Random(9));
      behavior.tap();
      expect(behavior.pose, 'smile');
      behavior.update(1.7);
      expect(behavior.pose, 'idle');

      behavior.doubleTap();
      expect(behavior.pose, 'joy');

      behavior.dragStart();
      expect(behavior.pose, 'drag');
      behavior.dragEnd();
      expect(behavior.pose, 'fall');
      behavior.update(0.6);
      expect(behavior.pose, 'fall');
      behavior.land();
      expect(behavior.pose, 'idle');

      behavior.reactionsEnabled = false;
      behavior.tap();
      expect(behavior.pose, 'idle');
    });
  });

  test('CR-42 visibility policy covers scopes, popups and immersive routes',
      () {
    bool show({
      String? route,
      bool popup = false,
      bool resumed = true,
      bool enabled = true,
      bool unlocked = true,
      bool watchTogether = false,
      CompanionShowScope scope = CompanionShowScope.mainTabs,
    }) {
      return CompanionVisibilityPolicy.shouldShow(
        routeName: route,
        popupOpen: popup,
        scope: scope,
        enabled: enabled,
        unlocked: unlocked,
        appResumed: resumed,
        watchTogether: watchTogether,
      );
    }

    expect(show(), isTrue);
    expect(show(popup: true), isFalse);
    expect(show(resumed: false), isFalse);
    expect(show(enabled: false), isFalse);
    expect(show(unlocked: false), isFalse);
    expect(show(route: 's04Home'), isTrue);
    expect(show(route: 's40Settings'), isFalse);
    expect(show(route: 's40Settings', scope: CompanionShowScope.allScreens),
        isTrue);
    expect(
      show(route: 's04Home', scope: CompanionShowScope.home),
      isFalse,
    );
    for (final String route in <String>[
      's31Player',
      's32DrmPlayer',
      's33TvPlayer',
      's34MangaReader',
      's35NovelReader',
      's62PhonePlayer',
      's37',
      'TrailerScreen',
      's92TrailerScreen',
    ]) {
      expect(
        show(route: route, scope: CompanionShowScope.allScreens),
        isFalse,
        reason: route,
      );
    }

    // Watch together is the only switch that brings the companion onto a
    // player, and it must never leak onto a reader.
    expect(show(route: 's31Player', watchTogether: true), isTrue);
    expect(show(route: 'LocalVideoPlayerScreen', watchTogether: true), isTrue);
    expect(show(route: 's34MangaReader', watchTogether: true), isFalse);
    expect(show(route: 's35NovelReader', watchTogether: true), isFalse);
  });

  testWidgets('CR-42 gallery summons any included companion',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SenpaiScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('3 companions'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('companion-card-sassy')),
        findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('companion-dev-menu')), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('companion-balance')), findsNothing);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('companion-action-xeia')),
      const ValueKey<String>('senpai-screen'),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('companion-action-xeia')),
    );
    await tester.pumpAndSettle();

    expect(
      settings.getPref<String>(CompanionLibrary.activeKey, ''),
      'xeia',
    );

    await tester.drag(
      find.byKey(const ValueKey<String>('senpai-screen')),
      const Offset(0, 2000),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('companion-active-toggle')),
    );
    await tester.pumpAndSettle();
    expect(settings.companionEnabled, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-42 settings controls persist every companion preference',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const CompanionArtworkScreen(), settings),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('companion-preview')),
        findsOneWidget);
    expect(find.text('Sassy'), findsOneWidget);

    await _tapSegment(
      tester,
      const ValueKey<String>('companion-size'),
      'Large',
    );
    expect(settings.getPref<String>(CompanionLibrary.sizeKey, ''),
        CompanionSize.large.name);

    await _tapSegment(
      tester,
      const ValueKey<String>('companion-speed'),
      'Fast',
    );
    expect(settings.getPref<String>(CompanionLibrary.speedKey, ''),
        CompanionSpeed.fast.name);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('companion-roam')),
      const ValueKey<String>('settings-page-Companion and artwork'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('companion-roam')));
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>(CompanionLibrary.roamKey, true), isFalse);

    await tester.tap(find.byKey(const ValueKey<String>('companion-reactions')));
    await tester.pumpAndSettle();
    expect(
        settings.getPref<bool>(CompanionLibrary.reactionsKey, true), isFalse);

    await tester.tap(find.byKey(const ValueKey<String>('companion-effects')));
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>(CompanionLibrary.effectsKey, true), isFalse);

    await scrollUntilFound(
      tester,
      find.text('Every screen'),
      const ValueKey<String>('settings-page-Companion and artwork'),
    );
    await tester.tap(find.text('Every screen'));
    await tester.pumpAndSettle();
    expect(settings.getPref<String>(CompanionLibrary.scopeKey, ''),
        CompanionShowScope.allScreens.name);

    await _tapSegment(
      tester,
      const ValueKey<String>('companion-idle'),
      'Sleep',
    );
    expect(settings.getPref<String>(CompanionLibrary.idleKey, ''),
        CompanionIdleBehaviour.sleep.name);

    await _tapSegment(
      tester,
      const ValueKey<String>('companion-fps'),
      '12 fps',
    );
    expect(settings.getPref<int>(CompanionLibrary.fpsKey, 30), 12);

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('artwork-toggle')),
      const ValueKey<String>('settings-page-Companion and artwork'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('artwork-toggle')));
    await tester.pumpAndSettle();
    expect(settings.decorativeArtwork, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-42 overlay passes taps through, hides for routes and popups',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CompanionRouteTracker tracker = CompanionRouteTracker();
    await tester.pumpWidget(_overlayApp(settings, tracker));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('overlay-player')));
    await tester.pumpAndSettle();
    expect(find.text('Player surface'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('overlay-dialog')));
    await tester.pumpAndSettle();
    expect(find.text('Dialog surface'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsOneWidget);

    settings.setCompanionEnabled(false);
    await tester.pump();
    expect(
        find.byKey(const ValueKey<String>('companion-sprite')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<void> _tapSegment(
  WidgetTester tester,
  Key key,
  String label,
) async {
  await scrollUntilFound(
    tester,
    find.byKey(key),
    const ValueKey<String>('settings-page-Companion and artwork'),
  );
  await tester.tap(
    find.descendant(of: find.byKey(key), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Widget _overlayApp(
  AppSettingsController settings,
  CompanionRouteTracker tracker,
) {
  return AppSettingsScope(
    settings: settings,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(light: false, accent: settings.accent),
      navigatorObservers: <NavigatorObserver>[tracker],
      builder: (BuildContext context, Widget? child) {
        return CompanionOverlay(
          tracker: tracker,
          motionEnabled: false,
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (RouteSettings routeSettings) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's04Home'),
        builder: (_) => Scaffold(
          body: Stack(
            children: <Widget>[
              Center(
                child: Builder(
                  builder: (BuildContext context) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ElevatedButton(
                          key: const ValueKey<String>('overlay-player'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              settings: const RouteSettings(name: 's31Player'),
                              builder: (_) => Scaffold(
                                appBar: AppBar(
                                  title: const Text('Player'),
                                ),
                                body: const Center(
                                  child: Text('Player surface'),
                                ),
                              ),
                            ),
                          ),
                          child: const Text('Open player'),
                        ),
                        ElevatedButton(
                          key: const ValueKey<String>('overlay-dialog'),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (BuildContext dialogContext) {
                              return AlertDialog(
                                title: const Text('Dialog surface'),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    child: const Text('Close'),
                                  ),
                                ],
                              );
                            },
                          ),
                          child: const Text('Open dialog'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
