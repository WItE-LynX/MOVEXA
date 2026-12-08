import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';

/// One button the player can show on its control bars.
///
/// The id is the stable value written to prefs, so it must never be renamed.
/// A control added in a later build simply lands in Hidden until the user
/// places it, which keeps old saved layouts valid.
class PlayerControl {
  const PlayerControl(this.id, this.label, this.icon, {this.pinned = false});

  final String id;
  final String label;
  final IconData icon;

  /// More is the route back to everything in Hidden, so it can move but not
  /// disappear.
  final bool pinned;
}

const List<PlayerControl> kPlayerControls = <PlayerControl>[
  PlayerControl('speed', 'Speed', Icons.speed_rounded),
  PlayerControl('tracks', 'Audio & subtitles', Icons.subtitles_rounded),
  PlayerControl('quality', 'Quality', Icons.high_quality_rounded),
  PlayerControl('sources', 'Sources', Icons.layers_rounded),
  PlayerControl('more', 'More', Icons.more_vert_rounded, pinned: true),
  PlayerControl('rotate', 'Rotate', Icons.screen_rotation_rounded),
  PlayerControl('fit', 'Aspect ratio', Icons.fit_screen_rounded),
  PlayerControl('info', 'Player info', Icons.info_outline_rounded),
  PlayerControl('sleep', 'Sleep timer', Icons.bedtime_outlined),
  PlayerControl('next', 'Next episode', Icons.skip_next_rounded),
];

PlayerControl? playerControlById(String id) {
  for (final PlayerControl control in kPlayerControls) {
    if (control.id == id) return control;
  }
  return null;
}

/// Where a player control can sit.
enum PlayerControlSlot { top, left, right, hidden }

extension PlayerControlSlotLabel on PlayerControlSlot {
  String get label => switch (this) {
        PlayerControlSlot.top => 'Top bar',
        PlayerControlSlot.left => 'Left side',
        PlayerControlSlot.right => 'Right side',
        PlayerControlSlot.hidden => 'Hidden',
      };
}

/// The saved arrangement of the player's top bar and bottom button groups.
class PlayerControlsConfig {
  const PlayerControlsConfig({
    required this.top,
    required this.left,
    required this.right,
  });

  final List<String> top;
  final List<String> left;
  final List<String> right;

  /// The top bar shares its row with the title and the fixed back/lock
  /// buttons; past five there is no room left for the title.
  static const int maxTop = 5;

  static const List<String> defaultTop = <String>['info'];
  static const List<String> defaultLeft = <String>[
    'speed',
    'tracks',
    'quality',
    'sources',
    'more',
  ];
  static const List<String> defaultRight = <String>['rotate', 'fit'];

  static const PlayerControlsConfig defaults = PlayerControlsConfig(
    top: defaultTop,
    left: defaultLeft,
    right: defaultRight,
  );

  List<String> get hidden => <String>[
        for (final PlayerControl control in kPlayerControls)
          if (!top.contains(control.id) &&
              !left.contains(control.id) &&
              !right.contains(control.id))
            control.id,
      ];

  List<String> forSlot(PlayerControlSlot slot) => switch (slot) {
        PlayerControlSlot.top => top,
        PlayerControlSlot.left => left,
        PlayerControlSlot.right => right,
        PlayerControlSlot.hidden => hidden,
      };

  PlayerControlSlot slotOf(String id) {
    if (top.contains(id)) return PlayerControlSlot.top;
    if (left.contains(id)) return PlayerControlSlot.left;
    if (right.contains(id)) return PlayerControlSlot.right;
    return PlayerControlSlot.hidden;
  }

  /// Drops ids this build no longer knows, removes duplicates across slots and
  /// forces pinned controls back if a stale save lost them. An over-full top
  /// bar drops its extras to Hidden rather than squeezing out the title.
  PlayerControlsConfig sanitised() {
    final Set<String> seen = <String>{};
    List<String> clean(List<String> ids) => <String>[
          for (final String id in ids)
            if (playerControlById(id) != null && seen.add(id)) id,
        ];
    final List<String> cleanTop = clean(top);
    final List<String> cleanLeft = clean(left);
    final List<String> cleanRight = clean(right);
    if (cleanTop.length > maxTop) {
      cleanTop.removeRange(maxTop, cleanTop.length);
    }
    for (final PlayerControl control in kPlayerControls) {
      if (control.pinned && !seen.contains(control.id)) {
        cleanLeft.add(control.id);
      }
    }
    return PlayerControlsConfig(
      top: cleanTop,
      left: cleanLeft,
      right: cleanRight,
    );
  }

  PlayerControlsConfig moved(String id, PlayerControlSlot to) {
    final PlayerControlsConfig clean = sanitised();
    if (to == PlayerControlSlot.top &&
        !clean.top.contains(id) &&
        clean.top.length >= maxTop) {
      return clean;
    }
    final List<String> nextTop =
        clean.top.where((String item) => item != id).toList();
    final List<String> nextLeft =
        clean.left.where((String item) => item != id).toList();
    final List<String> nextRight =
        clean.right.where((String item) => item != id).toList();
    switch (to) {
      case PlayerControlSlot.top:
        nextTop.add(id);
      case PlayerControlSlot.left:
        nextLeft.add(id);
      case PlayerControlSlot.right:
        nextRight.add(id);
      case PlayerControlSlot.hidden:
        break;
    }
    return PlayerControlsConfig(
      top: nextTop,
      left: nextLeft,
      right: nextRight,
    ).sanitised();
  }

  PlayerControlsConfig reordered(
    PlayerControlSlot slot,
    int oldIndex,
    int newIndex,
  ) {
    final PlayerControlsConfig clean = sanitised();
    if (slot == PlayerControlSlot.hidden) return clean;
    final List<String> list = List<String>.of(clean.forSlot(slot));
    if (oldIndex < 0 || oldIndex >= list.length) return clean;
    final String id = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), id);
    return PlayerControlsConfig(
      top: slot == PlayerControlSlot.top ? list : clean.top,
      left: slot == PlayerControlSlot.left ? list : clean.left,
      right: slot == PlayerControlSlot.right ? list : clean.right,
    ).sanitised();
  }

  void save(AppSettingsController settings) {
    final PlayerControlsConfig clean = sanitised();
    settings
      ..setPrefString('player.controlsTop', jsonEncode(clean.top))
      ..setPrefString('player.controlsLeft', jsonEncode(clean.left))
      ..setPrefString('player.controlsRight', jsonEncode(clean.right));
  }

  static PlayerControlsConfig load(AppSettingsController settings) {
    List<String> read(String key, List<String> fallback) {
      final String raw = settings.getPref<String>(key, '');
      if (raw.isEmpty) return List<String>.of(fallback);
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          return <String>[
            for (final Object? value in decoded)
              if (value is String && value.isNotEmpty) value,
          ];
        }
      } catch (_) {
        // A corrupt save falls back to the default layout.
      }
      return List<String>.of(fallback);
    }

    return PlayerControlsConfig(
      top: read('player.controlsTop', defaultTop),
      left: read('player.controlsLeft', defaultLeft),
      right: read('player.controlsRight', defaultRight),
    ).sanitised();
  }
}
