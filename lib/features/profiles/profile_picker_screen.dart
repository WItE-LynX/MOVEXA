import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/app_strings.dart';
import '../../core/auth/auth_service.dart';
import '../../core/content/content_type.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/brand_mark.dart';
import '../auth/login_screen.dart';
import 'edit_profile_screen.dart';
import 'rotating_background.dart';

/// S37 — Who's watching (CR-02, CR-14, CR-16).
///
/// The top half is the user's rotating picture set fading into pure black.
/// One guest profile "You" and an Add tile sit under the title, with a Log in
/// pill directly below. Kids Mode is gone from this screen; it is a profile
/// setting in Edit profile (S90).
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

  Future<void> _enterApp(BuildContext context, {String? profileId}) async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (profileId != null) {
      settings.selectProfileById(profileId);
    }
    settings.selectProfile();
    final String startup =
        settings.getPref<String>('app.startupType', 'Remember last');
    final ContentType? startupType = switch (startup) {
      'Movies & Series' => ContentType.movieTv,
      'Anime' => ContentType.anime,
      'Manga' => ContentType.manga,
      'Novels' => ContentType.novel,
      _ => null,
    };
    if (startupType != null && startupType != settings.contentType) {
      settings.setContentType(startupType);
    }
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

  void _notify(BuildContext context, String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _login(BuildContext context) async {
    final MovexaAuth auth = MovexaAuth.instance;
    final MovexaAccount? current = auth.account.value;
    if (current != null) {
      final bool signOut = await showAppDialog(
        context,
        title: current.displayName,
        message: '${current.email}\n\nSigned in. Signing out keeps the local '
            'profile on this device.',
        confirmLabel: 'Sign out',
        cancelLabel: 'Close',
        destructive: true,
      );
      if (signOut) {
        await auth.signOut();
        if (context.mounted) {
          _notify(context, 'Signed out. Local profile is still active.');
        }
      }
      return;
    }
    final MovexaAccount? account =
        await Navigator.of(context).push<MovexaAccount>(
      MaterialPageRoute<MovexaAccount>(
        settings: const RouteSettings(name: 's44aLogin'),
        builder: (_) => const LoginScreen(),
      ),
    );
    if (account != null && context.mounted) {
      _notify(context, 'Signed in as ${account.displayName}.');
    }
  }

  /// Guest mode allows only the single local profile. Adding or managing
  /// profiles requires an account, so guests sign in first and the intended
  /// action continues once an account is returned.
  Future<bool> _requireAccount(BuildContext context) async {
    if (MovexaAuth.instance.account.value != null) return true;
    final MovexaAccount? account =
        await Navigator.of(context).push<MovexaAccount>(
      MaterialPageRoute<MovexaAccount>(
        settings: const RouteSettings(name: 's44aLogin'),
        builder: (_) => const LoginScreen(),
      ),
    );
    if (account == null || !context.mounted) return false;
    _notify(context, 'Signed in as ${account.displayName}.');
    return true;
  }

  /// Guests sign in once before creating a profile. Once an account is
  /// signed in, every Add tap opens the profile editor directly — no repeated
  /// login or signup prompt.
  Future<void> _addProfile(BuildContext context) async {
    if (!await _requireAccount(context) || !context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's90AddProfile'),
        builder: (_) => const EditProfileScreen(creating: true),
      ),
    );
  }

  Future<void> _manageProfiles(BuildContext context) async {
    if (!await _requireAccount(context) || !context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's90EditProfile'),
        builder: (_) => const EditProfileScreen(),
      ),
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
              // Performance mode trims blur/shimmer, but the user asked for
              // visible background motion; only an explicit reduce-motion or
              // animation-off choice should freeze the picture.
              kenBurns: settings.kenBurns,
              reduceMotion: settings.motionDisabled,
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
                    padding: EdgeInsets.only(top: screen.height * 0.34),
                    child: Column(
                      children: <Widget>[
                        Text(
                          'Who’s watching?',
                          textAlign: TextAlign.center,
                          style: AppText.largeTitle.copyWith(
                            fontSize: AppSizes.profileTitleSize,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSizes.profileTitleGap),
                        Text(
                          AppStrings.tagline,
                          key: const ValueKey<String>('profile-tagline'),
                          textAlign: TextAlign.center,
                          style: AppText.tagline,
                        ),
                        const SizedBox(height: AppSpacing.x8),
                        Wrap(
                          key: const ValueKey<String>(
                            'profile-picker-profiles',
                          ),
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.start,
                          spacing: AppSizes.profileTileGap,
                          runSpacing: AppSpacing.x4,
                          children: <Widget>[
                            for (final LocalProfile profile
                                in settings.profiles) ...<Widget>[
                              _ProfileTile(
                                key: ValueKey<String>(
                                  'profile-${profile.id}',
                                ),
                                name: profile.name,
                                initials: AppSettingsController.initialsFor(
                                  profile.name,
                                ),
                                avatarPath: profile.avatarPath,
                                size: AppSizes.profileAvatarLarge,
                                selected: profile.id ==
                                    settings.activeLocalProfileId,
                                onTap: () => _enterApp(
                                  context,
                                  profileId: profile.id,
                                ),
                              ),
                            ],
                            _AddTile(
                              key: const ValueKey<String>('profile-add'),
                              size: AppSizes.profileAvatarLarge,
                              onTap: () => _addProfile(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x6),
                        _LoginButton(
                          onTap: () => _login(context),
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
                    onPressed: () => _manageProfiles(context),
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

class _LoginButton extends StatefulWidget {
  const _LoginButton({required this.onTap});

  final Future<void> Function() onTap;

  @override
  State<_LoginButton> createState() => _LoginButtonState();
}

class _LoginButtonState extends State<_LoginButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  Future<void> _handleTap() async {
    await widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MovexaAccount?>(
      valueListenable: MovexaAuth.instance.account,
      builder: (BuildContext context, MovexaAccount? account, _) {
        return _buildButton(context, account);
      },
    );
  }

  Widget _buildButton(BuildContext context, MovexaAccount? account) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool reduceMotion = settings.motionDisabled;
    final double sigma = 10 * settings.glassBlurScale;
    final bool signedIn = account != null;
    final bool available = MovexaAuth.instance.isAvailable;
    final String primary = signedIn ? 'Signed in' : 'Log in';
    final String secondary = signedIn
        ? account.displayName
        : available
            ? 'Google'
            : 'Guest';
    final String semantic = signedIn
        ? 'Signed in as ${account.displayName}. '
            '${account.email}. Tap to sign out.'
        : 'Log in.';

    final Widget content = Container(
      constraints: const BoxConstraints(
        minHeight: AppSizes.profilePillHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            signedIn ? Icons.verified_user_outlined : Icons.login_rounded,
            size: 18,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Text(
            primary,
            style: AppText.rowLabel.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: 14,
            color: Colors.white.withValues(alpha: 0.24),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 128),
            child: Text(
              secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.ratingLabel.copyWith(
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: signedIn ? 0.82 : 0.62),
              ),
            ),
          ),
        ],
      ),
    );

    final Widget glass = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: sigma > 0.5
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: ColoredBox(
                color: Colors.white.withValues(alpha: 0.08),
                child: content,
              ),
            )
          : ColoredBox(
              color: Colors.white.withValues(alpha: 0.08),
              child: content,
            ),
    );

    return Semantics(
      button: true,
      label: semantic,
      child: GestureDetector(
        key: const ValueKey<String>('profile-login'),
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: reduceMotion ? Duration.zero : AppDurations.press,
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.34),
                  Colors.white.withValues(alpha: 0.08),
                ],
              ),
            ),
            child: glass,
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.name,
    required this.initials,
    required this.avatarPath,
    required this.size,
    required this.onTap,
    this.selected = false,
  });

  final String name;
  final String initials;
  final String? avatarPath;
  final double size;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final File? avatar = avatarPath != null && File(avatarPath!).existsSync()
        ? File(avatarPath!)
        : null;
    final String label = initials.trim().isEmpty ? 'Y' : initials;
    final int decodeWidth = (size * 3).round().clamp(96, 512).toInt();
    final Widget fallback = Center(
      child: Text(
        label,
        maxLines: 1,
        style: AppText.rowTitle.copyWith(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.94),
        ),
      ),
    );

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
                  child: avatar != null
                      ? Image.file(
                          avatar,
                          width: size,
                          height: size,
                          cacheWidth: decodeWidth,
                          fit: BoxFit.cover,
                          errorBuilder: (
                            BuildContext context,
                            Object error,
                            StackTrace? stackTrace,
                          ) =>
                              fallback,
                        )
                      : ColoredBox(
                          color: AppColors.profileAvatarPlaceholder,
                          child: fallback,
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
