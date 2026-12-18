import 'package:flutter/material.dart';

import '../settings/app_settings.dart';
import '../theme/app_theme.dart';

/// CR-32: the one page shell every standard screen uses.
///
/// It owns the safe area, the back button, the title/actions row and the
/// optional collapsing large title, so screens cannot drift into ad-hoc
/// headers. Immersive surfaces (readers, the trailer, launch/onboarding) keep
/// their own full-bleed chrome and are listed as exceptions in
/// `docs/DESIGN_AUDIT.md`.
class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.titleWidget,
    this.titleSpacing,
    this.actions,
    this.leading,
    this.bottomBar,
    this.floatingActionButton,
    this.largeTitle = false,
    this.padded = false,
    this.animateEntrance = true,
    this.backgroundColor,
    this.bodyKey,
  });

  final String title;
  final Widget body;
  final String? subtitle;
  final Widget? titleWidget;
  final double? titleSpacing;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottomBar;
  final Widget? floatingActionButton;

  /// Sliver large title for index pages that benefit from it. The body must
  /// be a scrollable (ListView/GridView/CustomScrollView).
  final bool largeTitle;

  /// Adds the standard page inset around a non-scrolling body.
  final bool padded;

  final bool animateEntrance;
  final Color? backgroundColor;
  final Key? bodyKey;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool canPop = Navigator.of(context).canPop();
    final Widget? resolvedLeading = leading ??
        (canPop
            ? IconButton(
                key: const ValueKey<String>('app-page-back'),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null);

    final Widget content = animateEntrance
        ? _PageEntrance(
            reduceMotion: settings?.motionDisabled ?? false,
            scale: settings?.motionScale ?? 1,
            child: body,
          )
        : body;

    if (largeTitle) {
      return Scaffold(
        backgroundColor: backgroundColor ?? palette.bg,
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          top: false,
          child: NestedScrollView(
            headerSliverBuilder: (BuildContext context, bool innerScrolled) {
              return <Widget>[
                SliverAppBar.large(
                  pinned: true,
                  backgroundColor: palette.bg,
                  surfaceTintColor: AppColors.transparent,
                  leading: resolvedLeading,
                  title: Text(title),
                  actions: actions,
                  bottom: bottomBar,
                ),
              ];
            },
            body: bodyKey == null
                ? content
                : KeyedSubtree(key: bodyKey, child: content),
          ),
        ),
      );
    }

    final Widget pageBody = padded
        ? Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x2,
              AppSpacing.pageInset,
              AppSpacing.x8,
            ),
            child: content,
          )
        : content;

    return Scaffold(
      backgroundColor: backgroundColor ?? palette.bg,
      floatingActionButton: floatingActionButton,
      appBar: AppBar(
        leading: resolvedLeading,
        automaticallyImplyLeading: false,
        titleSpacing: titleSpacing,
        toolbarHeight: subtitle == null ? AppSizes.appBarHeight : 72,
        title: titleWidget ??
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
              ],
            ),
        actions: actions,
        bottom: bottomBar,
      ),
      body: SafeArea(
        top: false,
        child: bodyKey == null
            ? pageBody
            : KeyedSubtree(key: bodyKey, child: pageBody),
      ),
    );
  }
}

/// One-shot page entrance: 6 dp rise and a fade. Off/Subtle/Performance scale
/// the duration; reduce motion skips it entirely. The transform is cheap and
/// stops after a single 240 ms pass.
class _PageEntrance extends StatelessWidget {
  const _PageEntrance({
    required this.reduceMotion,
    required this.scale,
    required this.child,
  });

  final bool reduceMotion;
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion || scale == 0) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(
          milliseconds: (AppDurations.normal.inMilliseconds * scale).round()),
      curve: AppCurves.standard,
      child: child,
      builder: (BuildContext context, double value, Widget? child) {
        return RepaintBoundary(
          child: Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 6),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// CR-32: shared section heading used by rails and page sections.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.centerTitle = false,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  /// Centres the heading across the row while keeping See All at the trailing
  /// edge. Used by the two Original drama rails.
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget? action = actionLabel != null && onAction != null
        ? TextButton(
            key: actionKey,
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: palette.accent,
              minimumSize: const Size(44, 30),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel!, style: AppText.seeAll),
          )
        : null;
    final Widget heading = Column(
      crossAxisAlignment:
          centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: centerTitle ? TextAlign.center : TextAlign.start,
          style: AppText.railTitle,
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: centerTitle ? TextAlign.center : TextAlign.start,
              style: AppText.caption.copyWith(
                color: palette.textTertiary,
              ),
            ),
          ),
      ],
    );
    if (centerTitle) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          0,
          AppSpacing.x4,
          0,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Center(child: heading),
            if (action != null)
              Align(alignment: Alignment.centerRight, child: action),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.x4,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(child: heading),
          if (action != null) action,
        ],
      ),
    );
  }
}

/// CR-32: one pull-to-refresh treatment. The accent spinner and surface
/// background follow the theme; the gesture itself is the platform default so
/// accessibility and scroll physics are unchanged.
class AppRefreshIndicator extends StatelessWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return RefreshIndicator(
      color: palette.accent,
      backgroundColor: palette.surface,
      displacement: 32,
      edgeOffset: 4,
      onRefresh: onRefresh,
      child: child,
    );
  }
}
