import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Kinds drawn by the companion effect layer. The reference implementation
/// only needs the two reactions required by CR-47: hearts when the companion is
/// petted and sparkles on the jump.
enum CompanionEffectKind { heart, sparkle }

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
  });

  final CompanionEffectKind kind;
  final Offset position;
  final Offset velocity;
  final double age;
  final double life;
  final double size;
  final Color color;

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
    );
  }
}

/// Pure particle store so the overlay can keep one ticker and tests can verify
/// spawning, motion and expiry without pumping a widget.
class CompanionEffectSystem {
  CompanionEffectSystem({math.Random? random, this.maxParticles = 64})
      : _random = random ?? math.Random();

  final math.Random _random;
  final int maxParticles;
  final List<CompanionEffectParticle> _particles = <CompanionEffectParticle>[];
  int _version = 0;

  List<CompanionEffectParticle> get particles =>
      List<CompanionEffectParticle>.unmodifiable(_particles);

  int get version => _version;

  bool get isEmpty => _particles.isEmpty;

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
        ),
      );
    }
    _trim();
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
        ),
      );
    }
    _trim();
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
    _version++;
  }

  void clear() {
    if (_particles.isEmpty) return;
    _particles.clear();
    _version++;
  }

  void _add(CompanionEffectParticle particle) {
    _particles.add(particle);
    _version++;
  }

  void _trim() {
    if (_particles.length <= maxParticles) return;
    _particles.removeRange(0, _particles.length - maxParticles);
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
      switch (particle.kind) {
        case CompanionEffectKind.heart:
          canvas.drawPath(
            _heart(particle.position, 7 * particle.size),
            paint,
          );
        case CompanionEffectKind.sparkle:
          canvas.drawPath(
            _sparkle(particle.position, 6 * particle.size),
            paint,
          );
      }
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
