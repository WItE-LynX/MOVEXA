import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/player/wavy_seekbar.dart';

void main() {
  testWidgets('wavy seekbar maps taps to a seek target',
      (WidgetTester tester) async {
    Duration? target;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: SizedBox(
              width: 300,
              child: WavySeekBar(
                position: const Duration(seconds: 30),
                duration: const Duration(seconds: 100),
                onSeek: (Duration value) => target = value,
              ),
            ),
          ),
        ),
      ),
    );

    final Offset centre = tester.getCenter(find.byType(WavySeekBar));
    await tester.tapAt(centre);
    await tester.pump();

    expect(target, isNotNull);
    expect(target!.inSeconds, closeTo(50, 2));
  });

  testWidgets('wavy seekbar paints empty and complete positions',
      (WidgetTester tester) async {
    for (final double ratio in <double>[0, 1]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: SizedBox(
                width: 240,
                child: WavySeekBar(
                  position: Duration(milliseconds: (10000 * ratio).round()),
                  duration: const Duration(seconds: 10),
                  onSeek: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
