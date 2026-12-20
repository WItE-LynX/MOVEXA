import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/startup/launch_mark.dart';

import 'test_harness.dart';

void main() {
  const LaunchAnimationMode full = LaunchAnimationMode.full;
  const LaunchAnimationMode short = LaunchAnimationMode.short;
  final double fullMs = AppDurations.launchFull.inMilliseconds.toDouble();
  final double shortMs = AppDurations.launchShort.inMilliseconds.toDouble();

  group('launch animation visibility', () {
    test('handoff is a brief beat, not a long black lead-in', () {
      expect(LaunchSequence.fullBoundaries[1] * fullMs,
          lessThanOrEqualTo(80));
      expect(LaunchSequence.shortBoundaries[1] * shortMs,
          lessThanOrEqualTo(40));
    });

    test('arrival keeps moving across the whole window', () {
      // The old easeOutBack covered ~70% of the travel by 20% of the arrival
      // window and then crawled. The sustained curve spreads it out.
      final List<double> b = LaunchSequence.fullBoundaries;
      double arrival(double p) => LaunchSequence.arrivalEaseAt(
            b[1] + p * (b[2] - b[1]),
            full,
          );
      expect(arrival(0), 0);
      expect(arrival(0.2), lessThan(0.2));
      expect(arrival(0.5), closeTo(0.5, 0.01));
      expect(arrival(0.8), greaterThan(0.8));
      expect(arrival(1), closeTo(1, 0.0001));
      // Monotonic: no frame moves the artwork backwards.
      double last = 0;
      for (int i = 1; i <= 40; i++) {
        final double value = arrival(i / 40);
        expect(value, greaterThanOrEqualTo(last));
        last = value;
      }
      final double arrivalMs =
          (LaunchSequence.fullBoundaries[2] - LaunchSequence.fullBoundaries[1]) *
              fullMs;
      expect(arrivalMs, greaterThanOrEqualTo(750));
    });

    test('the short mode arrival is sustained as well', () {
      final List<double> b = LaunchSequence.shortBoundaries;
      double arrival(double p) => LaunchSequence.arrivalEaseAt(
            b[1] + p * (b[2] - b[1]),
            short,
          );
      expect(arrival(0.2), lessThan(0.2));
      expect(arrival(0.5), closeTo(0.5, 0.01));
      expect(arrival(0.8), greaterThan(0.8));
    });

    test('formed hold is compact and the zoom gets the long tail', () {
      final List<double> b = LaunchSequence.fullBoundaries;
      final double holdMs = (b[5] - b[4]) * fullMs;
      final double zoomMs = (b[6] - b[5]) * fullMs;
      expect(holdMs, lessThanOrEqualTo(500));
      expect(zoomMs, greaterThanOrEqualTo(900));
      expect(zoomMs, greaterThan(holdMs));
    });

    test('zoom is visible while growing and fades to zero only at the end', () {
      final List<double> b = LaunchSequence.fullBoundaries;
      double opacity(double z) =>
          LaunchSequence.zoomOpacityAt(b[5] + z * (b[6] - b[5]), full);
      double scale(double z) =>
          LaunchSequence.scaleAt(b[5] + z * (b[6] - b[5]), full);

      expect(opacity(0), 1);
      expect(opacity(0.2), 1);
      expect(opacity(0.5), greaterThan(0.5));
      expect(opacity(0.9), greaterThan(0));
      expect(opacity(1), 0);
      // The mark is already visibly larger while it still has most of its
      // opacity, instead of jumping in the invisible final frames.
      expect(scale(0.5), greaterThan(1.3));
      expect(scale(0.5) * opacity(0.5), greaterThan(0.8));
      expect(scale(1), greaterThan(2));
      // No invisible dead tail: every frame before the end still shows a mark.
      for (int i = 0; i < 20; i++) {
        expect(opacity(i / 20), greaterThan(0));
      }
    });

    test('short mode zoom also ends without a dead tail', () {
      final List<double> b = LaunchSequence.shortBoundaries;
      expect(
        LaunchSequence.zoomOpacityAt(b[5] + 0.5 * (b[6] - b[5]), short),
        greaterThan(0.5),
      );
      expect(LaunchSequence.zoomOpacityAt(1, short), 0);
      expect(LaunchSequence.scaleAt(1, short), greaterThan(2));
    });

    testWidgets('X is mid-travel early in arrival and formed for the hold',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<double> b = LaunchSequence.fullBoundaries;
      final double early = b[1] + 0.15 * (b[2] - b[1]);

      await tester.pumpWidget(
        testApp(
          Center(
            child: LaunchMark(
              design: AppFace.x,
              progress: early,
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

      await tester.pumpWidget(
        testApp(
          Center(
            child: LaunchMark(
              design: AppFace.x,
              progress: 0.55,
              mode: LaunchAnimationMode.full,
            ),
          ),
          settings,
        ),
      );
      expect(find.byKey(const ValueKey<String>('launch-x-full')),
          findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
