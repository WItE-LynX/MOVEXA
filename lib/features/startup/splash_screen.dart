import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../profiles/profile_picker_screen.dart';
import 'boot_error_screen.dart';
import 'launch_mark.dart';

/// S01 - launch animation and boot gate (CR-15, CR-25, CR-37).
///
/// The first Flutter frame is black. The chosen CR-37 design then plays its own
/// animation: the X's two artwork halves arrive from opposite sides, fuse with
/// a pop, glow ring, shake, one haptic tick and sparks, hold as the exact
/// supplied mark, and zoom into the screen. The M assembles from three pieces;
/// the dragon draws a ring and fills through a rounded mask. Full runs in
/// 2.2-2.8 s; Short keeps the same order in 1.2-1.6 s; Off shows the static
/// mark for the kit hold.
///
/// Every cold start then shows Who's watching, even when a profile was selected
/// last time. The animation always runs to completion before the boot gate:
/// leaving and returning to the app pauses the clock and resumes the remaining
/// animation instead of skipping it. Reduce motion replaces the sequence with
/// a short fade of the final mark; the hold and route remain.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.bootGate,
    this.hold,
    this.onHaptic,
  });

  /// Optional boot gate for tests. The default gate only reads local settings.
  final Future<void> Function()? bootGate;

  /// Overrides the total launch duration in tests. Production uses the mode.
  final Duration? hold;

  /// Test hook for the single CR-25 haptic tick.
  final VoidCallback? onHaptic;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _routing = false;
  bool _started = false;
  bool _hapticFired = false;
  LaunchAnimationMode _mode = LaunchAnimationMode.full;
  AppFace _design = AppFace.x;
  bool _reduceMotion = false;
  Duration _total = AppDurations.launchFull;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: widget.hold ?? AppDurations.launchFull,
    );
    _controller.addListener(_onTick);
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _runBootGate();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final AppSettingsController settings = AppSettingsScope.of(context);
    _mode = settings.launchAnimationMode;
    _design = settings.appFace;
    _reduceMotion = settings.reduceMotion ||
        settings.animationStyle == AppAnimationStyle.off;
    _total = widget.hold ?? _durationFor(_mode, _reduceMotion);
    _controller.duration = _total;
    _controller.forward();
  }

  static Duration _durationFor(
    LaunchAnimationMode mode,
    bool reduceMotion,
  ) {
    if (reduceMotion) return AppDurations.launchStatic;
    switch (mode) {
      case LaunchAnimationMode.full:
        return AppDurations.launchFull;
      case LaunchAnimationMode.short:
        return AppDurations.launchShort;
      case LaunchAnimationMode.off:
        return AppDurations.launchStatic;
    }
  }

  void _onTick() {
    if (_mode == LaunchAnimationMode.off || _reduceMotion) return;
    // Fire once the impact begins rather than only when a sampled frame lands
    // inside the 104 ms window; a dropped frame must not swallow the tick.
    final double impactStart = LaunchSequence.boundariesFor(_mode)[3];
    if (!_hapticFired && _controller.value >= impactStart) {
      _fireHaptic();
    }
  }

  void _fireHaptic() {
    if (_hapticFired) return;
    _hapticFired = true;
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (widget.onHaptic != null) {
      widget.onHaptic!.call();
      return;
    }
    if (settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller
      ..removeListener(_onTick)
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // Leaving the app must not swallow the launch animation. Stop the
        // clock where it is so the resume continues from the same frame.
        if (_controller.isAnimating) _controller.stop();
      case AppLifecycleState.resumed:
        // Resume the remaining stretch of the same sequence. forward() keeps
        // the current value and scales the duration to what is left, so the
        // animation still completes in full before the boot gate runs.
        if (!_routing && !_controller.isCompleted) _controller.forward();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _runBootGate() async {
    if (_routing) return;
    _routing = true;
    try {
      await widget.bootGate?.call();
      if (!mounted) return;
      final AppSettingsController settings = AppSettingsScope.of(context);
      final Duration transition =
          settings.motionDisabled ? Duration.zero : AppDurations.fast;
      // CR-15/CR-16: every cold start goes through Who's watching, even when
      // a profile was selected in a previous process.
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          settings: const RouteSettings(name: 's37'),
          transitionDuration: transition,
          pageBuilder: (BuildContext context, Animation<double> animation,
                  Animation<double> secondaryAnimation) =>
              const ProfilePickerScreen(),
          transitionsBuilder: (BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const BootErrorScreen()),
      );
    }
  }

  double _reducedOpacity(double t) {
    if (t < 0.18) return (t / 0.18).clamp(0.0, 1.0);
    if (t > 0.82) return ((1 - t) / 0.18).clamp(0.0, 1.0);
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        key: const ValueKey<String>('splash-screen'),
        backgroundColor: palette.bg,
        body: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            final double t = _controller.value;
            final LaunchPhase phase = _reduceMotion
                ? LaunchPhase.reducedMotion
                : _mode == LaunchAnimationMode.off
                    ? LaunchPhase.staticMark
                    : LaunchSequence.phaseAt(t, _mode);
            final Widget mark;
            if (_reduceMotion) {
              mark = Opacity(
                opacity: _reducedOpacity(t),
                child: LaunchMark(
                  key: const ValueKey<String>('splash-logo'),
                  design: _design,
                  progress: 1,
                  mode: LaunchAnimationMode.off,
                  size: AppSizes.splashMark,
                ),
              );
            } else if (_mode == LaunchAnimationMode.off) {
              mark = LaunchMark(
                key: const ValueKey<String>('splash-logo'),
                design: _design,
                progress: 1,
                mode: LaunchAnimationMode.off,
                size: AppSizes.splashMark,
              );
            } else {
              mark = LaunchMark(
                key: const ValueKey<String>('splash-logo'),
                design: _design,
                progress: t,
                mode: _mode,
                size: AppSizes.splashMark,
              );
            }
            return KeyedSubtree(
              key: ValueKey<String>('launch-phase-${phase.name}'),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ColoredBox(color: palette.bg),
                  Center(child: mark),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
