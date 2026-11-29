import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';
import '../profiles/profile_picker_screen.dart';
import 'boot_error_screen.dart';

/// S01 — launch animation and boot gate (CR-15).
///
/// The Android 12+ system splash shows the X mark on black. The first Flutter
/// frame continues with the same mark at the same size and zooms it into
/// itself over the 1600 ms kit splash hold. Every cold start then shows
/// Who's watching, even when a profile was selected last time. Only a warm
/// resume inside the same process skips the launch surfaces.
///
/// Reduce motion replaces the zoom with a short fade. The existing launch
/// animation toggle can also turn the zoom off; the hold and route remain.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.bootGate, this.hold});

  /// Optional boot gate for tests. The default gate only reads local settings.
  final Future<void> Function()? bootGate;

  /// Overrides the 1600 ms hold in tests. Production keeps the kit value.
  final Duration? hold;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  Timer? _timer;
  bool _routing = false;
  bool _warmResumed = false;

  Duration get _hold => widget.hold ?? AppDurations.launchZoom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(vsync: this, duration: _hold);
    _controller.forward();
    _timer = Timer(_hold, _runBootGate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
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

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool reduceMotion = settings.reduceMotion;
    final bool animate = settings.launchAnimation && !reduceMotion;

    return PopScope(
      canPop: false,
      child: Scaffold(
        key: const ValueKey<String>('splash-screen'),
        backgroundColor: palette.bg,
        body: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            final double t = _controller.value;
            // [DERIVED] No kit curve exists for “zoom into itself”. easeInCubic
            // makes the mark accelerate into the screen over the 1600 ms hold.
            final double zoom = animate
                ? Curves.easeInCubic.transform(
                    const Interval(0.05, 0.95).transform(t),
                  )
                : 0;
            final double logoOpacity = animate
                ? (1 - const Interval(0.72, 1).transform(t)).clamp(0, 1)
                : reduceMotion
                    ? const Interval(0, 0.18).transform(t).clamp(0, 1)
                    : 1;
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(color: palette.bg),
                Center(
                  child: Transform.scale(
                    scale: 1 + zoom * 1.1,
                    child: Opacity(
                      opacity: logoOpacity,
                      child: BrandMark(
                        key: const ValueKey<String>('splash-logo'),
                        size: AppSizes.splashMark,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
