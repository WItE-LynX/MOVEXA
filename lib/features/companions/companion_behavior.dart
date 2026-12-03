import 'dart:math';

import 'data/companion_library.dart';

/// Pure behaviour state machine for the roaming companion.
///
/// The overlay owns pixels, the ticker and hit-testing; this class owns which
/// supplied clip should play. Keeping it pure makes idle, reaction and drag
/// transitions testable without pumping a frame.
class CompanionBehavior {
  CompanionBehavior({
    Random? random,
    this.idleBehaviour = CompanionIdleBehaviour.wander,
    this.reactionsEnabled = true,
  }) : _random = random ?? Random();

  static const Set<String> reactionPoses = <String>{
    'smile',
    'joy',
    'shy',
    'sad',
    'angry',
    'panic',
    'guitar',
  };

  static const Set<String> _longPressPoses = <String>{
    'shy',
    'sad',
    'angry',
    'panic',
    'guitar',
  };

  final Random _random;
  CompanionIdleBehaviour idleBehaviour;
  bool reactionsEnabled;

  String pose = 'idle';
  bool facingRight = true;
  bool moving = false;

  bool _walkRequested = false;
  double _poseAge = 0;
  double _idleAge = 0;
  double _nextWanderAt = 4;
  double _walkPause = 0;

  double get poseAge => _poseAge;
  double get idleAge => _idleAge;

  void reset() {
    pose = 'idle';
    facingRight = true;
    moving = false;
    _walkRequested = false;
    _poseAge = 0;
    _idleAge = 0;
    _nextWanderAt = 3 + _random.nextDouble() * 4;
    _walkPause = 0;
  }

  /// True once after [update] asked the overlay for a new roam target.
  bool consumeWalkRequest() {
    if (!_walkRequested) return false;
    _walkRequested = false;
    return true;
  }

  /// Advance the state machine. [canWander] is false for reduce-motion,
  /// performance mode and while a pointer is held.
  void update(double dt, {bool canWander = true}) {
    if (dt <= 0 || pose == 'drag') return;
    _poseAge += dt;

    if (pose == 'fall') {
      if (_poseAge >= 0.55) _setPose('flop');
      return;
    }
    if (pose == 'flop') {
      if (_poseAge >= 0.8) _setPose('idle');
      return;
    }
    if (reactionPoses.contains(pose)) {
      final double duration = pose == 'smile' || pose == 'joy' ? 1.6 : 2.2;
      if (_poseAge >= duration) _setPose('idle');
      return;
    }
    if (!canWander) {
      if (pose != 'idle') _setPose('idle');
      return;
    }
    if (pose == 'sit') {
      if (_poseAge >= 16) _setPose('sleep');
      return;
    }
    if (pose == 'sleep') return;
    _idleAge += dt;
    if (moving) return;

    if (idleBehaviour == CompanionIdleBehaviour.sleep && _idleAge >= 12) {
      _setPose('sleep');
      return;
    }
    if (_idleAge >= 20) {
      _setPose('sleep');
      return;
    }
    if (_idleAge >= 8) {
      _setPose('sit');
      return;
    }
    if (idleBehaviour == CompanionIdleBehaviour.wander &&
        _idleAge >= _nextWanderAt) {
      startWalk();
    }
  }

  void startWalk() {
    pose = 'walk_side';
    moving = true;
    _walkRequested = true;
    _poseAge = 0;
    _idleAge = 0;
    _nextWanderAt = 4 + _random.nextDouble() * 5;
  }

  /// Called by the overlay when it reaches the roam target.
  void arrive() {
    moving = false;
    _setPose('idle');
    _idleAge = 0;
    _walkPause = 1.2 + _random.nextDouble() * 2.5;
    _nextWanderAt = _walkPause + 3 + _random.nextDouble() * 3;
  }

  void tap() {
    if (!reactionsEnabled) return;
    _setPose('smile');
  }

  void doubleTap() {
    if (!reactionsEnabled) return;
    _setPose('joy');
  }

  void longPress() {
    if (!reactionsEnabled) return;
    final List<String> options = _longPressPoses.toList()..sort();
    _setPose(options[_random.nextInt(options.length)]);
  }

  void dragStart() {
    moving = false;
    _walkRequested = false;
    _setPose('drag');
  }

  void dragEnd() {
    _setPose('fall');
  }

  void lookTowards(double dx) {
    if (dx.abs() < 0.5) return;
    facingRight = dx > 0;
  }

  void _setPose(String next) {
    pose = next;
    moving = next == 'walk_side';
    _poseAge = 0;
    if (next == 'idle') _idleAge = 0;
  }
}
