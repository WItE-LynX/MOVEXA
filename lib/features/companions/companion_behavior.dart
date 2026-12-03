import 'dart:math';

import 'data/companion_library.dart';

/// Pure behaviour state machine for the roaming companion.
///
/// The overlay owns pixels, the ticker and hit-testing; this class owns which
/// supplied clip should play. Keeping it pure makes idle, reaction, manual-pose
/// and drag transitions testable without pumping a frame.
class CompanionBehavior {
  CompanionBehavior({
    Random? random,
    this.idleBehaviour = CompanionIdleBehaviour.wander,
    this.reactionsEnabled = true,
  }) : _random = random ?? Random();

  /// The exact order required by the pose panel. `close` is a panel action,
  /// not a clip; the overlay handles it separately.
  static const List<String> poseMenuOrder = <String>[
    'idle',
    'walk',
    'sit',
    'sleep',
    'smile',
    'shy',
    'joy',
    'angry',
    'sad',
    'guitar',
    'box',
    'roll',
    'close',
  ];

  static const Map<String, String> defaultPoseLabels = <String, String>{
    'idle': 'Idle',
    'walk': 'Walk',
    'sit': 'Sit',
    'sleep': 'Sleep',
    'smile': 'Smile',
    'shy': 'Shy',
    'joy': 'Joy',
    'angry': 'Angry',
    'sad': 'Sad',
    'guitar': 'Guitar',
    'box': 'Box',
    'roll': 'Roll',
    'close': 'Close',
  };

  /// Poses that end on their own. `sit` and `sleep` are handled separately so
  /// the automatic idle cycle can keep them until the next interaction.
  static const Set<String> reactionPoses = <String>{
    'smile',
    'joy',
    'shy',
    'sad',
    'angry',
    'guitar',
    'box',
    'melt',
    'panic',
  };

  static const Set<String> _longPressPoses = <String>{
    'shy',
    'sad',
    'angry',
    'panic',
    'guitar',
  };

  static const Map<String, double> _manualDurations = <String, double>{
    'smile': 5.0,
    'shy': 5.0,
    'joy': 3.5,
    'angry': 3.2,
    'sad': 4.0,
    'guitar': 5.0,
    'box': 6.0,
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
  double _poseDuration = 0;
  String _manualPose = '';

  double get poseAge => _poseAge;
  double get idleAge => _idleAge;

  bool get isManual => _manualPose.isNotEmpty;

  void reset() {
    pose = 'idle';
    facingRight = true;
    moving = false;
    _walkRequested = false;
    _poseAge = 0;
    _idleAge = 0;
    _nextWanderAt = 3 + _random.nextDouble() * 4;
    _poseDuration = 0;
    _manualPose = '';
  }

  /// True once after [update] asked the overlay for a new roam target.
  bool consumeWalkRequest() {
    if (!_walkRequested) return false;
    _walkRequested = false;
    return true;
  }

  /// Advance the state machine. [canWander] is false while the pose panel is
  /// open, during reduced motion and while a pointer is held.
  void update(double dt, {bool canWander = true}) {
    if (dt <= 0 || pose == 'drag') return;
    _poseAge += dt;

    // Legacy fall settling, kept for the pre-port overlay until STEP 1 swaps
    // in the 2D throw physics that calls [land].
    if (pose == 'fall') {
      if (_poseAge >= 0.55) _setPose('flop');
      return;
    }
    if (pose == 'flop') {
      if (_poseAge >= 0.8) _setPose('idle');
      return;
    }

    if (_poseDuration > 0) {
      if (_poseAge >= _poseDuration) _enterIdle();
      return;
    }
    if (_manualPose.isNotEmpty) return;

    if (!canWander) {
      if (pose != 'idle') _enterIdle();
      return;
    }

    if (pose == 'sit') {
      if (_poseAge >= 16) _setPose('sleep');
      return;
    }
    if (pose == 'sleep') return;
    if (moving) return;

    _idleAge += dt;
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
    _poseDuration = 0;
    _manualPose = '';
    _nextWanderAt = 4 + _random.nextDouble() * 5;
  }

  void startRoll() {
    pose = 'roll';
    moving = true;
    _walkRequested = true;
    _poseAge = 0;
    _idleAge = 0;
    _poseDuration = 2.4;
    _manualPose = '';
  }

  /// Apply a choice from the pose panel. `close` is handled by the panel.
  void setManualPose(String key) {
    switch (key) {
      case 'idle':
        _enterIdle();
        _nextWanderAt = 30;
        return;
      case 'walk':
        startWalk();
        return;
      case 'roll':
        startRoll();
        return;
      case 'sit':
      case 'sleep':
        _setPose(key, manual: true, duration: 30);
        return;
      default:
        _setPose(
          key,
          manual: true,
          duration: _manualDurations[key] ?? 4,
        );
    }
  }

  /// Called by the overlay when it reaches the roam target.
  void arrive() {
    if (pose == 'roll' && _poseDuration > 0 && _poseAge < _poseDuration) {
      moving = false;
      return;
    }
    _enterIdle();
  }

  void tap() {
    if (!reactionsEnabled) return;
    _setPose('smile', duration: 1.6);
  }

  void doubleTap() {
    if (!reactionsEnabled) return;
    _setPose('joy', duration: 1.6);
  }

  /// Kept for the pre-port overlay. STEP 1 replaces this with the pose panel.
  void longPress() {
    if (!reactionsEnabled) return;
    final List<String> options = _longPressPoses.toList()..sort();
    _setPose(
      options[_random.nextInt(options.length)],
      duration: 2.2,
    );
  }

  void dragStart() {
    moving = false;
    _walkRequested = false;
    _setPose('drag');
  }

  void dragEnd() {
    _setPose('fall');
  }

  /// Called when 2D throw physics settles.
  void land() {
    _enterIdle();
  }

  void lookTowards(double dx) {
    if (dx.abs() < 0.5) return;
    facingRight = dx > 0;
  }

  void _enterIdle() {
    _setPose('idle');
    _idleAge = 0;
    _nextWanderAt = 3 + _random.nextDouble() * 4;
  }

  void _setPose(String next, {bool manual = false, double duration = 0}) {
    pose = next;
    moving = next == 'walk_side' || next == 'roll';
    _poseAge = 0;
    _poseDuration = duration;
    _manualPose = manual ? next : '';
    if (next == 'idle') {
      _idleAge = 0;
      _poseDuration = 0;
      _manualPose = '';
    }
  }
}
