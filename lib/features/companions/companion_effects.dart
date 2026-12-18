import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/material.dart';

/// Kinds drawn by the companion effect layer. All shapes are original vectors;
/// no bitmap effect art is bundled.
enum CompanionEffectKind {
  heart,
  sparkle,
  star,
  sweat,
  note,
  zzz,
  blush,
  confetti,
}

/// One short-lived particle in stage coordinates.
@immutable
class CompanionEffectParticle {
  const CompanionEffectParticle({
    required this.kind,
    required this.position,
    required this.velocity,
    required this.age,
    required this.life,
    required this.size,
    required this.color,
    this.rotation = 0,
    this.spin = 0,
  });

  final CompanionEffectKind kind;
  final Offset position;
  final Offset velocity;
  final double age;
  final double life;
  final double size;
  final Color color;
  final double rotation;
  final double spin;

  double get progress => (age / life).clamp(0.0, 1.0);

  CompanionEffectParticle advance(double dt) {
    final double damping = math.pow(0.985, dt * 60).toDouble();
    return CompanionEffectParticle(
      kind: kind,
      position: position + velocity * dt,
      velocity: velocity * damping,
      age: age + dt,
      life: life,
      size: size,
      color: color,
      rotation: rotation + spin * dt,
      spin: spin,
    );
  }
}

/// Bounded particle store so the overlay keeps one ticker and one painter.
///
/// The list is the pool: once [maxParticles] is reached the oldest particle is
/// replaced, so an excited petting session cannot grow the heap without bound.
class CompanionEffectSystem {
  CompanionEffectSystem({math.Random? random, this.maxParticles = 64})
      : _random = random ?? math.Random();

  final math.Random _random;
  final int maxParticles;
  final List<CompanionEffectParticle> _particles = <CompanionEffectParticle>[];
  late final List<CompanionEffectParticle> _particlesView =
      UnmodifiableListView<CompanionEffectParticle>(_particles);
  final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  int _version = 0;
  int _spawned = 0;

  /// Read-only view over the pool; the overlay painter reads this only when
  /// [revision] fires instead of copying the list on every sprite tick.
  List<CompanionEffectParticle> get particles => _particlesView;

  /// Fires when the particle pool changes (spawn, advance, clear). The
  /// effects layer listens to this independently of the sprite ticker.
  ValueListenable<int> get revision => _revision;

  int get version => _version;

  int get spawned => _spawned;

  bool get isEmpty => _particles.isEmpty;

  void _bump() {
    _version++;
    _revision.value = _version;
  }

  /// Releases the notifier. Only the overlay that owns the system needs this.
  void dispose() {
    _revision.dispose();
  }

  void hearts(Offset origin, {int count = 3, required Color color}) {
    for (int index = 0; index < count; index++) {
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.heart,
          position: origin +
              Offset(
                _random.nextDouble() * 28 - 14,
                _random.nextDouble() * 8 - 4,
              ),
          velocity: Offset(
            _random.nextDouble() * 28 - 14,
            -26 - _random.nextDouble() * 16,
          ),
          age: 0,
          life: 0.9 + _random.nextDouble() * 0.5,
          size: 0.65 + _random.nextDouble() * 0.35,
          color: color,
          rotation: _random.nextDouble() * 0.5 - 0.25,
          spin: _random.nextDouble() * 0.8 - 0.4,
        ),
      );
    }
  }

  void sparkles(Offset origin, {int count = 7, required Color color}) {
    for (int index = 0; index < count; index++) {
      final double angle = _random.nextDouble() * math.pi * 2;
      final double speed = 22 + _random.nextDouble() * 42;
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.sparkle,
          position: origin +
              Offset(
                _random.nextDouble() * 12 - 6,
                _random.nextDouble() * 12 - 6,
              ),
          velocity: Offset(math.cos(angle), math.sin(angle)) * speed,
          age: 0,
          life: 0.45 + _random.nextDouble() * 0.35,
          size: 0.7 + _random.nextDouble() * 0.6,
          color: color,
          rotation: _random.nextDouble() * math.pi,
          spin: _random.nextDouble() * 3 - 1.5,
        ),
      );
    }
  }

  void stars(Offset origin, {int count = 4, required Color color}) {
    for (int index = 0; index < count; index++) {
      final double angle = _random.nextDouble() * math.pi * 2;
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.star,
          position: origin +
              Offset(
                _random.nextDouble() * 20 - 10,
                _random.nextDouble() * 10 - 5,
              ),
          velocity: Offset(math.cos(angle), math.sin(angle)) *
              (18 + _random.nextDouble() * 30),
          age: 0,
          life: 0.6 + _random.nextDouble() * 0.4,
          size: 0.55 + _random.nextDouble() * 0.45,
          color: color,
          rotation: _random.nextDouble() * math.pi,
          spin: _random.nextDouble() * 4 - 2,
        ),
      );
    }
  }

  void sweat(Offset origin, {int count = 1, required Color color}) {
    for (int index = 0; index < count; index++) {
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.sweat,
          position: origin +
              Offset(
                _random.nextDouble() * 10 - 5,
                -2 - _random.nextDouble() * 4,
              ),
          velocity: Offset(
            _random.nextDouble() * 12 - 6,
            18 + _random.nextDouble() * 16,
          ),
          age: 0,
          life: 0.7 + _random.nextDouble() * 0.3,
          size: 0.55 + _random.nextDouble() * 0.25,
          color: color,
        ),
      );
    }
  }

  void notes(Offset origin, {int count = 2, required Color color}) {
    for (int index = 0; index < count; index++) {
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.note,
          position: origin +
              Offset(
                _random.nextDouble() * 26 - 6,
                _random.nextDouble() * 8 - 4,
              ),
          velocity: Offset(
            _random.nextDouble() * 20 - 10,
            -20 - _random.nextDouble() * 14,
          ),
          age: 0,
          life: 0.9 + _random.nextDouble() * 0.5,
          size: 0.6 + _random.nextDouble() * 0.35,
          color: color,
          rotation: _random.nextDouble() * 0.4 - 0.2,
          spin: _random.nextDouble() * 1.2 - 0.6,
        ),
      );
    }
  }

  void sleepZ(Offset origin, {int count = 1, required Color color}) {
    for (int index = 0; index < count; index++) {
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.zzz,
          position: origin +
              Offset(
                8 + _random.nextDouble() * 12,
                -6 - _random.nextDouble() * 6,
              ),
          velocity: Offset(4 + _random.nextDouble() * 6, -12),
          age: 0,
          life: 1.3 + _random.nextDouble() * 0.5,
          size: 0.55 + _random.nextDouble() * 0.3,
          color: color,
          rotation: _random.nextDouble() * 0.3 - 0.15,
          spin: _random.nextDouble() * 0.4 - 0.2,
        ),
      );
    }
  }

  void blush(Offset origin, {int count = 2, required Color color}) {
    for (int index = 0; index < count; index++) {
      final double side = index.isEven ? -1 : 1;
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.blush,
          position: origin + Offset(side * 9.0, 8 + _random.nextDouble() * 2),
          velocity: Offset.zero,
          age: 0,
          life: 0.8 + _random.nextDouble() * 0.3,
          size: 0.7 + _random.nextDouble() * 0.2,
          color: color,
        ),
      );
    }
  }

  void confetti(Offset origin, {int count = 6, required Color color}) {
    for (int index = 0; index < count; index++) {
      final double angle = _random.nextDouble() * math.pi * 2;
      _add(
        CompanionEffectParticle(
          kind: CompanionEffectKind.confetti,
          position: origin +
              Offset(
                _random.nextDouble() * 30 - 15,
                _random.nextDouble() * 12 - 6,
              ),
          velocity: Offset(math.cos(angle), math.sin(angle)) *
              (24 + _random.nextDouble() * 34),
          age: 0,
          life: 0.8 + _random.nextDouble() * 0.5,
          size: 0.45 + _random.nextDouble() * 0.3,
          color: color,
          rotation: _random.nextDouble() * math.pi,
          spin: _random.nextDouble() * 6 - 3,
        ),
      );
    }
  }

  void update(double dt) {
    if (dt <= 0 || _particles.isEmpty) return;
    final List<CompanionEffectParticle> next = <CompanionEffectParticle>[];
    for (final CompanionEffectParticle particle in _particles) {
      final CompanionEffectParticle moved = particle.advance(dt);
      if (moved.age < moved.life) next.add(moved);
    }
    _particles
      ..clear()
      ..addAll(next);
    _bump();
  }

  void clear() {
    if (_particles.isEmpty) return;
    _particles.clear();
    _bump();
  }

  void _add(CompanionEffectParticle particle) {
    _spawned++;
    if (_particles.length >= maxParticles) {
      _particles.removeAt(0);
    }
    _particles.add(particle);
    _bump();
  }
}

/// Draws the particles above the sprite. The painter is intentionally tiny and
/// shares the overlay's single ticker; no animation controller is created.
class CompanionEffectsPainter extends CustomPainter {
  const CompanionEffectsPainter({
    required this.particles,
    required this.version,
  });

  final List<CompanionEffectParticle> particles;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    for (final CompanionEffectParticle particle in particles) {
      final double fade =
          ((1 - particle.progress) * 1.6).clamp(0.0, 1.0).toDouble();
      if (fade <= 0.01) continue;
      final Color color = particle.color.withValues(alpha: fade);
      final Paint paint = Paint()
        ..color = color
        ..isAntiAlias = true
        ..style = PaintingStyle.fill;
      canvas.save();
      canvas.translate(particle.position.dx, particle.position.dy);
      canvas.rotate(particle.rotation);
      switch (particle.kind) {
        case CompanionEffectKind.heart:
        case CompanionEffectKind.confetti:
          canvas.drawPath(_heart(Offset.zero, 7 * particle.size), paint);
        case CompanionEffectKind.sparkle:
          canvas.drawPath(_sparkle(Offset.zero, 6 * particle.size), paint);
        case CompanionEffectKind.star:
          canvas.drawPath(_star(Offset.zero, 6.5 * particle.size), paint);
        case CompanionEffectKind.sweat:
          canvas.drawPath(_sweat(Offset.zero, 7 * particle.size), paint);
        case CompanionEffectKind.note:
          _paintNote(canvas, paint, 7 * particle.size);
        case CompanionEffectKind.zzz:
          _paintZ(canvas, paint, 7 * particle.size);
        case CompanionEffectKind.blush:
          paint.color = color.withValues(alpha: fade * 0.45);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: 7 * particle.size,
              height: 3.2 * particle.size,
            ),
            paint,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CompanionEffectsPainter oldDelegate) =>
      oldDelegate.version != version;
}

Path _heart(Offset center, double size) {
  final double x = center.dx;
  final double y = center.dy;
  return Path()
    ..moveTo(x, y + size * 0.62)
    ..cubicTo(
      x - size * 1.4,
      y - size * 0.5,
      x - size * 0.68,
      y - size * 1.26,
      x,
      y - size * 0.5,
    )
    ..cubicTo(
      x + size * 0.68,
      y - size * 1.26,
      x + size * 1.4,
      y - size * 0.5,
      x,
      y + size * 0.62,
    )
    ..close();
}

Path _sparkle(Offset center, double size) {
  final double x = center.dx;
  final double y = center.dy;
  final double short = size * 0.26;
  return Path()
    ..moveTo(x, y - size)
    ..lineTo(x + short, y - short)
    ..lineTo(x + size, y)
    ..lineTo(x + short, y + short)
    ..lineTo(x, y + size)
    ..lineTo(x - short, y + short)
    ..lineTo(x - size, y)
    ..lineTo(x - short, y - short)
    ..close();
}

Path _star(Offset center, double radius) {
  final Path path = Path();
  for (int point = 0; point < 10; point++) {
    final double r = point.isEven ? radius : radius * 0.44;
    final double angle = -math.pi / 2 + point * math.pi / 5;
    final Offset p = center + Offset(math.cos(angle), math.sin(angle)) * r;
    if (point == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

Path _sweat(Offset center, double size) {
  final double x = center.dx;
  final double y = center.dy;
  return Path()
    ..moveTo(x, y - size)
    ..cubicTo(
      x + size * 0.7,
      y - size * 0.1,
      x + size * 0.6,
      y + size * 0.8,
      x,
      y + size * 0.8,
    )
    ..cubicTo(
      x - size * 0.6,
      y + size * 0.8,
      x - size * 0.7,
      y - size * 0.1,
      x,
      y - size,
    )
    ..close();
}

void _paintNote(Canvas canvas, Paint paint, double size) {
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(-size * 0.35, size * 0.55),
      width: size * 0.85,
      height: size * 0.62,
    ),
    paint,
  );
  final Paint stem = Paint()
    ..color = paint.color
    ..strokeWidth = math.max(1, size * 0.16)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(
    Offset(size * 0.05, size * 0.55),
    Offset(size * 0.05, -size * 0.75),
    stem,
  );
  final Path flag = Path()
    ..moveTo(size * 0.05, -size * 0.75)
    ..quadraticBezierTo(
      size * 0.8,
      -size * 0.55,
      size * 0.5,
      -size * 0.05,
    );
  canvas.drawPath(
    flag,
    Paint()
      ..color = paint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size * 0.14)
      ..strokeCap = StrokeCap.round,
  );
}

void _paintZ(Canvas canvas, Paint paint, double size) {
  final Paint line = Paint()
    ..color = paint.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, size * 0.16)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Path z = Path()
    ..moveTo(-size * 0.5, -size * 0.5)
    ..lineTo(size * 0.5, -size * 0.5)
    ..lineTo(-size * 0.5, size * 0.5)
    ..lineTo(size * 0.5, size * 0.5);
  canvas.drawPath(z, line);
}
