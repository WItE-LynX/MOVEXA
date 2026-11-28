import 'dart:math';

/// User-provided Who's watching backgrounds (CR-14).
///
/// The twenty bundled files are the highest-resolution subset of the thirty
/// supplied pictures. The rest are listed in
/// `docs/PROFILE_BACKGROUND_MANIFEST.json` and `docs/ASSET_INDEX.md`.
/// Every file is marked `user-provided`; no third-party artwork is copied by
/// the build itself.
const List<String> profileBackgroundAssets = <String>[
  'assets/backgrounds/profile/profile_01.jpg',
  'assets/backgrounds/profile/profile_02.jpg',
  'assets/backgrounds/profile/profile_03.jpg',
  'assets/backgrounds/profile/profile_04.jpg',
  'assets/backgrounds/profile/profile_05.jpg',
  'assets/backgrounds/profile/profile_06.jpg',
  'assets/backgrounds/profile/profile_07.jpg',
  'assets/backgrounds/profile/profile_08.jpg',
  'assets/backgrounds/profile/profile_09.jpg',
  'assets/backgrounds/profile/profile_10.jpg',
  'assets/backgrounds/profile/profile_11.jpg',
  'assets/backgrounds/profile/profile_12.jpg',
  'assets/backgrounds/profile/profile_13.jpg',
  'assets/backgrounds/profile/profile_14.jpg',
  'assets/backgrounds/profile/profile_15.jpg',
  'assets/backgrounds/profile/profile_16.jpg',
  'assets/backgrounds/profile/profile_17.jpg',
  'assets/backgrounds/profile/profile_18.jpg',
  'assets/backgrounds/profile/profile_19.jpg',
  'assets/backgrounds/profile/profile_20.jpg',
];

/// Shuffled-bag order for the rotating background.
///
/// The first pick is random, every picture is shown once per cycle, and the
/// last picture of one cycle is never the first of the next. Corrupt files can
/// be marked bad and are skipped without stalling the rotation.
class ProfileBackgroundSequence {
  ProfileBackgroundSequence(int length, {Random? random})
      : _length = length,
        _random = random ?? Random() {
    _refill();
  }

  final int _length;
  final Random _random;
  final List<int> _bag = <int>[];
  final Set<int> _bad = <int>{};
  int? _last;

  int get length => _length;
  int get usableCount => _length - _bad.length;
  int? get last => _last;

  void _refill() {
    _bag
      ..clear()
      ..addAll(<int>[
        for (int index = 0; index < _length; index++)
          if (!_bad.contains(index)) index,
      ]);
    _bag.shuffle(_random);
    // We pop from the end, so the next item is `_bag.last`.
    if (_bag.length > 1 && _bag.last == _last) {
      final int swap = _bag.indexWhere((int value) => value != _last);
      if (swap >= 0) {
        final int other = _bag[swap];
        _bag[swap] = _bag.last;
        _bag[_bag.length - 1] = other;
      }
    }
  }

  /// Peeks at the next picture without consuming it.
  int? peekNext() {
    if (_length == 0 || _bad.length >= _length) return null;
    if (_bag.isEmpty) _refill();
    return _bag.isEmpty ? null : _bag.last;
  }

  /// Returns the next picture index, or null when every picture is unusable.
  int? next() {
    if (_length == 0 || _bad.length >= _length) return null;
    for (int attempt = 0; attempt < _length + 1; attempt++) {
      if (_bag.isEmpty) _refill();
      if (_bag.isEmpty) return null;
      final int candidate = _bag.removeLast();
      if (_bad.contains(candidate)) continue;
      if (_length > 1 && candidate == _last && _bag.isNotEmpty) {
        final int swap = _bag.indexWhere((int value) => value != _last);
        if (swap >= 0) {
          final int other = _bag[swap];
          _bag[swap] = candidate;
          _bag.add(other);
          continue;
        }
      }
      _last = candidate;
      return candidate;
    }
    return null;
  }

  void markBad(int index) {
    if (index < 0 || index >= _length) return;
    _bad.add(index);
    _bag.remove(index);
    if (_last == index) _last = null;
  }

  bool isBad(int index) => _bad.contains(index);
}
