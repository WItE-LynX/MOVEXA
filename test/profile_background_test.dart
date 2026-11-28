import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/profiles/profile_backgrounds.dart';
import 'package:movexa/features/profiles/rotating_background.dart';

import 'test_harness.dart';

void main() {
  group('ProfileBackgroundSequence', () {
    test('handles zero pictures', () {
      final ProfileBackgroundSequence sequence =
          ProfileBackgroundSequence(0, random: Random(1));
      expect(sequence.next(), isNull);
      expect(sequence.peekNext(), isNull);
    });

    test('a single picture repeats without error', () {
      final ProfileBackgroundSequence sequence =
          ProfileBackgroundSequence(1, random: Random(1));
      for (int index = 0; index < 5; index++) {
        expect(sequence.next(), 0);
      }
    });

    test('several pictures never repeat immediately and cover the set', () {
      final ProfileBackgroundSequence sequence =
          ProfileBackgroundSequence(10, random: Random(7));
      final Set<int> seen = <int>{};
      int? previous;
      for (int index = 0; index < 100; index++) {
        final int? next = sequence.next();
        expect(next, isNotNull);
        expect(next, isNot(previous));
        seen.add(next!);
        previous = next;
      }
      expect(seen.length, 10);
    });

    test('corrupt pictures are skipped', () {
      final ProfileBackgroundSequence sequence =
          ProfileBackgroundSequence(4, random: Random(3));
      sequence.markBad(0);
      sequence.markBad(2);
      for (int index = 0; index < 20; index++) {
        final int? next = sequence.next();
        expect(next, anyOf(1, 3));
      }
      expect(sequence.usableCount, 2);
    });

    test('an all-corrupt set returns null', () {
      final ProfileBackgroundSequence sequence =
          ProfileBackgroundSequence(2, random: Random(3));
      sequence.markBad(0);
      sequence.markBad(1);
      expect(sequence.next(), isNull);
    });
  });

  group('RotatingProfileBackground widget', () {
    testWidgets('empty list shows the original misty fallback',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: RotatingProfileBackground(assets: <String>[]),
          ),
          settings,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('profile-background-fallback')),
        findsOneWidget,
      );
    });

    testWidgets('one picture is static and has no timer',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: RotatingProfileBackground(
              assets: <String>['assets/backgrounds/profile/profile_01.jpg'],
            ),
          ),
          settings,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('profile-background-static')),
        findsOneWidget,
      );
      final RotatingProfileBackgroundState state =
          tester.state(find.byType(RotatingProfileBackground));
      expect(state.timerActive, isFalse);
    });

    testWidgets('reduce motion shows a static picture and stops the timer',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: RotatingProfileBackground(reduceMotion: true),
          ),
          settings,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('profile-background-static')),
        findsOneWidget,
      );
      final RotatingProfileBackgroundState state =
          tester.state(find.byType(RotatingProfileBackground));
      expect(state.timerActive, isFalse);
    });

    testWidgets('the toggle disables rotation',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: RotatingProfileBackground(enabled: false),
          ),
          settings,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('profile-background-static')),
        findsOneWidget,
      );
      final RotatingProfileBackgroundState state =
          tester.state(find.byType(RotatingProfileBackground));
      expect(state.timerActive, isFalse);
    });

    testWidgets('the timer advances and stops off-screen',
        (WidgetTester tester) async {
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: TickerMode(
              enabled: false,
              child: RotatingProfileBackground(),
            ),
          ),
          settings,
        ),
      );
      await tester.pump();
      final RotatingProfileBackgroundState state =
          tester.state(find.byType(RotatingProfileBackground));
      final int? first = state.currentIndex;
      expect(state.timerActive, isFalse);
      await tester.pump(const Duration(seconds: 6));
      expect(state.currentIndex, first);

      await tester.pumpWidget(
        testApp(
          const Scaffold(body: RotatingProfileBackground()),
          settings,
        ),
      );
      await tester.pump();
      final RotatingProfileBackgroundState running =
          tester.state(find.byType(RotatingProfileBackground));
      final int? start = running.currentIndex;
      expect(running.timerActive, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 100));
      expect(running.currentIndex, isNot(start));
      expect(running.timerActive, isTrue);
    });
  });
}
