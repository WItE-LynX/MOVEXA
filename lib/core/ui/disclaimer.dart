import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'settings_widgets.dart';

/// Plain-language scope disclaimer shown during onboarding, on the About
/// screen and whenever the user adds a repository.
const String kMovexaDisclaimer =
    'MOVEXA is a tracking and management tool only. It does not host, provide, '
    'distribute, or maintain streaming content or extensions. Users add their '
    'own repositories and sources at their own risk and are responsible for '
    'them, not MOVEXA.';

class MovexaDisclaimer extends StatelessWidget {
  const MovexaDisclaimer({super.key, this.compact = false});

  /// Renders as an unframed inline note instead of a filled banner.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!compact) return const InfoBanner(message: kMovexaDisclaimer);
    final AppPalette palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.info_outline_rounded, size: 16, color: palette.textTertiary),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: Text(
            kMovexaDisclaimer,
            style: AppText.caption.copyWith(
              color: palette.textTertiary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
