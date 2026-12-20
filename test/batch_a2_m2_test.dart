import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';

import 'test_harness.dart';

void main() {
  test('CR-45 Auto enables reduced effects after two janky windows', () async {
    final AppSettingsController settings = await testSettings();
    expect(settings.performanceMode, PerformanceMode.auto);
    expect(settings.performanceModeOn, isFalse);

    void window(double janky, double p90) {
      settings.noteFrameSummary(
        jankyPercent: janky,
        totalP90Ms: p90,
        budgetMs: 1000 / 60,
      );
    }

    window(40, 35);
    expect(settings.performanceModeOn, isFalse,
        reason: 'one bad window is not sustained jank');
    window(25, 28);
    expect(settings.autoPerformanceActive, isTrue);
    expect(settings.performanceModeOn, isTrue);
    expect(settings.glassBlurScale, 0);
    expect(settings.ambientMotionEnabled, isFalse);

    for (int i = 0; i < 5; i++) {
      window(5, 14);
    }
    expect(settings.performanceModeOn, isTrue,
        reason: 'six calm windows are needed to restore');
    window(5, 14);
    expect(settings.autoPerformanceActive, isFalse);
    expect(settings.performanceModeOn, isFalse);
  });

  test('CR-45 Auto uses a p90 threshold as well as jank percent', () async {
    final AppSettingsController settings = await testSettings();
    for (int i = 0; i < 2; i++) {
      settings.noteFrameSummary(
        jankyPercent: 10,
        totalP90Ms: 30,
        budgetMs: 1000 / 60,
      );
    }
    expect(settings.performanceModeOn, isTrue);
  });

  test('CR-45 user Off and On are never overridden by Auto', () async {
    final AppSettingsController settings = await testSettings();
    settings.setPerformanceMode(PerformanceMode.off);
    settings.noteFrameSummary(
      jankyPercent: 90,
      totalP90Ms: 90,
      budgetMs: 1000 / 60,
    );
    settings.noteFrameSummary(
      jankyPercent: 90,
      totalP90Ms: 90,
      budgetMs: 1000 / 60,
    );
    expect(settings.autoPerformanceActive, isFalse);
    expect(settings.performanceModeOn, isFalse);

    settings.setPerformanceMode(PerformanceMode.on);
    expect(settings.performanceModeOn, isTrue);
    settings.setPerformanceMode(PerformanceMode.auto);
    expect(settings.performanceModeOn, isFalse,
        reason: 'returning to Auto starts calm again');
  });

  test('CR-45 low-RAM devices start Auto in reduced mode', () async {
    final AppSettingsController settings = await testSettings();
    settings.applyLowRamDevice(true);
    expect(settings.autoPerformanceActive, isTrue);
    expect(settings.performanceModeOn, isTrue);

    final AppSettingsController off = await testSettings();
    off.setPerformanceMode(PerformanceMode.off);
    off.applyLowRamDevice(true);
    expect(off.performanceModeOn, isFalse);
  });
}
