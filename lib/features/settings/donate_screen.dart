import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';

class DonateScreen extends StatelessWidget {
  const DonateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      title: 'Donate',
      body: ListView(
        key: const ValueKey<String>('donate-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.x5),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
            ),
            child: Column(
              children: <Widget>[
                Icon(
                  Icons.volunteer_activism_outlined,
                  size: 44,
                  color: palette.accent,
                ),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'Support MOVEXA',
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'MOVEXA is free and open source. Donation options are not '
                  'set up yet — sharing the app with other anime and manga '
                  'fans helps a lot in the meantime.',
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
