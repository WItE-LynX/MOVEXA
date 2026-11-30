import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';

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

/// Timing for the two-stroke launch animation.
///
/// Full: hand-off, arrival, fuse pop, impact, hold, zoom.
/// Short: the same order in a shorter envelope.
/// Off: a static mark for the kit hold.
class LaunchSequence {
  LaunchSequence._();

  static const List<double> fullBoundaries = <double>[
    0,
    0.08,
    0.32,
    0.40,
    0.44,
    0.70,
    1,
  ];

  static const List<double> shortBoundaries = <double>[
    0,
    0.05,
    0.28,
    0.36,
    0.40,
    0.62,
    1,
  ];

  static List<double> boundariesFor(LaunchAnimationMode mode) {
    return mode == LaunchAnimationMode.short
        ? shortBoundaries
        : fullBoundaries;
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

  /// 0 at the start of arrival, 1 when both halves meet.
  static double arrivalAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    return ((t - b[1]) / (b[2] - b[1])).clamp(0.0, 1.0);
  }

  /// 1.0 -> 1.08 -> 1.0 around the fuse, then the zoom scale.
  static double scaleAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[2] || t >= b[5]) {
      if (t < b[5]) return 1;
      final double zoom = ((t - b[5]) / (b[6] - b[5])).clamp(0.0, 1.0);
      return 1 + Curves.easeInCubic.transform(zoom) * 1.2;
    }
    final double mid = (b[2] + b[3]) / 2;
    if (t < mid) {
      return 1 + 0.08 * ((t - b[2]) / (mid - b[2])).clamp(0.0, 1.0);
    }
    return 1.08 - 0.08 * ((t - mid) / (b[3] - mid)).clamp(0.0, 1.0);
  }

  /// 0 outside the impact window; a 2.5 dp horizontal shake inside it.
  static double shakeAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[3] || t >= b[4]) return 0;
    final double p = (t - b[3]) / (b[4] - b[3]);
    return math.sin(p * math.pi * 6) * 2.5 * (1 - p);
  }

  /// Glow is strongest at the fuse and fades through the hold.
  static double glowAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[2] || t >= b[5]) return 0;
    if (t < b[4]) {
      return ((t - b[2]) / (b[4] - b[2])).clamp(0.0, 1.0);
    }
    return (1 - (t - b[4]) / (b[5] - b[4]) * 0.7).clamp(0.0, 1.0);
  }

  /// Final X opacity. The hand-off mark fades as the halves arrive.
  static double handoffOpacityAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[1]) return 1;
    if (t >= b[2]) return 0;
    return 1 - ((t - b[1]) / (b[2] - b[1])).clamp(0.0, 1.0);
  }

  static double arrivalOpacityAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[1]) return 0;
    if (t >= b[2]) return 1;
    return ((t - b[1]) / ((b[2] - b[1]) * 0.55)).clamp(0.0, 1.0);
  }

  static double zoomOpacityAt(double t, LaunchAnimationMode mode) {
    final List<double> b = boundariesFor(mode);
    if (t < b[5]) return 1;
    return (1 - ((t - b[5]) / (b[6] - b[5]) * 1.1)).clamp(0.0, 1.0);
  }
}

/// The split X mark. Two clipped halves of the supplied logo arrive from
/// opposite sides and meet in the centre; the hand-off logo fades underneath.
class SplitLaunchMark extends StatelessWidget {
  const SplitLaunchMark({
    super.key,
    required this.progress,
    required this.mode,
    this.size = AppSizes.splashMark,
    this.glow = 0,
    this.shake = 0,
  });

  final double progress;
  final LaunchAnimationMode mode;
  final double size;
  final double glow;
  final double shake;

  @override
  Widget build(BuildContext context) {
    final double arrival =
        Curves.easeOutBack.transform(LaunchSequence.arrivalAt(progress, mode));
    final double handoff =
        LaunchSequence.handoffOpacityAt(progress, mode);
    final double arrivalOpacity =
        LaunchSequence.arrivalOpacityAt(progress, mode);
    final double scale = LaunchSequence.scaleAt(progress, mode);
    final double zoomOpacity =
        LaunchSequence.zoomOpacityAt(progress, mode);
    final double travel = size * 0.92 * (1 - arrival.clamp(0.0, 1.0));

    return Transform.translate(
      offset: Offset(shake, 0),
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: zoomOpacity,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (glow > 0)
                  IgnorePointer(
                    child: Container(
                      width: size * 0.82,
                      height: size * 0.82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: AppColors.accent.withValues(
                              alpha: 0.42 * glow,
                            ),
                            blurRadius: 34,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (handoff > 0)
                  Opacity(
                    opacity: handoff,
                    child: BrandMark(
                      key: const ValueKey<String>('splash-handoff-logo'),
                      size: size,
                    ),
                  ),
                _HalfMark(
                  key: const ValueKey<String>('splash-arrival-left'),
                  size: size,
                  left: true,
                  opacity: arrivalOpacity,
                  offset: -travel,
                ),
                _HalfMark(
                  key: const ValueKey<String>('splash-arrival-right'),
                  size: size,
                  left: false,
                  opacity: arrivalOpacity,
                  offset: travel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HalfMark extends StatelessWidget {
  const _HalfMark({
    super.key,
    required this.size,
    required this.left,
    required this.opacity,
    required this.offset,
  });

  final double size;
  final bool left;
  final double opacity;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(offset, 0),
      child: Opacity(
        opacity: opacity,
        child: ClipRect(
          child: Align(
            alignment: left ? Alignment.centerLeft : Alignment.centerRight,
            widthFactor: 0.5,
            child: Image.asset(
              BrandMark.asset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (BuildContext context, Object error, StackTrace? _) {
                return SizedBox(width: size, height: size);
              },
            ),
          ),
        ),
      ),
    );
  }
}
