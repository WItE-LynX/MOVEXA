import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../profiles/profile_picker_screen.dart';
import 'boot_error_screen.dart';
import 'onboarding_screen.dart';

/// S01 — splash and boot gate.
///
/// The hold is 1600 ms and the brand loader runs for 1100 ms `[KIT] 06 §7.2`.
/// The lockup is a marked placeholder until the brand kit exists (P2-D05).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.bootGate, this.hold});

  /// Optional boot gate for tests. The default gate only reads local settings.
  final Future<void> Function()? bootGate;

  /// Overrides the 1600 ms hold in tests. Production keeps the kit value.
  final Duration? hold;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.hold ?? AppDurations.splashHold, _runBootGate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _runBootGate() async {
    try {
      await widget.bootGate?.call();
      if (!mounted) return;
      final AppSettingsController settings = AppSettingsScope.of(context);
      final Widget next;
      if (!settings.onboardingComplete) {
        next = const OnboardingScreen();
      } else if (!settings.profileSelected) {
        next = const ProfilePickerScreen();
      } else {
        next = RootShell(key: RootShell.rootShellKey);
      }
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
    final bool reduceMotion = AppSettingsScope.of(context).reduceMotion;
    return PopScope(
      canPop: false,
      child: Scaffold(
        key: const ValueKey<String>('splash-screen'),
        backgroundColor: palette.bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: AppSizes.splashMark,
                    height: AppSizes.splashMark,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.sheet),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'M',
                      style: AppText.largeTitle.copyWith(
                        color: palette.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x6),
                  Text(
                    'MOVEXA',
                    style: AppText.largeTitle.copyWith(
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'Your Gateway to Endless Fantasies',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: palette.textSecondary),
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
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'Placeholder lockup · final brand art is pending',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
