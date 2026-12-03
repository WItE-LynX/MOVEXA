import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/navigation/root_shell.dart';
import '../../core/settings/app_settings.dart';
import '../../core/share/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/brand_mark.dart';
import '../../core/ui/press_scale.dart';
import 'profile_dance.dart';
import 'profile_picker_screen.dart';
import 'profile_stats.dart';

/// S38 — Profile tab (CR-17).
///
/// A visual profile dashboard: cover banner, username pill, three-dot glass
/// menu, identity block and three live local stats. Settings lives in the
/// three-dot menu (D-TOK-43); the pill opens Who's watching (CR-16); the avatar
/// and name open Edit profile (S90).
class ProfileHomeScreen extends StatefulWidget {
  const ProfileHomeScreen({super.key});

  @override
  State<ProfileHomeScreen> createState() => _ProfileHomeScreenState();
}

class _ProfileHomeScreenState extends State<ProfileHomeScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);
  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _entrance = AnimationController(
      vsync: this,
      duration: AppDurations.profileEntrance,
    )..forward();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _scrollOffset.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }

  Future<void> _openWhoIsWatching() async {
    AppHaptics.selection(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfilePickerScreen(returnToProfile: true),
      ),
    );
  }

  void _openEditor() {
    AppHaptics.selection(context);
    AppNavigator.push(context, AppRoute.s90EditProfile);
  }

  Future<void> _share() async {
    AppHaptics.selection(context);
    final bool shared = await ShareService.shareText(AppStrings.sharePayload);
    if (shared || !mounted) return;
    await Clipboard.setData(
      const ClipboardData(text: AppStrings.sharePayload),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share text copied to the clipboard.')),
    );
  }

  void _openMyList() {
    AppHaptics.selection(context);
    final RootShellState? shell = RootShell.rootShellKey.currentState;
    if (shell != null) {
      shell.select(AppRoute.s06MyList);
      return;
    }
    AppNavigator.push(context, AppRoute.s06MyList);
  }

  Future<void> _openMenu() async {
    AppHaptics.selection(context);
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final double menuBlur = 16 * (settings.performanceModeOn ? 0 : 1);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.scrim,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          top: false,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
            child: Builder(
              builder: (BuildContext context) {
                Widget sheet = Material(
                  color: AppColors.glassStrong,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(height: 1, color: AppColors.glassBorder),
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
                            message: 'TV pairing is part of a later phase. '
                                'Nothing is sent from this device.',
                            confirmLabel: 'OK',
                            cancelLabel: 'Close',
                          );
                        },
                      ),
                      ListTile(
                        key: const ValueKey<String>('profile-menu-premium'),
                        leading: const Icon(Icons.workspace_premium_outlined),
                        title: const Text('Tokens & Premium'),
                        subtitle: const Text('DEV-only simulated states'),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          AppNavigator.push(context, AppRoute.s74Tokens);
                        },
                      ),
                      const SizedBox(height: AppSpacing.x4),
                    ],
                  ),
                );
                if (menuBlur > 0) {
                  sheet = BackdropFilter(
                    filter:
                        ImageFilter.blur(sigmaX: menuBlur, sigmaY: menuBlur),
                    child: sheet,
                  );
                }
                return sheet;
              },
            ),
          ),
        );
      },
    );
  }

  Widget _stagger(Widget child, double begin) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final Animation<double> progress =
        settings.motionDisabled || settings.performanceModeOn
            ? const AlwaysStoppedAnimation<double>(1)
            : _entrance;
    final Animation<double> curved = CurvedAnimation(
      parent: progress,
      curve: Interval(begin, 1, curve: AppCurves.standard),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final ProfileStats stats = ProfileStats.of(settings);
    final Size screen = MediaQuery.sizeOf(context);
    final double bannerHeight = screen.height * 0.44;
    final double avatarSize = AppSizes.profileHeaderAvatar;
    // CR-31/CR-53: lift the identity block above the banner fade. The banner
    // keeps its height, picture and fade; the stack simply ends earlier and
    // the avatar, name, bio and stats ride up together.
    final double lift = screen.height *
        (AppSizes.profileTabLiftFraction + AppSizes.profileTabExtraLiftFraction);
    final bool reduceMotion =
        settings.motionDisabled || settings.performanceModeOn;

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
              height: bannerHeight + avatarSize * 0.55 - lift,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    left: 0,
                    top: -24,
                    right: 0,
                    height: bannerHeight + 24,
                    child: _stagger(
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _scrollOffset,
                          builder: (BuildContext context, Widget? child) {
                            final double offset = reduceMotion
                                ? 0
                                : (_scrollOffset.value * 0.08).clamp(0, 24);
                            return ClipRect(
                              child: Transform.translate(
                                offset: Offset(0, offset),
                                child: child,
                              ),
                            );
                          },
                          child: _ProfileBanner(
                            key: const ValueKey<String>('profile-banner'),
                            height: bannerHeight + 24,
                            coverPath: settings.profileCoverPath,
                          ),
                        ),
                      ),
                      0,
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
                    top: bannerHeight - avatarSize * 0.55 - lift,
                    child: GestureDetector(
                      key: const ValueKey<String>('profile-avatar'),
                      onTap: _openEditor,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          _ProfileAvatar(
                            size: avatarSize,
                            initials: settings.profileInitials,
                            path: settings.profileAvatarPath,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              key: const ValueKey<String>(
                                'profile-avatar-edit-badge',
                              ),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.accent,
                                border: Border.all(
                                  color: palette.bg,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 13,
                                color: palette.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _stagger(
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
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: GestureDetector(
                            key: const ValueKey<String>('profile-name'),
                            onTap: _openEditor,
                            child: Text(
                              settings.profileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.largeTitle,
                            ),
                          ),
                        ),
                        if (settings.profileKidsMode) ...<Widget>[
                          const SizedBox(width: AppSpacing.x2),
                          const _KidsBadge(),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    GestureDetector(
                      onTap: _openEditor,
                      child: Text(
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
                    ),
                  ],
                ),
              ),
              0.15,
            ),
            const SizedBox(height: AppSpacing.x5),
            _stagger(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageInset,
                ),
                child: _ProfileStats(
                  stats: stats,
                  reduceMotion: reduceMotion,
                  onTap: _openMyList,
                ),
              ),
              0.30,
            ),
            const SizedBox(height: AppSpacing.x3),
            _stagger(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageInset,
                ),
                child: Column(
                  children: <Widget>[
                    if (settings.profileDanceEnabled) ...<Widget>[
                      ProfileDance(
                        reduceMotion: reduceMotion,
                        width: (screen.width - AppSpacing.pageInset * 2)
                            .clamp(200.0, 260.0),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                    ],
                    _ShareLine(onTap: _share),
                  ],
                ),
              ),
              0.45,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareLine extends StatelessWidget {
  const _ShareLine({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      children: <Widget>[
        Text(
          AppStrings.shareLine,
          key: const ValueKey<String>('profile-share-line'),
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: AppSpacing.x2),
        ActionChip(
          key: const ValueKey<String>('profile-share'),
          avatar: Icon(
            Icons.ios_share_rounded,
            size: 16,
            color: palette.accent,
          ),
          label: const Text('Share MOVEXA'),
          onPressed: onTap,
        ),
      ],
    );
  }
}

class _ProfileBanner extends StatelessWidget {
  const _ProfileBanner({
    super.key,
    required this.height,
    required this.coverPath,
  });

  final double height;
  final String? coverPath;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int coverDecodeWidth = (MediaQuery.sizeOf(context).width *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(320, 1440)
        .toInt();
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (coverPath == null)
            const _MistyBackdrop()
          else
            Image.file(
              File(coverPath!),
              fit: BoxFit.cover,
              cacheWidth: coverDecodeWidth,
              alignment: Alignment.center,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stack) =>
                      const _MistyBackdrop(),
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
                stops: const <double>[0, 0.76, 0.90, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MistyBackdrop extends StatelessWidget {
  const _MistyBackdrop();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                AppColors.profileMistTop,
                AppColors.profileMistMid,
                AppColors.profileMistBottom,
              ],
            ),
          ),
        ),
        Positioned(
          left: -60,
          top: 70,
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
          top: 18,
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
    required this.path,
  });

  final double size;
  final String initials;
  final String? path;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.accent,
            AppColors.accent,
            AppColors.profileRingHighlight,
          ],
        ),
      ),
      child: ClipOval(
        child: Container(
          color: AppColors.profileAvatarPlaceholder,
          alignment: Alignment.center,
          child: path == null
              ? Text(
                  initials,
                  style: AppText.largeTitle.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Image.file(
                  File(path!),
                  width: size,
                  height: size,
                  cacheWidth: (size * 3).round().clamp(96, 512).toInt(),
                  fit: BoxFit.cover,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) =>
                          Text(
                    initials,
                    style: AppText.largeTitle.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
    required this.stats,
    required this.reduceMotion,
    required this.onTap,
  });

  final ProfileStats stats;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-myList'),
            count: stats.saved,
            label: 'My List',
            reduceMotion: reduceMotion,
            onTap: onTap,
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-inProgress'),
            count: stats.inProgress,
            label: 'In progress',
            reduceMotion: reduceMotion,
            onTap: onTap,
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: _StatCard(
            key: const ValueKey<String>('profile-stat-completed'),
            count: stats.completed,
            label: 'Completed',
            reduceMotion: reduceMotion,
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
    required this.reduceMotion,
    required this.onTap,
  });

  final int count;
  final String label;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: count.toDouble()),
                duration: reduceMotion ? Duration.zero : AppDurations.countUp,
                curve: AppCurves.standard,
                builder: (BuildContext context, double value, Widget? child) {
                  return Text('${value.round()}', style: AppText.statCount);
                },
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.statLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
