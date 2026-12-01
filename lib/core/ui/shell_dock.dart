import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../navigation/app_route.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

/// The Phase 2.2 floating dock: a liquid-glass four-tab pill plus a separate
/// round section-switcher button. Used by the shell and the S43 preview.
///
/// CR-07: the pill slides into the hamburger and fades when the user scrolls
/// down past the Home hero. The hamburger itself never moves.
class ShellDock extends StatelessWidget {
  const ShellDock({
    super.key,
    required this.selectedId,
    required this.onSelect,
    required this.onMenu,
    this.showLabels = false,
    this.interactive = true,
    this.collapsed = false,
    this.reduceMotion = false,
    this.glassIntensity = 1,
    this.performanceMode = false,
    this.tokenBalance = 0,
  });

  final String selectedId;
  final ValueChanged<DockTabInfo> onSelect;
  final VoidCallback onMenu;
  final bool showLabels;
  final bool interactive;
  final bool collapsed;
  final bool reduceMotion;
  final double glassIntensity;

  /// CR-22: Performance mode On halves the backdrop blur on both surfaces.
  final bool performanceMode;

  /// Batch A2 CR-36: small balance badge on the Tokens tab. Zero hides it.
  final int tokenBalance;

  @override
  Widget build(BuildContext context) {
    final Duration duration =
        reduceMotion ? Duration.zero : AppDurations.normal;
    return SizedBox(
      height: AppSizes.dockHeight,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ClipRect(
              child: AnimatedSlide(
                offset: collapsed ? const Offset(1, 0) : Offset.zero,
                duration: duration,
                curve: AppCurves.drawer,
                child: AnimatedOpacity(
                  opacity: collapsed ? 0 : 1,
                  duration: duration,
                  curve: AppCurves.standard,
                  child: IgnorePointer(
                    ignoring: collapsed,
                    child: Semantics(
                      hidden: collapsed,
                      child: _DockPillGlass(
                        glassIntensity: glassIntensity,
                        performanceMode: performanceMode,
                        child: Material(
                          type: MaterialType.transparency,
                          child: Row(
                            children: <Widget>[
                              for (final DockTabInfo tab in dockTabInfos)
                                Expanded(
                                  child: _DockItem(
                                    tab: tab,
                                    selected: tab.id == selectedId,
                                    showLabel: showLabels,
                                    interactive: interactive,
                                    tokenBalance: tokenBalance,
                                    onTap: () => onSelect(tab),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.dockMenuGap),
          _MenuButton(
            onTap: onMenu,
            interactive: interactive,
            glassIntensity: glassIntensity,
            performanceMode: performanceMode,
          ),
        ],
      ),
    );
  }
}

class _DockPillGlass extends StatelessWidget {
  const _DockPillGlass({
    required this.glassIntensity,
    required this.performanceMode,
    required this.child,
  });

  final double glassIntensity;
  final bool performanceMode;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppShapes shapes = AppShapes.of(context);
    final double blur =
        AppColors.dockGlassBlur(glassIntensity) * (performanceMode ? 0.5 : 1);
    Widget glass = Container(
      key: const ValueKey<String>('dock-pill'),
      height: AppSizes.dockHeight,
      decoration: BoxDecoration(
        color: AppColors.dockGlassTint(
          glassIntensity,
          tint: shapes.glassTint,
        ),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.dockGlassBorder),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.dockGlassHighlightTop,
            AppColors.dockGlassHighlightBottom,
          ],
        ),
      ),
      child: child,
    );
    if (blur > 0) {
      glass = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: glass,
      );
    }
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: AppColors.dockGlassShadow,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: glass,
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.tab,
    required this.selected,
    required this.showLabel,
    required this.interactive,
    required this.onTap,
    this.tokenBalance = 0,
  });

  final DockTabInfo tab;
  final bool selected;
  final bool showLabel;
  final bool interactive;
  final VoidCallback onTap;
  final int tokenBalance;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color iconColor = selected ? palette.accent : palette.textPrimary;
    final Color labelColor =
        selected ? palette.textPrimary : AppColors.dockInactive;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: PressScale(
        child: InkWell(
          key: ValueKey<String>('dock-${tab.id}'),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: interactive ? onTap : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  _DockGlyph(tab: tab, selected: selected, color: iconColor),
                  if (tab.id == 'tokens' && tokenBalance > 0)
                    Positioned(
                      top: -5,
                      right: -12,
                      child: Container(
                        key: const ValueKey<String>('dock-tokens-badge'),
                        constraints: const BoxConstraints(minWidth: 16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: AppColors.dockGlassHighlightTop,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          tokenBalance > 99 ? '99+' : '$tokenBalance',
                          textAlign: TextAlign.center,
                          style: AppText.badge.copyWith(
                            color: Colors.black,
                            fontSize: 9,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (showLabel) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.dockLabel.copyWith(color: labelColor),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DockGlyph extends StatelessWidget {
  const _DockGlyph({
    required this.tab,
    required this.selected,
    required this.color,
  });

  final DockTabInfo tab;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    if (tab.id == 'profile') {
      return Container(
        width: AppSizes.dockIcon,
        height: AppSizes.dockIcon,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? palette.accent : AppColors.glassBorder,
            width: 1.2,
          ),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.dockAvatarTop,
              AppColors.dockAvatarBottom,
            ],
          ),
        ),
        child: const Icon(
          Icons.person_rounded,
          size: 15,
          color: AppColors.textPrimary,
        ),
      );
    }
    IconData icon = tab.icon ?? Icons.circle_outlined;
    if (tab.id == 'home') {
      icon = selected ? Icons.home_rounded : Icons.home_outlined;
    }
    return Icon(icon, size: AppSizes.dockIcon, color: color);
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.onTap,
    required this.interactive,
    required this.glassIntensity,
    required this.performanceMode,
  });

  final VoidCallback onTap;
  final bool interactive;
  final double glassIntensity;
  final bool performanceMode;

  @override
  Widget build(BuildContext context) {
    final AppShapes shapes = AppShapes.of(context);
    final double blur =
        AppColors.dockGlassBlur(glassIntensity) * (performanceMode ? 0.5 : 1);
    Widget glass = Container(
      width: AppSizes.dockMenu,
      height: AppSizes.dockMenu,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.dockGlassTint(
          glassIntensity,
          tint: shapes.glassTint,
        ),
        border: Border.all(color: AppColors.dockGlassBorder),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.dockGlassHighlightTop,
            AppColors.dockGlassHighlightBottom,
          ],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: PressScale(
          child: InkWell(
            key: const ValueKey<String>('dock-menu'),
            customBorder: const CircleBorder(),
            onTap: interactive ? onTap : null,
            child: const SizedBox.expand(
              child: Icon(
                Icons.menu_rounded,
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
    if (blur > 0) {
      glass = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: glass,
      );
    }
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.dockGlassShadow,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipOval(child: glass),
      ),
    );
  }
}
