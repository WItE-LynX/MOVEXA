import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';
import '../profiles/profile_picker_screen.dart';
import 'boot_error_screen.dart';
import 'launch_mark.dart';

/// S01 - launch animation and boot gate (CR-15, CR-25).
///
/// The Android 12+ system splash shows the X mark on black. The first Flutter
/// frame continues with the same mark, then splits it into the two supplied
/// strokes: "/" and "\" arrive from opposite sides, fuse with a small pop, glow,
/// shake and one haptic tick, hold, and zoom into the screen. Full runs in
/// 2.2-2.8 s; Short keeps the fuse and zoom in 1.2-1.6 s; Off shows the static
/// mark for the kit hold.
///
/// Every cold start then shows Who's watching, even when a profile was selected
/// last time. Only a warm resume inside the same process skips the launch
/// surfaces. Reduce motion replaces the sequence with a short fade of the final
/// X; the hold and route remain.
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
  Timer? _timer;
  bool _routing = false;
  bool _warmResumed = false;
  bool _started = false;
  bool _hapticFired = false;
  LaunchAnimationMode _mode = LaunchAnimationMode.full;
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final AppSettingsController settings = AppSettingsScope.of(context);
    _mode = settings.launchAnimationMode;
    _reduceMotion = settings.reduceMotion ||
        settings.animationStyle == AppAnimationStyle.off;
    _total = widget.hold ?? _durationFor(_mode, _reduceMotion);
    _controller.duration = _total;
    _controller.forward();
    _timer = Timer(_total, _runBootGate);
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
    _timer?.cancel();
    _controller
      ..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _warmResumed = true;
      return;
    }
    if (state == AppLifecycleState.resumed && _warmResumed && !_routing) {
      // A warm resume never replays the launch surfaces. The shell is already
      // below this route once the cold start has completed.
      _timer?.cancel();
      _controller.value = 1;
      _runBootGate();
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
                child: BrandMark(
                  key: const ValueKey<String>('splash-logo'),
                  size: AppSizes.splashMark,
                ),
              );
            } else if (_mode == LaunchAnimationMode.off) {
              mark = BrandMark(
                key: const ValueKey<String>('splash-logo'),
                size: AppSizes.splashMark,
              );
            } else {
              mark = SplitLaunchMark(
                key: const ValueKey<String>('splash-logo'),
                progress: t,
                mode: _mode,
                glow: LaunchSequence.glowAt(t, _mode),
                shake: LaunchSequence.shakeAt(t, _mode),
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
