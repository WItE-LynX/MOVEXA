import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/tokens/token_service.dart';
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
    test('all 143 supplied companions are seeded with Osage as the one free',
        () {
      expect(kCompanions.length, 143);
      final CompanionSeed osage =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == '16xux7jd');
      final CompanionSeed hitori =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'hitori');
      expect(osage.free, isTrue);
      expect(osage.tokenPrice, 0);
      expect(hitori.free, isFalse);
      expect(hitori.tokenPrice, 90);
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

  group('CR-42 library and tokens', () {
    test('free companion is active by default and locked art is refused',
        () async {
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      final CompanionSeed dazai = library.byId('dazai')!;

      expect(library.activeCompanion.id, '16xux7jd');
      expect(library.freeCompanion.id, '16xux7jd');
      expect(library.visible, isTrue);
      expect(library.isUnlocked(dazai), isFalse);

      library.select(dazai);
      expect(library.storedActive.id, '16xux7jd');
      expect(library.activeCompanion.id, '16xux7jd');
    });

    test('mock ledger spends once, persists the unlock and keeps tokens',
        () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService tokens = MockTokenService(settings);
      tokens.grant(120);
      final CompanionLibrary library = CompanionLibrary(
        settings: settings,
        tokens: tokens,
      );
      final CompanionSeed dazai = library.byId('dazai')!;

      expect(library.unlock(dazai), CompanionUnlockResult.unlocked);
      expect(tokens.balance, 30);
      expect(library.isUnlocked(dazai), isTrue);
      expect(
        settings.getPref<String>(CompanionLibrary.unlockedKey, ''),
        'dazai',
      );

      library.select(dazai);
      expect(library.activeCompanion.id, 'dazai');

      final CompanionLibrary restored = CompanionLibrary(
        settings: settings,
        tokens: MockTokenService(settings),
      );
      expect(restored.isUnlocked(dazai), isTrue);
      expect(restored.unlockedCount, 2);
      expect(restored.activeCompanion.id, 'dazai');
      expect(restored.unlock(dazai), CompanionUnlockResult.alreadyUnlocked);
      expect(MockTokenService(settings).balance, 30);
    });

    test('short balance and release ledger never grant an unlock', () async {
      final AppSettingsController settings = await testSettings();
      final CompanionLibrary short = CompanionLibrary(
        settings: settings,
        tokens: MockTokenService(settings),
      );
      final CompanionSeed dazai = short.byId('dazai')!;
      expect(
        short.unlock(dazai),
        CompanionUnlockResult.notEnoughTokens,
      );

      final CompanionLibrary release = CompanionLibrary(
        settings: settings,
        tokens: const ReadOnlyTokenService(),
      );
      expect(release.unlock(dazai), CompanionUnlockResult.readOnly);
      expect(release.isUnlocked(dazai), isFalse);
      expect(release.tokens.balance, 0);
    });

    test('reset restores presentation but keeps unlocks and tokens', () async {
      final AppSettingsController settings = await testSettings();
      final MockTokenService tokens = MockTokenService(settings);
      tokens.grant(300);
      final CompanionLibrary library = CompanionLibrary(
        settings: settings,
        tokens: tokens,
      );
      final CompanionSeed gojo = library.byId('gojo')!;
      library.unlock(gojo);
      library.select(gojo);
      library.setSize(CompanionSize.large);
      library.setSpeed(CompanionSpeed.fast);
      library.setRoamAnywhere(true);
      library.setReactions(false);
      library.setScope(CompanionShowScope.allScreens);
      library.setIdleBehaviour(CompanionIdleBehaviour.sleep);
      library.setFrameRateCap(12);

      library.resetPreferences();

      expect(library.activeCompanion.id, '16xux7jd');
      expect(library.size, CompanionSize.medium);
      expect(library.speed, CompanionSpeed.normal);
      expect(library.roamAnywhere, isTrue);
      expect(library.reactions, isTrue);
      expect(library.scope, CompanionShowScope.mainTabs);
      expect(library.idleBehaviour, CompanionIdleBehaviour.wander);
      expect(library.frameRateCap, 30);
      expect(library.isUnlocked(gojo), isTrue);
      expect(tokens.balance, 210);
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
      CompanionShowScope scope = CompanionShowScope.mainTabs,
    }) {
      return CompanionVisibilityPolicy.shouldShow(
        routeName: route,
        popupOpen: popup,
        scope: scope,
        enabled: enabled,
        unlocked: unlocked,
        appResumed: resumed,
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
  });

  testWidgets('CR-42 gallery unlocks a locked companion in debug',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SenpaiScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('143 companions'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('companion-card-hitori')),
        findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('companion-dev-menu')),
        findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('companion-dev-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grant 300 tokens (DEV)'));
    await tester.pumpAndSettle();
    expect(find.text('300'), findsOneWidget);
    // Let the grant snackbar leave before tapping a card button at the bottom
    // of the grid, otherwise the snackbar intercepts the tap.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('companion-action-dazai')),
      const ValueKey<String>('senpai-screen'),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('companion-action-dazai')),
    );
    await tester.pumpAndSettle();

    expect(
      settings.getPref<String>(CompanionLibrary.activeKey, ''),
      'dazai',
    );
    expect(
      settings.getPref<String>(CompanionLibrary.unlockedKey, ''),
      'dazai',
    );
    expect(MockTokenService(settings).balance, 210);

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

    await tester.tap(
      find.byKey(const ValueKey<String>('companion-filter-unlocked')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('companion-card-hitori')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('companion-card-dazai')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('companion-card-16xux7jd')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('companion-card-gojo')),
        findsNothing);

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
    expect(find.text('Osage-chan'), findsOneWidget);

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
