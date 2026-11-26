import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class StreamingServicesScreen extends StatelessWidget {
  const StreamingServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Streaming services')),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(AppRadius.small),
                        ),
                        child: Icon(
                          Icons.live_tv_outlined,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: Text(
                          'Not available in this build',
                          style: AppText.title,
                        ),
                      ),
                      const StatusPill(
                        label: 'Not available',
                        configured: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text(
                    'Streaming-provider catalogues need a TMDB API key. No key '
                    'is bundled, so the region picker, provider list and Home '
                    'streaming row stay disabled.',
                    style: AppText.body,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'No provider logo is shown for a region without data, and '
                    'no TMDB request is made.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            const InfoBanner(
              message: 'When a TMDB key exists in the service configuration, '
                  'this screen will let you choose a region and the providers '
                  'whose catalogues appear in MOVEXA.',
            ),
            const SettingsSectionLabel('Planned settings'),
            SettingsCard(
              children: const <Widget>[
                SettingsTile(
                  icon: Icons.public_rounded,
                  title: 'Region',
                  subtitle: 'Country used for watch-provider data',
                  trailing: StatusPill(
                    label: 'Gated',
                    configured: false,
                  ),
                ),
                SettingsTile(
                  icon: Icons.checklist_rounded,
                  title: 'Providers',
                  subtitle: 'Choose which catalogues appear',
                  trailing: StatusPill(
                    label: 'Gated',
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
