import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

class DiscordSettingsScreen extends StatelessWidget {
  const DiscordSettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Sign out of Discord?',
      message: 'This turns off Rich Presence and clears the local Discord '
          'session. No network request is made in this build.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    AppSettingsScope.of(context).setDiscordPresence(false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Discord Rich Presence is off.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ServiceGate(
      service: ServiceKind.discord,
      title: 'Discord',
      child: Builder(
        builder: (BuildContext context) {
          final AppSettingsController settings = AppSettingsScope.of(context);
          final AppPalette palette = AppPalette.of(context);
          return AppPageScaffold(
            title: 'Discord',
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x4,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                const InfoBanner(
                  message: 'A Discord application id is configured. The '
                      'Discord SDK is not initialised in Phase 1, so presence '
                      'is never pushed and no account is contacted.',
                ),
                const SettingsSectionLabel('Rich Presence'),
                SettingsCard(
                  children: <Widget>[
                    SettingsSwitchTile(
                      icon: Icons.forum_outlined,
                      title: 'Show what I am watching',
                      subtitle:
                          'Share the current title and progress on Discord',
                      value: settings.discordPresence,
                      onChanged: settings.setDiscordPresence,
                    ),
                    SettingsTile(
                      icon: Icons.logout_rounded,
                      title: 'Sign out of Discord',
                      subtitle: 'Clears the local Discord session',
                      onTap: () => _signOut(context),
                    ),
                  ],
                ),
                const SettingsSectionLabel('Privacy'),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.x4),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: palette.divider),
                  ),
                  child: Text(
                    'Rich Presence is opt-in. When it ships, only the title, '
                    'episode and playback state are shared; watch history and '
                    'account details are never included.',
                    style: AppText.caption.copyWith(height: 1.4),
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
