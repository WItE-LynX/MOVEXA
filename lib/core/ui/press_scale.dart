import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/app_settings.dart';
import '../theme/app_theme.dart';

/// Small press-scale wrapper for buttons and tiles.
///
/// It listens to raw pointer events so the child keeps its own tap handling.
/// Decorative motion is skipped when the user reduces motion or turns the
/// animation style off, and the haptic tick follows the Appearance toggle.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scale = 0.97,
    this.haptic = false,
  });

  final Widget child;
  final double scale;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.press,
    reverseDuration: AppDurations.press,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1,
    end: widget.scale,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeOutBack,
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings != null && settings.motionDisabled) return;
    _controller.forward();
    if (widget.haptic) AppHaptics.selection(context);
  }

  void _up(PointerEvent event) {
    if (_controller.value > 0) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

/// Haptics that respect the Appearance toggle. No permission is needed and
/// nothing leaves the device.
class AppHaptics {
  AppHaptics._();

  static void selection(BuildContext context) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings != null && !settings.hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }

  static void light(BuildContext context) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings != null && !settings.hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }
}
