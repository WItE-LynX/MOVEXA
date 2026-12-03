import 'dart:math' as math;

/// Small blink scheduler for the supplied eye boxes.
///
/// The reference closes the eyes for 0.13 s, then waits 2.2-4.8 s. Blinking is
/// only allowed on idle/walk frames, matching the Godot sprite renderer.
class CompanionBlink {
  CompanionBlink({
    math.Random? random,
    this.length = 0.13,
    this.minWait = 2.2,
    this.maxWait = 4.8,
    double firstWait = 2.4,
  })  : _random = random ?? math.Random(),
        _wait = firstWait;

  final math.Random _random;
  final double length;
  final double minWait;
  final double maxWait;

  double _wait;
  double _remaining = 0;

  bool get isBlinking => _remaining > 0;

  /// 0 at the start of the blink, 1 at the end.
  double get progress {
    if (_remaining <= 0) return 0;
    return (1 - _remaining / length).clamp(0.0, 1.0);
  }

  /// Same curve as the reference: a quick lid sweep.
  double get lidAlpha {
    if (_remaining <= 0) return 0;
    return (math.sin(progress * math.pi) * 3).clamp(0.0, 1.0);
  }

  void update(double dt, {required bool canBlink}) {
    if (dt <= 0) return;
    if (!canBlink) {
      _remaining = 0;
      return;
    }
    if (_remaining > 0) {
      _remaining = math.max(0, _remaining - dt);
      if (_remaining == 0) _schedule();
      return;
    }
    _wait -= dt;
    if (_wait <= 0) {
      _remaining = length;
      _wait = 0;
    }
  }

  void reset() {
    _remaining = 0;
    _wait = 1.2;
  }

  void _schedule() {
    _wait = minWait + _random.nextDouble() * (maxWait - minWait);
  }
}
