import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';

/// CR-25 launch phases. The sequence is pure so tests can assert the order
/// without pumping a frame.
enum LaunchPhase {
  handoff,
  arrival,
  fuse,
  impact,
  hold,
  zoom,
  staticMark,
  reducedMotion,
}

/// Timing for the launch animation.
///
/// Full: black hand-off beat, arrival, fuse, impact, hold, zoom.
/// Short: the same order in a shorter envelope.
/// Off: a static mark for the kit hold.
class LaunchSequence {
  LaunchSequence._();

  static const List<double> fullBoundaries = <double>[
    0,
    0.025,
    0.34,
    0.40,
    0.448,
    0.62,
    1,
  ];

  static const List<double> shortBoundaries = <double>[
    0,
    0.02,
    0.27,
    0.32,
    0.40,
    0.60,
    1,
  ];

  static List<double> boundariesFor(LaunchAnimationMode mode) {
    return mode == LaunchAnimationMode.short ? shortBoundaries : fullBoundaries;
  }

  static LaunchPhase phaseAt(
    double t,
    LaunchAnimationMode mode, {
    bool reduceMotion = false,
  }) {
    if (reduceMotion) return LaunchPhase.reducedMotion;
    if (mode == LaunchAnimationMode.off) return LaunchPhase.staticMark;
    final List<double> b = boundariesFor(mode);
    final double value = t.clamp(0.0, 1.0);
    if (value < b[1]) return LaunchPhase.handoff;
    if (value < b[2]) return LaunchPhase.arrival;
    if (value < b[3]) return LaunchPhase.fuse;
    if (value < b[4]) return LaunchPhase.impact;
    if (value < b[5]) return LaunchPhase.hold;
    return LaunchPhase.zoom;
  }

  /// 0 at the start of arrival, 1 when the parts meet.
  static double arrivalAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    return ((t - b[1]) / (b[2] - b[1])).clamp(0.0, 1.0);
  }

  /// Sustained arrival curve for the moving artwork.
  ///
  /// The old `easeOutBack` covered ~70% of the travel in the first fifth of
  /// the window and then crawled, so the launch looked like a blink. An
  /// ease-in-out curve keeps the halves/pieces visibly travelling across the
  /// whole arrival window and still lands with zero velocity.
  static double arrivalEaseAt(double t, LaunchAnimationMode mode) {
    return Curves.easeInOutSine.transform(arrivalAt(t, mode));
  }

  /// True once the parts have met and the complete mark is on screen.
  static bool formedAt(double t, LaunchAnimationMode mode) {
    return t >= boundariesFor(mode)[2];
  }

  /// 1.0 -> 1.08 -> 1.0 around the fuse, then the zoom scale.
  static double scaleAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[2] || t >= b[5]) {
      if (t < b[5]) return 1;
      final double zoom = ((t - b[5]) / (b[6] - b[5])).clamp(0.0, 1.0);
      // Ease-in quadratic grows the mark early enough to read as a zoom while
      // the fade still has opacity left, instead of only scaling an invisible
      // mark in the last frames.
      return 1 + Curves.easeInQuad.transform(zoom) * 1.5;
    }
    if (t < b[3]) {
      final double p = ((t - b[2]) / (b[3] - b[2])).clamp(0.0, 1.0);
      return 1 + 0.08 * Curves.easeOut.transform(p);
    }
    final double p = ((t - b[3]) / (b[4] - b[3])).clamp(0.0, 1.0);
    return 1.08 - 0.08 * Curves.easeInOut.transform(p);
  }

  /// 0 outside the impact window; a 2.5 dp horizontal shake inside it.
  static double shakeAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[3] || t >= b[4]) return 0;
    final double p = (t - b[3]) / (b[4] - b[3]);
    return math.sin(p * math.pi * 6) * 2.5 * (1 - p);
  }

  /// Glow/ring pulse is strongest at the fuse and impact, and is gone before
  /// the hold so the formed mark stands alone.
  static double glowAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[2] || t >= b[4]) return 0;
    if (t < b[3]) {
      return Curves.easeOut.transform(
        ((t - b[2]) / (b[3] - b[2])).clamp(0.0, 1.0),
      );
    }
    return 1 - ((t - b[3]) / (b[4] - b[3])).clamp(0.0, 1.0);
  }

  /// Sparks only exist inside the impact window.
  static double sparkAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[3] || t >= b[4]) return 0;
    return ((t - b[3]) / (b[4] - b[3])).clamp(0.0, 1.0);
  }

  /// Final mark opacity for the zoom-out; also used by the preview.
  ///
  /// Stays fully opaque through the first fifth of the zoom so the growth is
  /// visible, then fades linearly and reaches zero exactly at the end of the
  /// sequence (no invisible dead tail).
  static double zoomOpacityAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[5]) return 1;
    final double zoom = ((t - b[5]) / (b[6] - b[5])).clamp(0.0, 1.0);
    if (zoom <= 0.2) return 1;
    return (1 - ((zoom - 0.2) / 0.8)).clamp(0.0, 1.0);
  }
}

/// The chosen design's launch animation.
///
/// The X is split into its two diagonal artwork halves: one arrives from the
/// right, the other from the left, they fuse over the exact supplied mark, and
/// only the mark is left before the zoom. The M assembles from three vertical
/// pieces. The dragon draws a ring and fills through a growing rounded mask.
/// No design reuses another design's motion.
class LaunchMark extends StatelessWidget {
  const LaunchMark({
    super.key,
    required this.design,
    required this.progress,
    required this.mode,
    this.size = AppSizes.splashMark,
  });

  final AppFace design;
  final double progress;
  final LaunchAnimationMode mode;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (mode == LaunchAnimationMode.off) {
      return _StaticMark(design: design, size: size);
    }
    final double t = progress.clamp(0.0, 1.0);
    final double scale = LaunchSequence.scaleAt(t, mode);
    final double shake = LaunchSequence.shakeAt(t, mode);
    final double glow = LaunchSequence.glowAt(t, mode);
    final double sparks = LaunchSequence.sparkAt(t, mode);
    final bool formed = LaunchSequence.formedAt(t, mode);

    Widget mark;
    switch (design) {
      case AppFace.x:
        mark = _XLaunch(
          progress: t,
          mode: mode,
          size: size,
          formed: formed,
        );
      case AppFace.m:
        mark = _MLaunch(
          progress: t,
          mode: mode,
          size: size,
          formed: formed,
        );
      case AppFace.dragon:
        mark = _DragonLaunch(
          progress: t,
          mode: mode,
          size: size,
          formed: formed,
        );
    }

    return Transform.translate(
      offset: Offset(shake, 0),
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: LaunchSequence.zoomOpacityAt(t, mode),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (glow > 0)
                  IgnorePointer(
                    child: CustomPaint(
                      size: Size.square(size * 1.35),
                      painter: _ImpactRingPainter(
                        progress: glow,
                        color: design.impactColor,
                      ),
                    ),
                  ),
                mark,
                if (sparks > 0)
                  IgnorePointer(
                    child: CustomPaint(
                      size: Size.square(size),
                      painter: _SparkPainter(
                        progress: sparks,
                        color: design.impactColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StaticMark extends StatelessWidget {
  const _StaticMark({required this.design, required this.size});

  final AppFace design;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: _Artwork(design: design, size: size, keyPrefix: 'static'),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({
    required this.design,
    required this.size,
    required this.keyPrefix,
  });

  final AppFace design;
  final double size;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      design.launchAsset,
      key: ValueKey<String>('launch-$keyPrefix-full'),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (BuildContext context, Object error, StackTrace? _) {
        return SizedBox(width: size, height: size);
      },
    );
  }
}

/// X: the two supplied diagonal strokes. The white top-left-to-bottom-right
/// stroke arrives from the right; the red/white bottom-left-to-top-right
/// stroke arrives from the left. Together they are the complete artwork.
class _XLaunch extends StatelessWidget {
  const _XLaunch({
    required this.progress,
    required this.mode,
    required this.size,
    required this.formed,
  });

  final double progress;
  final LaunchAnimationMode mode;
  final double size;
  final bool formed;

  @override
  Widget build(BuildContext context) {
    if (formed) {
      return _Artwork(design: AppFace.x, size: size, keyPrefix: 'x');
    }
    final double arrival = LaunchSequence.arrivalEaseAt(progress, mode);
    final double travel = MediaQuery.sizeOf(context).width * 1.05;
    final double distance = travel * (1 - arrival);
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Transform.translate(
          offset: Offset(distance, 0),
          child: _StrokeArt(
            key: const ValueKey<String>('launch-x-half-right'),
            asset: 'assets/icons/launch/x_stroke_tlbr.png',
            size: size,
          ),
        ),
        Transform.translate(
          offset: Offset(-distance, 0),
          child: _StrokeArt(
            key: const ValueKey<String>('launch-x-half-left'),
            asset: 'assets/icons/launch/x_stroke_bltr.png',
            size: size,
          ),
        ),
      ],
    );
  }
}

class _StrokeArt extends StatelessWidget {
  const _StrokeArt({
    super.key,
    required this.asset,
    required this.size,
  });

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (BuildContext context, Object error, StackTrace? _) {
        return SizedBox(width: size, height: size);
      },
    );
  }
}

/// M: three vertical pieces slide together, then the complete icon pops.
class _MLaunch extends StatelessWidget {
  const _MLaunch({
    required this.progress,
    required this.mode,
    required this.size,
    required this.formed,
  });

  final double progress;
  final LaunchAnimationMode mode;
  final double size;
  final bool formed;

  @override
  Widget build(BuildContext context) {
    if (formed) {
      return _Artwork(design: AppFace.m, size: size, keyPrefix: 'm');
    }
    final double eased = LaunchSequence.arrivalEaseAt(progress, mode);
    final double screen = MediaQuery.sizeOf(context).width;
    final double side = screen * (1 - eased);
    final double drop = size * 1.4 * (1 - eased);

    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Transform.translate(
          offset: Offset(-side, 0),
          child: Transform.rotate(
            angle: -0.12 * (1 - eased),
            child: _MThird(
              key: const ValueKey<String>('launch-m-panel-left'),
              size: size,
              alignment: Alignment.centerLeft,
            ),
          ),
        ),
        Transform.translate(
          offset: Offset(0, -drop),
          child: _MThird(
            key: const ValueKey<String>('launch-m-panel-center'),
            size: size,
            alignment: Alignment.center,
          ),
        ),
        Transform.translate(
          offset: Offset(side, 0),
          child: Transform.rotate(
            angle: 0.12 * (1 - eased),
            child: _MThird(
              key: const ValueKey<String>('launch-m-panel-right'),
              size: size,
              alignment: Alignment.centerRight,
            ),
          ),
        ),
      ],
    );
  }
}

class _MThird extends StatelessWidget {
  const _MThird({
    super.key,
    required this.size,
    required this.alignment,
  });

  final double size;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipper: _ThirdClipper(alignment: alignment),
      child: Image.asset(
        AppFace.m.launchAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (BuildContext context, Object error, StackTrace? _) {
          return SizedBox(width: size, height: size);
        },
      ),
    );
  }
}

class _ThirdClipper extends CustomClipper<Rect> {
  const _ThirdClipper({required this.alignment});

  final Alignment alignment;

  @override
  Rect getClip(Size size) {
    final double third = size.width / 3;
    final double left = switch (alignment) {
      Alignment.centerLeft => 0,
      Alignment.centerRight => third * 2,
      _ => third,
    };
    return Rect.fromLTWH(left, 0, third, size.height);
  }

  @override
  bool shouldReclip(covariant _ThirdClipper oldClipper) {
    return oldClipper.alignment != alignment;
  }
}

/// Dragon: a ring draws itself and the artwork fills through a growing
/// rounded mask, then the complete icon pops at the impact.
class _DragonLaunch extends StatelessWidget {
  const _DragonLaunch({
    required this.progress,
    required this.mode,
    required this.size,
    required this.formed,
  });

  final double progress;
  final LaunchAnimationMode mode;
  final double size;
  final bool formed;

  @override
  Widget build(BuildContext context) {
    if (formed) {
      return _Artwork(design: AppFace.dragon, size: size, keyPrefix: 'dragon');
    }
    final double eased = LaunchSequence.arrivalEaseAt(progress, mode);
    final double reveal = size * (0.18 + 0.82 * eased);
    final double radius = (1 - eased) * reveal / 2;

    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        CustomPaint(
          key: const ValueKey<String>('launch-dragon-ring'),
          size: Size.square(size * 0.94),
          painter: _DrawRingPainter(
            progress: eased,
            color: AppFace.dragon.impactColor,
          ),
        ),
        Transform.rotate(
          angle: -0.18 * (1 - eased),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: SizedBox(
              width: reveal,
              height: reveal,
              child: Image.asset(
                AppFace.dragon.launchAsset,
                key: const ValueKey<String>('launch-dragon-art'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder:
                    (BuildContext context, Object error, StackTrace? _) {
                  return SizedBox(width: reveal, height: reveal);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ImpactRingPainter extends CustomPainter {
  const _ImpactRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double t = progress.clamp(0.0, 1.0);
    final double radius = size.shortestSide * (0.22 + 0.20 * t);
    final Paint glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8 * (1 - t) + 1
      ..color = color.withValues(alpha: 0.30 * (1 - t))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * (1 - t) + 0.6
      ..color = color.withValues(alpha: 0.85 * (1 - t));
    canvas.drawCircle(center, radius, glow);
    canvas.drawCircle(center, radius, ring);
  }

  @override
  bool shouldRepaint(covariant _ImpactRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _DrawRingPainter extends CustomPainter {
  const _DrawRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = size.shortestSide * 0.47;
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.16);
    canvas.drawCircle(center, radius, track);
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.9);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _DrawRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double t = progress.clamp(0.0, 1.0);
    for (int i = 0; i < 9; i++) {
      final double angle = (math.pi * 2 / 9) * i + 0.35;
      final double distance = size.shortestSide * (0.08 + 0.34 * t);
      final Offset point = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      final double dot = (2.4 * (1 - t)) + 0.7;
      final Paint paint = Paint()
        ..color = (i.isEven ? color : Colors.white)
            .withValues(alpha: (1 - t).clamp(0.0, 1.0));
      canvas.drawCircle(point, dot, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
