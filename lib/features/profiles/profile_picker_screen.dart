import 'package:flutter/material.dart';

import '../../core/navigation/app_route.dart';
import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';

/// S37 — local-profile shell for Phase 2.
///
/// One local profile exists. Kids Mode, PIN unlock, managing profiles and
/// adding a second profile are gates until accounts arrive in Phase 6
/// (P2-D18).
class ProfilePickerScreen extends StatelessWidget {
  const ProfilePickerScreen({super.key, this.isTab = false});

  final bool isTab;

  Future<void> _enterApp(BuildContext context) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    settings.selectProfile();
    if (isTab) {
      RootShell.rootShellKey.currentState?.select(AppRoute.s04Home);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => RootShell(key: RootShell.rootShellKey),
      ),
      (Route<dynamic> route) => false,
    );
  }

  Future<void> _showGate(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showAppDialog(
      context,
      title: title,
      message: message,
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      appBar: isTab ? AppBar(title: const Text('Profile')) : null,
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('profile-picker-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.x4,
            AppSpacing.pageInset,
            120,
          ),
          children: <Widget>[
            Text('Who’s watching?', style: AppText.largeTitle),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'A local profile stored on this device. No account, network or '
              'PIN is used in this build.',
              style: AppText.body,
            ),
            const SizedBox(height: AppSpacing.x6),
            _ProfileTile(
              key: const ValueKey<String>('profile-you'),
              name: 'You',
              subtitle: 'Local profile · Free plan · 1 of 1',
              icon: Icons.person_rounded,
              onTap: () => _enterApp(context),
            ),
            const SizedBox(height: AppSpacing.x4),
            _ProfileTile(
              key: const ValueKey<String>('profile-kids'),
              name: 'Kids Mode',
              subtitle: 'Single-tap entry · filters arrive later',
              icon: Icons.child_care_rounded,
              onTap: () => _showGate(
                context,
                title: 'Kids Mode is a placeholder',
                message:
                    'Kids Mode is a mode on the local profile. Content '
                    'restrictions and chat controls arrive with the content '
                    'and account phases.',
              ),
            ),
            const SizedBox(height: AppSpacing.x7),
            Text('MANAGE', style: AppText.overline),
            const SizedBox(height: AppSpacing.x3),
            Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: palette.divider),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: <Widget>[
                    _GateRow(
                      key: const ValueKey<String>('profile-manage'),
                      icon: Icons.manage_accounts_outlined,
                      title: 'Manage profiles',
                      subtitle: 'Editing and avatars arrive with accounts',
                      onTap: () => _showGate(
                        context,
                        title: 'Profile management is a later phase',
                        message:
                            'Profile editing, avatar choices and account '
                            'ownership are part of the account phase. The local '
                            'profile never leaves this device.',
                      ),
                    ),
                    Divider(height: 1, color: palette.divider),
                    _GateRow(
                      icon: Icons.lock_outline_rounded,
                      title: 'Locked profile',
                      subtitle: 'PIN unlock arrives with accounts',
                      onTap: () => _showGate(
                        context,
                        title: 'PIN unlock is not available',
                        message:
                            'Profile PINs are part of the account phase. The '
                            'local profile never leaves this device.',
                      ),
                    ),
                    Divider(height: 1, color: palette.divider),
                    _GateRow(
                      key: const ValueKey<String>('profile-add'),
                      icon: Icons.person_add_alt_1_rounded,
                      title: 'Add profile',
                      subtitle: 'Limit reached · 1 of 1 on the Free plan',
                      onTap: () => _showGate(
                        context,
                        title: 'Profile limit reached',
                        message:
                            'Free accounts have one profile. A second profile is '
                            'part of the later Premium entitlement.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x6),
            Text(
              'Profile management, account sign-in and Premium are built in '
              'later phases.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.profileTile),
          padding: const EdgeInsets.all(AppSpacing.x5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: AppSizes.profileAvatar,
                height: AppSizes.profileAvatar,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(
                    alpha: AppOpacity.accentSoft,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.4),
                  ),
                ),
                child: Icon(
                  icon,
                  size: AppSizes.settingsIconTile,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(name, style: AppText.title),
                    const SizedBox(height: AppSpacing.x1),
                    Text(subtitle, style: AppText.rowSubtitle),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GateRow extends StatelessWidget {
  const _GateRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ListTile(
      onTap: onTap,
      minVerticalPadding: AppSpacing.x3,
      leading: Icon(icon, color: palette.textSecondary),
      title: Text(title, style: AppText.rowTitle),
      subtitle: Text(subtitle, style: AppText.rowSubtitle),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: palette.textTertiary,
      ),
    );
  }
}
