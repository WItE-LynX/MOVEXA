import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds a controller backed by the in-memory SharedPreferences mock.
Future<AppSettingsController> testSettings([
  Map<String, Object> values = const <String, Object>{},
]) async {
  // Most widget tests exercise an established profile. The CR-30 first-launch
  // sheet would otherwise sit over every screen; tests that cover it pass
  // `content_prefs.languageChosen: false` explicitly.
  SharedPreferences.setMockInitialValues(<String, Object>{
    'content_prefs.languageChosen': true,
    'content_prefs.onboardingVersion':
        AppSettingsController.contentOnboardingVersionCurrent,
    // The CR-53 dance loops forever; widget tests opt in explicitly so
    // pumpAndSettle never waits on the ticker.
    'appearance.profileDance': false,
    ...values,
  });
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  return AppSettingsController(prefs);
}

/// Wraps a screen with the settings scope and the MOVEXA theme.
Widget testApp(Widget child, AppSettingsController settings) {
  return AnimatedBuilder(
    animation: settings,
    builder: (BuildContext context, Widget? _) {
      return AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            light: settings.themeMode == AppThemeMode.light,
            dim: settings.dim,
            amoled: settings.amoled,
            accent: settings.accent,
            accentSecond: settings.accentSecond,
            gradientAccent: settings.gradientAccent,
            surfaceStyle: settings.surfaceStyle,
            cardStyle: settings.cardStyle,
            corners: settings.cornerStyle,
            posterCorner: settings.posterCorner,
            density: settings.textDensity,
            textScale: settings.textScale,
            glassIntensity: settings.glassIntensity,
            glassTint: settings.glassTintColor,
            fontFamily:
                settings.fontFamily == 'System' ? null : settings.fontFamily,
          ),
          builder: (BuildContext context, Widget? appChild) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(settings.textScale),
              ),
              child: appChild ?? const SizedBox.shrink(),
            );
          },
          home: child,
        ),
      );
    },
  );
}

/// Emulates a 390 × 844 logical-pixel phone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Advances a fixed number of frames instead of waiting for every animation to
/// finish. The Home hero artwork drifts continuously, so `pumpAndSettle` can
/// never settle while a hero is mounted.
Future<void> pumpFrames(
  WidgetTester tester, {
  int frames = 8,
  Duration step = const Duration(milliseconds: 100),
}) async {
  for (int index = 0; index < frames; index++) {
    await tester.pump(step);
  }
}

/// Like [WidgetTester.pumpAndSettle], but gives up after [maxFrames] frames
/// instead of throwing when an ambient animation (hero artwork drift, profile
/// Ken Burns) keeps scheduling frames forever. Finite page, sheet and snackbar
/// animations still settle exactly as they did with `pumpAndSettle`.
Future<void> pumpSettled(
  WidgetTester tester, {
  int maxFrames = 30,
  Duration step = const Duration(milliseconds: 100),
}) async {
  for (int index = 0; index < maxFrames; index++) {
    await tester.pump(step);
    if (!tester.binding.hasScheduledFrame) return;
  }
}

/// Scrolls the list identified by [scrollKey] until [target] is built and
/// visible, then leaves it in place. Fails when the target never appears.
Future<void> scrollUntilFound(
  WidgetTester tester,
  Finder target,
  Key scrollKey, {
  double step = 280,
  int maxSteps = 12,
}) async {
  final Finder scrollable = find.byKey(scrollKey);
  for (int index = 0; index < maxSteps; index++) {
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target.first);
      await pumpFrames(tester);
      return;
    }
    await tester.drag(scrollable, Offset(0, -step));
    await pumpFrames(tester);
  }
  expect(target, findsWidgets);
}
