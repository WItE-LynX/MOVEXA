import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/player/playback_source.dart';
import 'package:movexa/features/player/player_controls_config.dart';
import 'package:movexa/features/player/player_settings.dart';
import 'package:movexa/features/settings/player_controls_screen.dart';

import 'test_harness.dart';

void main() {
  test('advanced player prefs parse with safe defaults', () async {
    final AppSettingsController settings = await testSettings();
    expect(PlayerSettings.seekButtons(settings), isTrue);
    expect(PlayerSettings.wavySeekbar(settings), isFalse);
    expect(PlayerSettings.nextEpisodePopup(settings), isTrue);
    expect(PlayerSettings.nextEpisodeCountdown(settings), 6);
    expect(PlayerSettings.infoField(settings, 'source'), isTrue);

    settings.setPrefBool('player.seekButtons', false);
    settings.setPrefString('player.seekbarStyle', 'Wavy');
    settings.setPrefBool('player.nextEpisodePopup', false);
    settings.setPrefDouble('player.nextEpisodeCountdown', 99);
    settings.setPrefBool('player.info.source', false);

    expect(PlayerSettings.seekButtons(settings), isFalse);
    expect(PlayerSettings.wavySeekbar(settings), isTrue);
    expect(PlayerSettings.nextEpisodePopup(settings), isFalse);
    expect(PlayerSettings.nextEpisodeCountdown(settings), 30);
    expect(PlayerSettings.infoField(settings, 'source'), isFalse);
    expect(PlayerSettings.infoField(settings, 'speed'), isTrue);
  });
  test('defaults match the Zangetsu-shaped player layout', () {
    const PlayerControlsConfig config = PlayerControlsConfig.defaults;
    expect(config.top, <String>['info']);
    expect(config.left, <String>[
      'speed',
      'tracks',
      'quality',
      'sources',
      'more',
    ]);
    expect(config.right, <String>['rotate', 'fit']);
    expect(config.hidden, containsAll(<String>['sleep', 'next']));
    expect(config.hidden, isNot(contains('more')));
  });

  test('sanitising drops unknowns, duplicates and overflow, restores More', () {
    const PlayerControlsConfig dirty = PlayerControlsConfig(
      top: <String>[
        'speed',
        'tracks',
        'quality',
        'sources',
        'more',
        'info',
      ],
      left: <String>['ghost', 'speed', 'sleep', 'rotate'],
      right: <String>['rotate', 'fit', 'fit'],
    );

    final PlayerControlsConfig clean = dirty.sanitised();

    expect(clean.top, <String>[
      'speed',
      'tracks',
      'quality',
      'sources',
      'more',
    ]);
    expect(clean.top, isNot(contains('info')));
    expect(clean.left, <String>['sleep', 'rotate']);
    expect(clean.right, <String>['fit']);
    expect(clean.hidden, contains('info'));
    expect(clean.top.length, lessThanOrEqualTo(PlayerControlsConfig.maxTop));

    const PlayerControlsConfig lostMore = PlayerControlsConfig(
      top: <String>[],
      left: <String>['speed'],
      right: <String>[],
    );
    expect(lostMore.sanitised().left, contains('more'));

    const PlayerControlsConfig hiddenMore = PlayerControlsConfig(
      top: <String>[],
      left: <String>[],
      right: <String>[],
    );
    expect(hiddenMore.sanitised().slotOf('more'), PlayerControlSlot.left);
  });

  test('moving and reordering keep one slot per control', () {
    PlayerControlsConfig config = PlayerControlsConfig.defaults;
    config = config.moved('quality', PlayerControlSlot.hidden);
    expect(config.slotOf('quality'), PlayerControlSlot.hidden);
    expect(config.left, isNot(contains('quality')));

    config = config.moved('quality', PlayerControlSlot.top);
    expect(config.slotOf('quality'), PlayerControlSlot.top);
    expect(config.top.where((String id) => id == 'quality').length, 1);

    final PlayerControlsConfig fullTop = PlayerControlsConfig.defaults
        .moved('sleep', PlayerControlSlot.top)
        .moved('next', PlayerControlSlot.top)
        .moved('tracks', PlayerControlSlot.top)
        .moved('quality', PlayerControlSlot.top);
    expect(fullTop.top.length, PlayerControlsConfig.maxTop);
    expect(
      fullTop.moved('sources', PlayerControlSlot.top).top,
      fullTop.top,
    );

    final PlayerControlsConfig movedMore =
        config.moved('more', PlayerControlSlot.hidden);
    expect(movedMore.slotOf('more'), PlayerControlSlot.left);

    final PlayerControlsConfig reordered =
        PlayerControlsConfig.defaults.reordered(PlayerControlSlot.left, 0, 3);
    expect(reordered.left, <String>[
      'tracks',
      'quality',
      'sources',
      'speed',
      'more',
    ]);
    expect(
      PlayerControlsConfig.defaults
          .reordered(
            PlayerControlSlot.hidden,
            0,
            1,
          )
          .hidden,
      PlayerControlsConfig.defaults.hidden,
    );
  });

  test('save and load round-trip, with corrupt saves falling back', () async {
    final AppSettingsController settings = await testSettings();
    const PlayerControlsConfig config = PlayerControlsConfig(
      top: <String>['rotate', 'info'],
      left: <String>['speed', 'more'],
      right: <String>['fit', 'sleep'],
    );
    config.save(settings);

    final PlayerControlsConfig loaded = PlayerControlsConfig.load(settings);
    expect(loaded.top, <String>['rotate', 'info']);
    expect(loaded.left, <String>['speed', 'more']);
    expect(loaded.right, <String>['fit', 'sleep']);

    settings.setPrefString('player.controlsLeft', 'not json');
    expect(
      PlayerControlsConfig.load(settings).left,
      PlayerControlsConfig.defaultLeft,
    );

    settings.setPrefString(
      'player.controlsTop',
      jsonEncode(<Object>['rotate', 3, '', 'ghost']),
    );
    expect(PlayerControlsConfig.load(settings).top, <String>['rotate']);
  });

  testWidgets('editor moves a control between slots and into Hidden',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const PlayerControlsScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('player-control-row-left-quality')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('player-control-move-quality')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden').last);
    await tester.pumpAndSettle();

    expect(PlayerControlsConfig.load(settings).slotOf('quality'),
        PlayerControlSlot.hidden);
    await scrollUntilFound(
      tester,
      find.byKey(const ValueKey<String>('player-control-row-hidden-quality')),
      const ValueKey<String>('settings-page-Player controls'),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('player-control-move-quality')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top bar').last);
    await tester.pumpAndSettle();

    expect(PlayerControlsConfig.load(settings).slotOf('quality'),
        PlayerControlSlot.top);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('a dead mirror picks the next untried link', () {
    const List<PlaybackSource> ladder = <PlaybackSource>[
      PlaybackSource(
        url: 'https://example.com/1080.mp4',
        name: '1080p',
        quality: '1080p',
      ),
      PlaybackSource(
        url: 'https://example.com/720.mp4',
        name: '720p',
        quality: '720p',
      ),
      PlaybackSource(
        url: 'https://example.com/480.m3u8',
        name: '480p HLS',
        quality: '480p',
        isHls: true,
      ),
    ];

    expect(
      PlaybackSource.firstUntriedIndex(ladder, <String>{}),
      0,
    );
    expect(
      PlaybackSource.firstUntriedIndex(
        ladder,
        <String>{ladder[0].identity},
      ),
      1,
    );
    expect(
      PlaybackSource.firstUntriedIndex(
        ladder,
        <String>{ladder[0].identity, ladder[1].identity},
      ),
      2,
    );
    expect(
      PlaybackSource.firstUntriedIndex(
        ladder,
        <String>{
          ladder[0].identity,
          ladder[1].identity,
          ladder[2].identity,
        },
      ),
      -1,
    );
  });
}
