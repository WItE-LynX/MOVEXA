import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

class PairTvScreen extends StatelessWidget {
  const PairTvScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.supabase,
      title: 'Pair a TV',
      child: Builder(
        builder: (BuildContext context) {
          final AppPalette palette = AppPalette.of(context);
          return AppPageScaffold(
            title: 'Pair a TV',
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x4,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                const InfoBanner(
                  message: 'Supabase is configured. The TV pairing backend, '
                      'relay and QR flow are not part of Phase 1, so no '
                      'pairing session is created.',
                ),
                const SettingsSectionLabel('Phone'),
                SettingsCard(
                  children: const <Widget>[
                    SettingsTile(
                      icon: Icons.login_rounded,
                      title: 'Sign in to pair',
                      subtitle: 'A phone account is required before pairing',
                      trailing: StatusPill(
                        label: 'Later phase',
                        configured: false,
                      ),
                    ),
                    SettingsTile(
                      icon: Icons.qr_code_2_rounded,
                      title: 'Show pairing code',
                      subtitle: 'Code and QR appear after sign-in',
                      trailing: StatusPill(
                        label: 'Later phase',
                        configured: false,
                      ),
                    ),
                    SettingsTile(
                      icon: Icons.phonelink_lock_outlined,
                      title: 'Paired devices',
                      subtitle: 'No TV is paired',
                      trailing: StatusPill(
                        label: 'None',
                        configured: false,
                      ),
                    ),
                  ],
                ),
                const SettingsSectionLabel('How it will work'),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.x4),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: palette.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '1. Sign in on the phone.',
                        style: AppText.body.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Text(
                        '2. Open Pair a TV on the TV and enter the code.',
                        style: AppText.body.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Text(
                        '3. The TV receives the profile and optional tracker '
                        'choices over the pairing relay.',
                        style: AppText.body.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                Text(
                  'The microphone permission for TV voice search is not '
                  'requested in Phase 1.',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
