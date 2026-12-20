import 'dart:math' as math;
import 'dart:ui';

/// Result of one 2D throw step.
class CompanionThrowStep {
  const CompanionThrowStep({
    required this.position,
    required this.velocity,
    required this.bounced,
    required this.settled,
  });

  final Offset position;
  final Offset velocity;
  final bool bounced;
  final bool settled;
}

/// Deterministic port of the reference throw physics:
/// 300 px/s^2 friction, 0.62 edge bounce, settle below 20 px/s. Positions are
/// the sprite's top-left corner and [bounds] is the rectangle that keeps the
/// whole sprite on screen.
class CompanionThrow {
  const CompanionThrow._();

  static const double friction = 300;
  static const double bounce = 0.62;
  static const double settleSpeed = 20;
  static const double maxDragSpeed = 760;
  static const double throwScale = 0.55;

  static Offset velocityFromDrag(Offset pixelsPerSecond) {
    double dx = pixelsPerSecond.dx;
    double dy = pixelsPerSecond.dy;
    final double speed = math.sqrt(dx * dx + dy * dy);
    if (speed > maxDragSpeed) {
      final double factor = maxDragSpeed / speed;
      dx *= factor;
      dy *= factor;
    }
    return Offset(dx, dy) * throwScale;
  }

  static CompanionThrowStep step({
    required Offset position,
    required Offset velocity,
    required Rect bounds,
    required double dt,
  }) {
    if (dt <= 0) {
      return CompanionThrowStep(
        position: position,
        velocity: velocity,
        bounced: false,
        settled: velocity.distance < settleSpeed,
      );
    }

    Offset nextPosition = position + velocity * dt;
    Offset nextVelocity = velocity;
    final double speed = nextVelocity.distance;
    if (speed > 0) {
      final double decel = math.min(speed, friction * dt);
      nextVelocity -= nextVelocity / speed * decel;
    }

    bool bounced = false;
    if (nextPosition.dx < bounds.left) {
      nextPosition = Offset(bounds.left, nextPosition.dy);
      nextVelocity = Offset(nextVelocity.dx.abs() * bounce, nextVelocity.dy);
      bounced = true;
    } else if (nextPosition.dx > bounds.right) {
      nextPosition = Offset(bounds.right, nextPosition.dy);
      nextVelocity = Offset(-nextVelocity.dx.abs() * bounce, nextVelocity.dy);
      bounced = true;
    }
    if (nextPosition.dy < bounds.top) {
      nextPosition = Offset(nextPosition.dx, bounds.top);
      nextVelocity = Offset(nextVelocity.dx, nextVelocity.dy.abs() * bounce);
      bounced = true;
    } else if (nextPosition.dy > bounds.bottom) {
      nextPosition = Offset(nextPosition.dx, bounds.bottom);
      nextVelocity = Offset(nextVelocity.dx, -nextVelocity.dy.abs() * bounce);
      bounced = true;
    }

    if (nextVelocity.distance < settleSpeed) {
      nextVelocity = Offset.zero;
    }
    return CompanionThrowStep(
      position: nextPosition,
      velocity: nextVelocity,
      bounced: bounced,
      settled: nextVelocity == Offset.zero,
    );
  }
}
