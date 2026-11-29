import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/brand_mark.dart';
import 'rotating_background.dart';

/// S37 — Who's watching (CR-02, CR-14, CR-16).
///
/// The top half is the user's rotating picture set fading into pure black.
/// One guest profile "You" and an Add tile sit under the title, with a gated
/// Log in button directly below. Kids Mode is gone from this screen; it is a
/// profile setting in Edit profile (S90).
///
/// [returnToProfile] is true when the screen is pushed from the Profile tab's
/// username pill. Selecting then pops back to that tab and keeps the profile
/// active. At cold start the flag is false: selecting replaces the launch
/// route with the shell, and there is no back arrow.
class ProfilePickerScreen extends StatelessWidget {
  const ProfilePickerScreen({
    super.key,
    this.returnToProfile = false,
  });

  final bool returnToProfile;

  Future<void> _enterApp(BuildContext context) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    settings.selectProfile();
    if (returnToProfile) {
      Navigator.of(context).pop();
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
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Size screen = MediaQuery.sizeOf(context);
    final double pictureHeight = screen.height * 0.58;

    return Scaffold(
      key: const ValueKey<String>('profile-picker-screen'),
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: pictureHeight,
            child: RotatingProfileBackground(
              enabled: settings.rotatingBackground,
              kenBurns: settings.kenBurnsActive,
              reduceMotion:
                  settings.motionDisabled || settings.performanceModeOn,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              key: ValueKey<String>('profile-background-fade'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    Colors.transparent,
                    AppColors.bg,
                    AppColors.bg,
                  ],
                  stops: <double>[0, 0.34, 0.58, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 18, 0),
                  child: Row(
                    children: <Widget>[
                      if (returnToProfile) ...<Widget>[
                        GlassIconButton(
                          key: const ValueKey<String>('profile-back'),
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          size: 40,
                          iconSize: 20,
                          background: AppColors.glassStrong,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                      ],
                      const BrandMark(size: 24),
                      const SizedBox(width: 10),
                      Text(
                        'MOVEXA',
                        style: AppText.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3.4,
                        ),
                      ),
                      const Spacer(),
                      GlassIconButton(
                        key: const ValueKey<String>('profile-settings'),
                        icon: Icons.settings_outlined,
                        tooltip: 'Settings',
                        size: 40,
                        iconSize: 20,
                        background: AppColors.glassStrong,
                        onTap: () => AppNavigator.push(
                          context,
                          AppRoute.s40Settings,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey<String>('profile-picker-scroll'),
                    padding: EdgeInsets.only(top: screen.height * 0.32),
                    child: Column(
                      children: <Widget>[
                        Text(
                          'Who’s watching?',
                          textAlign: TextAlign.center,
                          style: AppText.largeTitle.copyWith(
                            fontSize: AppSizes.profileTitleSize,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSizes.profileTitleGap),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _ProfileTile(
                              key: const ValueKey<String>('profile-you'),
                              name: 'You',
                              icon: Icons.person_rounded,
                              size: AppSizes.profileAvatarLarge,
                              selected: settings.profileSelected,
                              onTap: () => _enterApp(context),
                            ),
                            const SizedBox(width: AppSpacing.x8),
                            _AddTile(
                              key: const ValueKey<String>('profile-add'),
                              size: AppSizes.profileAvatarLarge,
                              onTap: () => _showGate(
                                context,
                                title: 'Profile limit reached',
                                message:
                                    'Free accounts have one profile. A second '
                                    'profile is part of the later Premium '
                                    'entitlement.',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x6),
                        _LoginButton(
                          onTap: () => _showGate(
                            context,
                            title: 'Not configured',
                            message:
                                'Sign-in is part of the account phase. You can '
                                'keep using the local guest profile without '
                                'logging in.',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x6),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    0,
                    AppSpacing.pageInset,
                    AppSpacing.x5,
                  ),
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('profile-manage'),
                    onPressed: () => _showGate(
                      context,
                      title: 'Profile management is a later phase',
                      message: 'Profile editing, avatar choices and account '
                          'ownership are part of the account phase. The local '
                          'profile never leaves this device.',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.06),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(
                        0,
                        AppSizes.profilePillHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.profilePillPadding,
                      ),
                      textStyle: AppText.button.copyWith(
                        fontSize: AppSizes.profilePillFont,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    icon: const Icon(
                      Icons.manage_accounts_outlined,
                      size: 18,
                    ),
                    label: const Text('Manage profiles'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.x3),
                  child: Text(
                    'Profiles and viewing activity stay on this device.',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log in. Not configured.',
      child: OutlinedButton(
        key: const ValueKey<String>('profile-login'),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
          shape: const StadiumBorder(),
          minimumSize: const Size(168, AppSizes.profilePillHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x6),
          textStyle: AppText.button.copyWith(
            fontSize: AppSizes.profilePillFont,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: const Text('Log in'),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.name,
    required this.icon,
    required this.size,
    required this.onTap,
    this.selected = false,
  });

  final String name;
  final IconData icon;
  final double size;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.profileTileRadius),
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? AppColors.accent
                        : Colors.white.withValues(alpha: 0.16),
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      const ColoredBox(
                          color: AppColors.profileAvatarPlaceholder),
                      Center(
                        child: Icon(
                          icon,
                          size: AppSizes.profileAvatarIcon,
                          color: Colors.white.withValues(alpha: 0.94),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.profileLabelGap),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.rowTitle.copyWith(
                  fontSize: AppSizes.profileLabelSize,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    super.key,
    required this.size,
    required this.onTap,
  });

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.profileTileRadius),
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: AppSizes.profileAddIcon,
                  color: Colors.white.withValues(alpha: 0.86),
                ),
              ),
              const SizedBox(height: AppSizes.profileLabelGap),
              Text(
                'Add',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.rowTitle.copyWith(
                  fontSize: AppSizes.profileLabelSize,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
