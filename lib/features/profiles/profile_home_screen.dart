import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/brand_mark.dart';
import 'profile_picker_screen.dart';

/// S38 — Profile tab (CR-17).
///
/// Phase 4.1 replaces the old picker-in-a-tab with a profile dashboard:
/// a cover banner, a username pill that opens Who's watching, a three-dot
/// glass menu for settings/TV/Premium, and live local stats.
///
/// M1 wires the routing shell. M2 adds the real cover, avatar, bio, editing
/// and live counts; the keys and structure are shared so the tests stay valid.
class ProfileHomeScreen extends StatefulWidget {
  const ProfileHomeScreen({super.key});

  @override
  State<ProfileHomeScreen> createState() => _ProfileHomeScreenState();
}

class _ProfileHomeScreenState extends State<ProfileHomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }

  Future<void> _openWhoIsWatching() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfilePickerScreen(returnToProfile: true),
      ),
    );
  }

  Future<void> _openMenu() async {
    final AppPalette palette = AppPalette.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: AppSpacing.x3),
              Container(
                width: 32,
                height: 3,
                decoration: BoxDecoration(
                  color: palette.textTertiary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.x2),
              ListTile(
                key: const ValueKey<String>('profile-menu-settings'),
                leading: const Icon(Icons.settings_outlined),
                title: const Text('App settings'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppNavigator.push(context, AppRoute.s40Settings);
                },
              ),
              ListTile(
                key: const ValueKey<String>('profile-menu-tv'),
                leading: const Icon(Icons.tv_outlined),
                title: const Text('TV pairing'),
                subtitle: const Text('Available in a later phase'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  showAppDialog(
                    context,
                    title: 'TV pairing',
                    message: 'TV pairing is part of a later phase. Nothing is '
                        'sent from this device.',
                    confirmLabel: 'OK',
                    cancelLabel: 'Close',
                  );
                },
              ),
              ListTile(
                key: const ValueKey<String>('profile-menu-premium'),
                leading: const Icon(Icons.workspace_premium_outlined),
                title: const Text('Premium subscription'),
                subtitle: const Text('Tokens and Premium, coming later'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  showAppDialog(
                    context,
                    title: 'Premium subscription',
                    message: 'Tokens and Premium, coming in a later phase. '
                        'There is no purchase or balance in this build.',
                    confirmLabel: 'OK',
                    cancelLabel: 'Close',
                  );
                },
              ),
              const SizedBox(height: AppSpacing.x4),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final Size screen = MediaQuery.sizeOf(context);
    final double bannerHeight = screen.height * 0.44;
    final double avatarSize = AppSizes.profileAvatarLarge;

    return Scaffold(
      key: const ValueKey<String>('profile-home-screen'),
      backgroundColor: palette.bg,
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: AppSizes.shellBottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: bannerHeight + avatarSize * 0.55,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    height: bannerHeight,
                    child: AnimatedBuilder(
                      animation: _scrollOffset,
                      builder: (BuildContext context, Widget? child) {
                        final double offset = settings.motionDisabled
                            ? 0
                            : _scrollOffset.value.clamp(0, bannerHeight) * 0.25;
                        return ClipRect(
                          child: Transform.translate(
                            offset: Offset(0, offset),
                            child: child,
                          ),
                        );
                      },
                      child: _ProfileBanner(
                        key: const ValueKey<String>('profile-banner'),
                        height: bannerHeight,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.x4,
                          AppSpacing.x2,
                          AppSpacing.x4,
                          0,
                        ),
                        child: Row(
                          children: <Widget>[
                            _UsernamePill(
                              name: settings.profileName,
                              onTap: _openWhoIsWatching,
                            ),
                            const Spacer(),
                            GlassIconButton(
                              key: const ValueKey<String>('profile-menu'),
                              icon: Icons.more_horiz_rounded,
                              tooltip: 'Profile menu',
                              size: 44,
                              iconSize: 22,
                              background: AppColors.glassStrong,
                              onTap: _openMenu,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.pageInset,
                    top: bannerHeight - avatarSize * 0.55,
                    child: _ProfileAvatar(
                      size: avatarSize,
                      initials: settings.profileInitials,
                      hasPicture: settings.profileAvatarPath != null,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x3,
                AppSpacing.pageInset,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    settings.profileName,
                    key: const ValueKey<String>('profile-name'),
                    style: AppText.largeTitle,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    settings.profileBio.isEmpty
                        ? 'Add a bio'
                        : settings.profileBio,
                    key: const ValueKey<String>('profile-bio'),
                    style: AppText.body.copyWith(
                      color: settings.profileBio.isEmpty
                          ? palette.textTertiary
                          : palette.textSecondary,
                    ),
                  ),
                  if (settings.profileKidsMode) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    const _KidsBadge(),
                  ],
                  const SizedBox(height: AppSpacing.x5),
                  _ProfileStats(
                    myList: 0,
                    inProgress: 0,
                    completed: 0,
                    onTap: () => AppNavigator.push(context, AppRoute.s06MyList),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBanner extends StatelessWidget {
  const _ProfileBanner({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color(0xFF2B3140),
                  Color(0xFF1B1E27),
                  Color(0xFF101116),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.transparent,
                  Colors.transparent,
                  palette.bg.withValues(alpha: 0.55),
                  palette.bg,
                ],
                stops: const <double>[0, 0.45, 0.76, 1],
              ),
            ),
          ),
          // A soft mist so the empty banner is not a flat slab.
          Positioned(
            left: -60,
            top: height * 0.18,
            child: Container(
              width: 240,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    Colors.white.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -40,
            top: height * 0.05,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    palette.accent.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsernamePill extends StatelessWidget {
  const _UsernamePill({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.10),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey<String>('profile-pill'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowLabel.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.size,
    required this.initials,
    required this.hasPicture,
  });

  final double size;
  final String initials;
  final bool hasPicture;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('profile-avatar'),
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.accent,
            AppColors.accent.withValues(alpha: 0.25),
            Colors.white.withValues(alpha: 0.18),
          ],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.profileAvatarPlaceholder,
        ),
        alignment: Alignment.center,
        child: hasPicture
            ? const Icon(
                Icons.person_rounded,
                size: 38,
                color: Colors.white,
              )
            : Text(
                initials,
                style: AppText.largeTitle.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class _KidsBadge extends StatelessWidget {
  const _KidsBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Text(
        'Kids Mode',
        style: AppText.caption.copyWith(color: Colors.white),
      ),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({
    required this.myList,
    required this.inProgress,
    required this.completed,
    required this.onTap,
  });

  final int myList;
  final int inProgress;
  final int completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-myList'),
            count: myList,
            label: 'My List',
            onTap: onTap,
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-inProgress'),
            count: inProgress,
            label: 'In progress',
            onTap: onTap,
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-completed'),
            count: completed,
            label: 'Completed',
            onTap: onTap,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final int count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      color: Colors.white.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: <Widget>[
              Text(
                '$count',
                style: AppText.title.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: palette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
