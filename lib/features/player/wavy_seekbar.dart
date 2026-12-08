import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// The ribbon seekbar behind the "Wavy" seek bar style.
///
/// Three offset sine ribbons replace the flat Slider track. The played part is
/// clipped in the accent colour and a soft dot marks the position. This is a
/// clean-room MOVEXA drawing, not Zangetsu's painter.
class WavySeekBar extends StatelessWidget {
  const WavySeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final double total = duration.inMilliseconds.toDouble();
    final double progress =
        total <= 0 ? 0 : (position.inMilliseconds / total).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        void seekTo(double dx) {
          if (total <= 0 || constraints.maxWidth <= 0) return;
          final double ratio = (dx / constraints.maxWidth).clamp(0.0, 1.0);
          onSeek(Duration(milliseconds: (total * ratio).round()));
        }

        return Semantics(
          slider: true,
          value: '${(progress * 100).round()}%',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails details) =>
                seekTo(details.localPosition.dx),
            onHorizontalDragStart: (DragStartDetails details) =>
                seekTo(details.localPosition.dx),
            onHorizontalDragUpdate: (DragUpdateDetails details) =>
                seekTo(details.localPosition.dx),
            child: SizedBox(
              height: 42,
              child: CustomPaint(
                painter: _WavySeekPainter(progress: progress),
                size: Size.infinite,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WavySeekPainter extends CustomPainter {
  const _WavySeekPainter({required this.progress});

  final double progress;

  Path _ribbon(Size size, int index) {
    final double middle = size.height / 2;
    final double amplitude = 2.6 + index * 1.2;
    final double phase = index * 2.1;
    final double offset = (index - 1) * 7.0;
    final Path path = Path();
    for (double x = 0; x <= size.width; x += 2) {
      final double wave =
          math.sin((x / math.max(size.width, 1)) * math.pi * 4 + phase);
      final double y = middle + offset + wave * amplitude;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final double middle = size.height / 2;
    for (int index = 0; index < 3; index++) {
      final Path path = _ribbon(size, index);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.20),
      );
      if (progress <= 0) continue;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(0, 0, size.width * progress, size.height),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..color = AppColors.accent.withValues(alpha: 0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = AppColors.accent,
      );
      canvas.restore();
    }
    final double thumbX = size.width * progress;
    canvas.drawCircle(
      Offset(thumbX, middle),
      7,
      Paint()..color = AppColors.accent.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(thumbX, middle),
      3.4,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _WavySeekPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
