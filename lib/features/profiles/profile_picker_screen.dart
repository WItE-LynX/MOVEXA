import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/brand_mark.dart';

/// S37 — Who’s watching, styled after the Phase 2.2 reference language.
///
/// One local profile exists. Kids Mode, adding a second profile and profile
/// management are informational gates until accounts arrive in Phase 6
/// (P2-D18). Settings remains reachable from the gear in the header.
class ProfilePickerScreen extends StatelessWidget {
  const ProfilePickerScreen({super.key, this.isTab = false});

  final bool isTab;

  static const double _avatar = 88;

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
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Artwork(
              artIndex: 5,
              seed: 'MOVEXA',
              dim: 0.70,
              glyphSize: 300,
              glyphOpacity: 0.05,
              glyphAlignment: Alignment.topRight,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.18),
                    Colors.black.withValues(alpha: 0.72),
                    Colors.black,
                  ],
                  stops: const <double>[0, 0.55, 1],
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
                      const BrandMark(size: 22),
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
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageInset,
                      AppSpacing.x7,
                      AppSpacing.pageInset,
                      AppSizes.shellBottomInset,
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(
                          'Who’s watching?',
                          textAlign: TextAlign.center,
                          style: AppText.largeTitle.copyWith(fontSize: 32),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Choose a profile to continue',
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 46),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _ProfileTile(
                              key: const ValueKey<String>('profile-you'),
                              name: 'You',
                              artIndex: 0,
                              icon: Icons.person_rounded,
                              selected: settings.profileSelected,
                              onTap: () => _enterApp(context),
                            ),
                            const SizedBox(width: 18),
                            _ProfileTile(
                              key: const ValueKey<String>('profile-kids'),
                              name: 'Kids Mode',
                              artIndex: 3,
                              icon: Icons.child_care_rounded,
                              onTap: () => _showGate(
                                context,
                                title: 'Kids Mode is a placeholder',
                                message:
                                    'Kids Mode is a mode on the local profile. '
                                    'Content restrictions and chat controls '
                                    'arrive with the content and account '
                                    'phases.',
                              ),
                            ),
                            const SizedBox(width: 18),
                            _AddTile(
                              key: const ValueKey<String>('profile-add'),
                              size: _avatar,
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
                        const SizedBox(height: 36),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('profile-manage'),
                          onPressed: () => _showGate(
                            context,
                            title: 'Profile management is a later phase',
                            message:
                                'Profile editing, avatar choices and account '
                                'ownership are part of the account phase. The '
                                'local profile never leaves this device.',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.06),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.20),
                            ),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                            ),
                            textStyle: AppText.button.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          icon: const Icon(
                            Icons.manage_accounts_outlined,
                            size: 18,
                          ),
                          label: const Text('Manage profiles'),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Profiles and viewing activity stay on this device. '
                          'Sign-in and Premium arrive in later phases.',
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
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

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.name,
    required this.artIndex,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String name;
  final int artIndex;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: ProfilePickerScreen._avatar,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: ProfilePickerScreen._avatar,
                height: ProfilePickerScreen._avatar,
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
                      Artwork(
                        artIndex: artIndex,
                        seed: name,
                        glyphSize: 44,
                        glyphOpacity: 0.08,
                        glyphAlignment: Alignment.bottomRight,
                      ),
                      Center(
                        child: Icon(
                          icon,
                          size: 42,
                          color: Colors.white.withValues(alpha: 0.94),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.rowTitle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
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
        borderRadius: BorderRadius.circular(18),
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
                  size: 34,
                  color: Colors.white.withValues(alpha: 0.86),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Add profile',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.rowTitle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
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
