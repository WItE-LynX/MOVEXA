import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/diagnostics/release_frame_health.dart';

import 'test_harness.dart';

void main() {
  group('ReleaseFrameHealthSummary', () {
    test('empty and invalid spans yield an empty summary at the refresh rate',
        () {
      final ReleaseFrameHealthSummary summary =
          ReleaseFrameHealthSummary.fromTotalSpansMs(
        <double>[],
        refreshRate: 90,
      );
      expect(summary.frames, 0);
      expect(summary.jankyPercent, 0);
      expect(summary.p90Ms, 0);
      expect(summary.budgetMs, closeTo(1000 / 90, 0.0001));
    });

    test('drops non-finite or negative spans and falls back to 60 Hz', () {
      final ReleaseFrameHealthSummary summary =
          ReleaseFrameHealthSummary.fromTotalSpansMs(
        <double>[double.nan, double.infinity, -1, 10, 20],
        refreshRate: 0,
      );
      expect(summary.frames, 2);
      expect(summary.budgetMs, closeTo(1000 / 60, 0.0001));
      expect(summary.jankyPercent, 50);
      expect(summary.p90Ms, 20);
    });

    test('uses a > budget jank rule and nearest-rank p90', () {
      // Budget at 60 Hz is 16.666... ms. Exactly 16.666... is not janky.
      final List<double> spans = <double>[
        for (int index = 0; index < 9; index++) 10,
        16.666666666666668,
        30,
      ];
      final ReleaseFrameHealthSummary summary =
          ReleaseFrameHealthSummary.fromTotalSpansMs(
        spans,
        refreshRate: 60,
      );
      expect(summary.frames, 11);
      expect(summary.jankyPercent, closeTo(100 / 11, 0.0001));
      expect(summary.p90Ms, 16.666666666666668);
    });
  });

  group('ReleaseFrameHealthMonitor', () {
    test('start is a no-op outside a release build', () async {
      final ReleaseFrameHealthMonitor monitor =
          ReleaseFrameHealthMonitor(settings: await testSettings());
      addTearDown(monitor.stop);
      monitor.start(refreshRate: 120);
      expect(monitor.isRunning, isFalse);
    });
  });
}
