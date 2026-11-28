import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';
import '../profiles/profile_picker_screen.dart';
import 'boot_error_screen.dart';

/// S01 — launch animation and boot gate (CR-01, CR-06).
///
/// The supplied X mark zooms into itself over the 1600 ms kit splash hold,
/// then routes to Who's watching (or Home for a returning profile). Reduced
/// motion swaps the zoom for a plain fade. A warm resume never replays it.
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
      // CR-01: do not replay the launch animation on a warm resume.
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
      final Widget next = settings.profileSelected
          ? RootShell(key: RootShell.rootShellKey)
          : const ProfilePickerScreen();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => next),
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
            // [DERIVED] The kit has no ease-in curve. `easeInCubic` makes the
            // mark accelerate into the screen; the 1600 ms duration is the kit
            // splash hold.
            final double zoom = animate
                ? Curves.easeInCubic.transform(
                    const Interval(0.10, 0.92).transform(t),
                  )
                : 0;
            final double logoOpacity = animate
                ? (1 - const Interval(0.42, 0.92).transform(t)).clamp(0, 1)
                : (1 - const Interval(0.55, 1).transform(t)).clamp(0, 1);
            final double lockupOpacity =
                (1 - const Interval(0, 0.42).transform(t)).clamp(0, 1);
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(color: palette.bg),
                Center(
                  child: Transform.scale(
                    scale: 1 + zoom * 1.9,
                    child: Opacity(
                      opacity: logoOpacity,
                      child: BrandMark(
                        key: const ValueKey<String>('splash-logo'),
                        size: AppSizes.splashMark,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: MediaQuery.sizeOf(context).height * 0.20,
                  child: Opacity(
                    opacity: lockupOpacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'MOVEXA',
                          textAlign: TextAlign.center,
                          style: AppText.largeTitle.copyWith(
                            letterSpacing: 6,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Text(
                          'Your Gateway to Endless Fantasies',
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x7),
                        SizedBox(
                          width: AppSizes.splashLoaderWidth,
                          child: TweenAnimationBuilder<double>(
                            key: const ValueKey<String>('splash-loader'),
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: reduceMotion
                                ? Duration.zero
                                : AppDurations.brandLoader,
                            builder: (BuildContext context, double value, _) {
                              return LinearProgressIndicator(
                                value: value,
                                minHeight: AppSizes.splashLoaderHeight,
                                backgroundColor: palette.surface2,
                                color: palette.accent,
                              );
                            },
                          ),
                        ),
                      ],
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
