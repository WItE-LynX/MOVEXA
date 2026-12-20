import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/app.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';
import 'package:movexa/features/startup/boot_error_screen.dart';
import 'package:movexa/features/startup/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

void main() {
  testWidgets('launch shows the supplied X mark on the launch background',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(seconds: 30)), settings),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('splash-logo')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('launch-phase-handoff')),
      findsOneWidget,
    );
    // CR-15/CR-25: the app launch surface is the same X on black as the system
    // splash. The old wordmark and loader would break the hand-off.
    expect(find.text('MOVEXA'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-25 full sequence runs handoff, arrival, impact and zoom',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    expect(settings.launchAnimationMode, LaunchAnimationMode.full);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 2600)), settings),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('launch-phase-handoff')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-arrival')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('launch-x-half-left')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('launch-x-half-right')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-fuse')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-impact')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-hold')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-zoom')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 600));
    await pumpFrames(tester, frames: 30);
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
  });

  testWidgets('CR-25 fires one haptic tick at the impact',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    int haptics = 0;
    await tester.pumpWidget(
      testApp(
        SplashScreen(
          hold: const Duration(milliseconds: 2600),
          onHaptic: () => haptics++,
        ),
        settings,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(haptics, 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(haptics, 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(haptics, 1);
  });

  testWidgets('CR-25 Short uses the shorter envelope',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setLaunchAnimationMode(LaunchAnimationMode.short);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 1400)), settings),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-arrival')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-impact')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-zoom')),
      findsOneWidget,
    );
  });

  testWidgets('cold start always shows Who’s watching, even with a profile',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.selectProfile();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 20)), settings),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await pumpFrames(tester, frames: 30);
    // CR-15 root cause: the Phase 4 splash skipped S37 when profileSelected
    // was true, which is why the phone went straight into the app.
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(find.byType(RootShell), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await pumpFrames(tester, frames: 30);
    expect(find.byType(RootShell), findsOneWidget);
  });

  testWidgets('CR-25 reduce motion fades the final X without the split',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setReduceMotion(true);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 600)), settings),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('launch-phase-reducedMotion')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('splash-arrival-left')),
      findsNothing,
    );
    final Opacity early = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('splash-logo')),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(early.opacity, lessThan(1));

    await tester.pump(const Duration(milliseconds: 300));
    final Opacity held = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('splash-logo')),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(held.opacity, 1);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
  });

  testWidgets('CR-25 Off keeps the static X for the kit hold',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setLaunchAnimationMode(LaunchAnimationMode.off);
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 600)), settings),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('launch-phase-staticMark')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('splash-arrival-left')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('splash-logo')), findsOneWidget);
  });

  testWidgets('a pause resumes the remaining launch animation instead of skipping it',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const SplashScreen(hold: Duration(milliseconds: 2600)), settings),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-arrival')),
      findsOneWidget,
    );

    // Backgrounding the app must freeze the launch sequence, not shortcut it.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(ProfilePickerScreen), findsNothing);
    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);

    // The sequence continues from where it stopped: still mid-launch, no route.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
    expect(find.byType(ProfilePickerScreen), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('launch-phase-arrival')),
      findsOneWidget,
    );

    // The full remaining animation still has to finish before routing.
    await tester.pump(const Duration(milliseconds: 700));
    expect(
      find.byKey(const ValueKey<String>('launch-phase-hold')),
      findsOneWidget,
    );
    expect(find.byType(ProfilePickerScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 1200));
    await pumpFrames(tester, frames: 30);
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('the app root boots splash, then Who’s watching, then the shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    // The app root is the same widget main() mounts. Persist a selected
    // profile to prove the cold start still lands on Who's watching.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'profile_prefs.selected': true,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MovexaApp(
        settings: AppSettingsController(prefs),
        companionMotion: false,
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);
    expect(find.byType(ProfilePickerScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 2600));
    await pumpFrames(tester, frames: 30);
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(find.byType(RootShell), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await pumpFrames(tester, frames: 30);
    expect(find.byType(RootShell), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('boot failure shows the generic recovery screen without details',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        SplashScreen(
          hold: const Duration(milliseconds: 20),
          bootGate: () async => throw StateError('internal-host-secret'),
        ),
        settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await pumpFrames(tester, frames: 30);

    expect(find.byKey(const ValueKey<String>('boot-error-screen')),
        findsOneWidget);
    expect(find.text('MOVEXA couldn’t start'), findsOneWidget);
    expect(find.textContaining('StateError'), findsNothing);
    expect(find.textContaining('internal-host-secret'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('boot-error-retry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey<String>('splash-screen')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('boot error keeps the optional reference non-PII',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const BootErrorScreen(reference: 'BOOT-42'), settings),
    );
    await pumpFrames(tester);
    expect(find.text('Reference BOOT-42'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
