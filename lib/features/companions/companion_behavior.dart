import 'dart:math';

import 'data/companion_library.dart';

/// A small idle flourish chosen by weighted randomness. These reuse supplied
/// clips; `lookAround` only turns the sprite, so no artwork is invented.
enum CompanionIdleFlavor { lookAround, stretch, yawn, hum, shuffle }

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

  /// CR-54c / A4-D09. Sit and Sleep return to automatic behaviour when the
  /// hold ends; Walk is a timed roam. Dance maps to the supplied `joy` clip and
  /// Greet/Wave to `smile`; the packages have no separate dance/greet art.
  static const Map<String, double> actionDurations = <String, double>{
    'sit': 20,
    'sleep': 40,
    'walk': 15,
    'joy': 12,
    'smile': 4,
    'shy': 5,
    'angry': 3.2,
    'sad': 4,
    'guitar': 5,
    'box': 6,
    'roll': 2.4,
  };

  /// Poses that end on their own. `sit` and `sleep` are handled separately so
  /// the automatic idle cycle can sit first and then nap for a while before
  /// waking up on its own.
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

  static const Map<CompanionIdleFlavor, int> _flavorWeights =
      <CompanionIdleFlavor, int>{
    CompanionIdleFlavor.lookAround: 30,
    CompanionIdleFlavor.hum: 22,
    CompanionIdleFlavor.shuffle: 20,
    CompanionIdleFlavor.stretch: 16,
    CompanionIdleFlavor.yawn: 12,
  };

  final Random _random;
  CompanionIdleBehaviour idleBehaviour;
  bool reactionsEnabled;

  String pose = 'idle';
  bool facingRight = true;
  bool moving = false;

  bool _walkRequested = false;
  bool _shuffleRequested = false;
  bool _shuffleWalk = false;
  bool _settleCycle = false;
  double _walkRemaining = 0;
  double _poseAge = 0;
  double _idleAge = 0;
  double _nextWanderAt = 4;
  double _poseDuration = 0;
  String _manualPose = '';

  CompanionIdleFlavor? _flavor;
  CompanionIdleFlavor? _lastFlavor;
  double _flavorAge = 0;
  double _nextFlavorAt = 2.5;
  bool _lookFlipped = false;

  double get poseAge => _poseAge;
  double get idleAge => _idleAge;

  bool get isManual => _manualPose.isNotEmpty;

  /// True while the companion deliberately holds a pose, so a tap should react
  /// in place instead of replacing the pose or opening the menu.
  bool get holdsPose => pose == 'sit' || pose == 'sleep' || isManual;

  CompanionIdleFlavor? get flavor => _flavor;

  void reset() {
    pose = 'idle';
    facingRight = true;
    moving = false;
    _walkRequested = false;
    _shuffleRequested = false;
    _shuffleWalk = false;
    _settleCycle = false;
    _walkRemaining = 0;
    _poseAge = 0;
    _idleAge = 0;
    _nextWanderAt = 3 + _random.nextDouble() * 4;
    _poseDuration = 0;
    _manualPose = '';
    _flavor = null;
    _lastFlavor = null;
    _flavorAge = 0;
    _nextFlavorAt = 2.5;
    _lookFlipped = false;
  }

  /// A held pose for the player-only "sit & watch" mode. Zero duration means
  /// [update] returns before the pose can expire; the companion only moves when
  /// the viewer drags it.
  void watchPose(String key) {
    _setPose(key == 'sleep' ? 'sleep' : 'sit', manual: true);
  }

  /// True once after [update] asked the overlay for a new roam target.
  bool consumeWalkRequest() {
    if (!_walkRequested) return false;
    _walkRequested = false;
    return true;
  }

  /// True once when the next target should stay close for a small shuffle.
  bool consumeShuffleRequest() {
    if (!_shuffleRequested) return false;
    _shuffleRequested = false;
    return true;
  }

  /// Advance the state machine. [canWander] is false while the pose panel is
  /// open, during reduced motion and while a pointer is held.
  void update(double dt, {bool canWander = true}) {
    if (dt <= 0 || pose == 'drag') return;
    _poseAge += dt;

    // The overlay owns 2D throw physics and calls [land] when it settles.
    if (pose == 'fall') return;

    if (_poseDuration > 0) {
      if (_poseAge >= _poseDuration) _enterIdle();
      return;
    }
    if (_manualPose.isNotEmpty) return;

    if (!canWander) {
      if (pose != 'idle') _enterIdle();
      return;
    }

    if (_walkRemaining > 0) {
      _walkRemaining -= dt;
      if (_walkRemaining <= 0) {
        moving = false;
        _walkRequested = false;
        _shuffleWalk = false;
        _enterIdle();
        return;
      }
    }

    if (pose == 'sit') {
      if (_poseAge >= 20) _setPose('sleep');
      return;
    }
    if (pose == 'sleep') {
      // An automatic nap ends on its own so the companion resumes roaming
      // instead of staying on the held sleep frame forever. Manual and
      // "watch together" sleeps hold until dismissed.
      if (_manualPose.isEmpty && _poseAge >= actionDurations['sleep']!) {
        _enterIdle();
      }
      return;
    }
    if (moving) return;

    _idleAge += dt;
    _updateFlavor(dt);
    if (_flavor != null) return;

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
        !_settleCycle &&
        _idleAge >= _nextWanderAt) {
      startWalk();
    }
  }

  void startWalk({double duration = 0, bool shuffle = false}) {
    pose = 'walk_side';
    moving = true;
    _walkRequested = true;
    _shuffleRequested = shuffle;
    _shuffleWalk = shuffle;
    _walkRemaining = duration;
    _poseAge = 0;
    _idleAge = 0;
    _poseDuration = 0;
    _manualPose = '';
    _flavor = null;
    _nextWanderAt = 5 + _random.nextDouble() * 4;
  }

  void startRoll() {
    pose = 'roll';
    moving = true;
    _walkRequested = true;
    _shuffleWalk = false;
    _walkRemaining = 0;
    _poseAge = 0;
    _idleAge = 0;
    _poseDuration = 2.4;
    _manualPose = '';
    _flavor = null;
  }

  /// Apply a choice from the pose panel. `close` is handled by the panel.
  void setManualPose(String key) {
    switch (key) {
      case 'idle':
        _enterIdle();
        _nextWanderAt = 30;
        return;
      case 'walk':
        startWalk(duration: actionDurations['walk']!);
        return;
      case 'roll':
        startRoll();
        return;
      case 'sit':
      case 'sleep':
        _setPose(
          key,
          manual: true,
          duration: actionDurations[key]!,
        );
        return;
      default:
        _setPose(
          key,
          manual: true,
          duration: actionDurations[key] ?? 4,
        );
    }
  }

  /// Called by the overlay when it reaches the roam target.
  void arrive() {
    if (pose == 'roll' && _poseDuration > 0 && _poseAge < _poseDuration) {
      moving = false;
      return;
    }
    // A timed walk keeps choosing nearby targets until its clock runs out.
    if (pose == 'walk_side' && _walkRemaining > 0 && !_shuffleWalk) {
      _walkRequested = true;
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
    _setPose('joy', duration: 2.2);
  }

  void dragStart() {
    moving = false;
    _walkRequested = false;
    _shuffleRequested = false;
    _shuffleWalk = false;
    _walkRemaining = 0;
    _flavor = null;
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

  void _updateFlavor(double dt) {
    if (_flavor == CompanionIdleFlavor.lookAround) {
      _flavorAge += dt;
      if (!_lookFlipped && _flavorAge >= 0.55) {
        facingRight = !facingRight;
        _lookFlipped = true;
      }
      if (_flavorAge >= 2.2) {
        facingRight = !facingRight;
        _endFlavor();
      }
      return;
    }
    if (_flavor != null) return;
    _nextFlavorAt -= dt;
    if (_nextFlavorAt > 0) return;
    _startFlavor();
  }

  void _startFlavor() {
    final CompanionIdleFlavor next = _pickFlavor();
    _lastFlavor = next;
    _flavorAge = 0;
    _lookFlipped = false;
    switch (next) {
      case CompanionIdleFlavor.lookAround:
        break;
      case CompanionIdleFlavor.stretch:
        _setPose('joy', duration: 2.0);
        break;
      case CompanionIdleFlavor.yawn:
        _setPose('sleep', duration: 2.2);
        break;
      case CompanionIdleFlavor.hum:
        _setPose('smile', duration: 2.6);
        break;
      case CompanionIdleFlavor.shuffle:
        startWalk(duration: 1.8, shuffle: true);
        break;
    }
    _flavor = next;
  }

  CompanionIdleFlavor _pickFlavor() {
    final int total = _flavorWeights.values.fold<int>(
      0,
      (int sum, int weight) => sum + weight,
    );
    for (int attempt = 0; attempt < 4; attempt++) {
      int roll = _random.nextInt(total);
      for (final MapEntry<CompanionIdleFlavor, int> entry
          in _flavorWeights.entries) {
        roll -= entry.value;
        if (roll < 0) {
          if (entry.key == _lastFlavor && attempt < 3) break;
          return entry.key;
        }
      }
    }
    return CompanionIdleFlavor.lookAround;
  }

  void _endFlavor() {
    _flavor = null;
    _flavorAge = 0;
    _nextFlavorAt = 4 + _random.nextDouble() * 3;
  }

  void _enterIdle() {
    _setPose('idle');
    _idleAge = 0;
    _settleCycle = _random.nextDouble() < 0.45;
    _nextWanderAt = _settleCycle ? 999 : 3 + _random.nextDouble() * 4;
    _nextFlavorAt = 2.5 + _random.nextDouble() * 2;
    _flavor = null;
  }

  void _setPose(String next, {bool manual = false, double duration = 0}) {
    pose = next;
    moving = next == 'walk_side' || next == 'roll';
    _poseAge = 0;
    _poseDuration = duration;
    _manualPose = manual ? next : '';
    _flavor = null;
    if (next == 'idle') {
      _idleAge = 0;
      _poseDuration = 0;
      _manualPose = '';
    }
  }
}
