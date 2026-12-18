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
  PlayerControl('aiUpscale', 'AI 4K Enhancer', Icons.auto_awesome_rounded),
  PlayerControl('opensub', 'OpenSubtitles', Icons.cloud_download_outlined),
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

  /// The clean bottom bar. The AI 4K Enhancer and OpenSubtitles now live
  /// inside More instead of adding two extra chips to the dock. The dedicated
  /// Subtitles chip was removed; provider captions, saved files,
  /// OpenSubtitles and style all live inside Audio & subtitles.
  static const List<String> defaultLeft = <String>[
    'speed',
    'tracks',
    'quality',
    'sources',
    'more',
  ];
  static const List<String> defaultRight = <String>['rotate', 'fit'];

  /// One-time layout move for owners upgrading from the old HQ-in-the-top-bar
  /// arrangement. `load` stays pure so the editor's round-trip tests keep
  /// working; the player and the editor use this migration-aware reader.
  static const String migrationKey = 'player.controlsLayoutV2';

  /// Second one-time move: the owner asked for the transparent, clean dock, so
  /// the AI 4K Enhancer and OpenSubtitles leave the visible bars and stay
  /// reachable through More. A manual placement made after this migration
  /// still wins.
  static const String migrationKeyV3 = 'player.controlsLayoutV3';

  /// Third one-time move: Rotate and Aspect ratio sit hard against the right
  /// edge while every other dock control stays on the left. As with V3, a
  /// manual placement made after this migration still wins.
  static const String migrationKeyV4 = 'player.controlsLayoutV4';

  /// Fourth one-time move: removes the retired dedicated Subtitles chip from
  /// saved layouts. Existing installs keep a stale id until this runs, so
  /// deleting the control from this build alone was not enough.
  static const String migrationKeyV7 = 'player.controlsLayoutV7';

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

  /// Reads the saved layout and applies the 2026 player refresh without
  /// touching preferences. Build methods call this, so it stays pure.
  /// [ensureMigrated] persists the result once a frame is idle.
  static PlayerControlsConfig loadMigrated(AppSettingsController settings) {
    PlayerControlsConfig loaded = load(settings);
    if (!settings.getPref<bool>(migrationKey, false)) {
      loaded = _migrated(loaded);
    }
    if (!settings.getPref<bool>(migrationKeyV3, false)) {
      loaded = _migratedCleanDock(loaded);
    }
    if (!settings.getPref<bool>(migrationKeyV4, false)) {
      loaded = _migratedRightRail(loaded);
    }
    if (!settings.getPref<bool>(migrationKeyV7, false)) {
      loaded = _migratedRemoveSubtitlesChip(loaded);
    }
    return loaded;
  }

  /// Persists the one-time layout refreshes. Safe to call from a post-frame
  /// callback; never call this while a widget is building, because writing a
  /// pref notifies [AppSettingsScope] listeners.
  static PlayerControlsConfig ensureMigrated(AppSettingsController settings) {
    PlayerControlsConfig loaded = load(settings);
    if (!settings.getPref<bool>(migrationKey, false)) {
      loaded = _migrated(loaded);
      loaded.save(settings);
      settings.setPrefBool(migrationKey, true);
    }
    if (!settings.getPref<bool>(migrationKeyV3, false)) {
      loaded = _migratedCleanDock(loaded);
      loaded.save(settings);
      settings.setPrefBool(migrationKeyV3, true);
    }
    if (!settings.getPref<bool>(migrationKeyV4, false)) {
      loaded = _migratedRightRail(loaded);
      loaded.save(settings);
      settings.setPrefBool(migrationKeyV4, true);
    }
    if (!settings.getPref<bool>(migrationKeyV7, false)) {
      loaded = _migratedRemoveSubtitlesChip(loaded);
      loaded.save(settings);
      settings.setPrefBool(migrationKeyV7, true);
    }
    return loaded;
  }

  static PlayerControlsConfig _migratedRemoveSubtitlesChip(
    PlayerControlsConfig loaded,
  ) {
    List<String> withoutSubtitles(List<String> ids) => <String>[
          for (final String id in ids)
            if (id != 'subtitles') id,
        ];
    return PlayerControlsConfig(
      top: withoutSubtitles(loaded.top),
      left: withoutSubtitles(loaded.left),
      right: withoutSubtitles(loaded.right),
    ).sanitised();
  }

  static PlayerControlsConfig _migratedRightRail(PlayerControlsConfig loaded) {
    final List<String> right = <String>[
      for (final String id in loaded.right)
        if (id != 'rotate' && id != 'fit') id,
    ];
    for (final String id in <String>['rotate', 'fit']) {
      if (!right.contains(id)) right.add(id);
    }
    return PlayerControlsConfig(
      top: <String>[
        for (final String id in loaded.top)
          if (id != 'rotate' && id != 'fit') id,
      ],
      left: <String>[
        for (final String id in loaded.left)
          if (id != 'rotate' && id != 'fit') id,
      ],
      right: right,
    ).sanitised();
  }

  static PlayerControlsConfig _migratedCleanDock(PlayerControlsConfig loaded) {
    List<String> withoutTools(List<String> ids) => <String>[
          for (final String id in ids)
            if (id != 'aiUpscale' && id != 'opensub') id,
        ];
    return PlayerControlsConfig(
      top: withoutTools(loaded.top),
      left: withoutTools(loaded.left),
      right: withoutTools(loaded.right),
    ).sanitised();
  }

  static PlayerControlsConfig _migrated(PlayerControlsConfig loaded) {
    final bool qualityWasTop = loaded.top.contains('quality');
    final PlayerControlsConfig moved = qualityWasTop
        ? loaded.moved('quality', PlayerControlSlot.left)
        : loaded;
    final List<String> left = List<String>.of(moved.left);
    if (qualityWasTop) {
      left.remove('quality');
      final int tracks = left.indexOf('tracks');
      left.insert(tracks >= 0 ? tracks + 1 : left.length, 'quality');
    }
    int insertAt = left.indexOf('quality');
    insertAt = insertAt >= 0 ? insertAt + 1 : left.length;
    for (final String id in <String>['aiUpscale', 'opensub']) {
      if (moved.slotOf(id) == PlayerControlSlot.hidden) {
        left.insert(insertAt, id);
        insertAt += 1;
      }
    }
    return PlayerControlsConfig(
      top: moved.top,
      left: left,
      right: moved.right,
    ).sanitised();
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
