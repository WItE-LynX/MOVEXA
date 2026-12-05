import 'package:flutter/material.dart';

import '../settings/app_settings.dart';
import '../theme/app_theme.dart';

/// CR-63(a): one calm fade-through transition for every routed screen.
///
/// It is short, cheap (opacity + a 3 % slide), and skipped when the user turns
/// on reduced motion or the platform disables animations. Bottom sheets and
/// dialogs keep their own transitions.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool systemReduced =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (systemReduced || (settings?.motionDisabled ?? false)) return child;
    final Animation<double> eased = animation.drive(
      CurveTween(curve: AppCurves.page),
    );
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(eased),
        child: child,
      ),
    );
  }
}
