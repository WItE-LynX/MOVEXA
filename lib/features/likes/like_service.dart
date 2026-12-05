import 'package:flutter/foundation.dart';

import '../../core/settings/app_settings.dart';

/// Local like state and the optional demo count.
///
/// The real count is server-owned in Batch B. Debug and profile builds show a
/// deterministic demo count so the layout and tests exercise the badge; release
/// builds show no count until accounts arrive, but the local like still works.
/// Kids Mode hides counts because social surfaces stay restricted.
abstract interface class LikeService {
  bool isLiked(String titleId);

  /// Null when no backend/demo count exists for this build or profile.
  int? likeCount(String titleId);

  /// Flips the local state and returns the new liked value.
  bool toggle(String titleId);
}

class LocalLikeService implements LikeService {
  LocalLikeService(this.settings, {this.demoCounts = !kReleaseMode});

  final AppSettingsController settings;
  final bool demoCounts;

  String _key(String titleId) => 'likes.${settings.activeProfileId}.$titleId';

  @override
  bool isLiked(String titleId) {
    return settings.getPref<bool>(_key(titleId), false);
  }

  @override
  int? likeCount(String titleId) {
    if (!demoCounts || settings.profileKidsMode) return null;
    final int base = 120 + (_stableHash(titleId) % 8800);
    return isLiked(titleId) ? base + 1 : base;
  }

  @override
  bool toggle(String titleId) {
    final bool next = !isLiked(titleId);
    settings.setPrefBool(_key(titleId), next);
    return next;
  }

  /// FNV-1a keeps the demo count stable across runs and Dart versions.
  int _stableHash(String value) {
    int hash = 0x811c9dc5;
    for (final int unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}

LikeService createLikeService(AppSettingsController settings) {
  return LocalLikeService(settings);
}
