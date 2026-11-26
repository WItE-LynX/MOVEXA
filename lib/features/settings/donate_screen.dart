import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class DonateScreen extends StatelessWidget {
  const DonateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Donate')),
      body: SafeArea(
        child: ListView(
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
                    'Donations are not available in this build',
                    textAlign: TextAlign.center,
                    style: AppText.title,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'MOVEXA does not bundle a donation URL. The previous '
                    'product identity’s links are deliberately excluded, and '
                    'no placeholder request is made.',
                    textAlign: TextAlign.center,
                    style: AppText.body,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            const InfoBanner(
              message: 'A new donation destination must be supplied before any '
                  'button is shown. This route stays reachable so the profile '
                  'menu link does not dead-end.',
            ),
            const SettingsSectionLabel('Planned'),
            SettingsCard(
              children: const <Widget>[
                SettingsTile(
                  icon: Icons.link_off_rounded,
                  title: 'Donation link',
                  subtitle: 'No public URL is bundled',
                  trailing: StatusPill(
                    label: 'Not configured',
                    configured: false,
                  ),
                ),
                SettingsTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Supporter perks',
                  subtitle: 'No perk or purchase flow exists',
                  trailing: StatusPill(
                    label: 'Not configured',
                    configured: false,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
