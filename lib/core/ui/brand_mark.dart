import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The user-provided MOVEXA X mark (CR-06).
///
/// `assets/branding/logo.png` is the supplied `icon3_art_1024.png`, trimmed and
/// scaled. It is used for the launch logo, the Home top-left mark and the
/// Who's watching header. If the asset is missing the original crescent
/// painter remains as an offline fallback.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 28,
    this.color = AppColors.textPrimary,
    this.slashColor = AppColors.brandSlash,
  });

  static const String asset = 'assets/branding/logo.png';

  final double size;
  final Color color;
  final Color slashColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (BuildContext context, Object error, StackTrace? _) {
          return CustomPaint(
            painter: _BrandMarkPainter(color: color, slashColor: slashColor),
          );
        },
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.color, required this.slashColor});

  final Color color;
  final Color slashColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path outer = Path()
      ..addOval(
          Rect.fromCircle(center: Offset(w * 0.47, h * 0.5), radius: w * 0.4));
    final Path cut = Path()
      ..addOval(
          Rect.fromCircle(center: Offset(w * 0.63, h * 0.4), radius: w * 0.36));
    final Path crescent = Path.combine(PathOperation.difference, outer, cut);

    canvas.drawPath(
      crescent,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    final Paint slash = Paint()
      ..color = slashColor
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.2, h * 0.78),
      Offset(w * 0.78, h * 0.2),
      slash,
    );

    canvas.drawCircle(
      Offset(w * 0.73, h * 0.68),
      w * 0.035,
      Paint()..color = color.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.slashColor != slashColor;
  }
}

/// A round glass button used by the Home top bar and the Profile header.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = AppSizes.homeTopBarAction,
    this.iconSize = 18,
    this.background = AppColors.glass,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.glassBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: iconSize, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
