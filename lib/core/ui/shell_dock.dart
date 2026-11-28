import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../navigation/app_route.dart';
import '../theme/app_theme.dart';

/// The Phase 2.2 floating dock: a liquid-glass four-tab pill plus a separate
/// round section-switcher button. Used by the shell and the S43 preview.
class ShellDock extends StatelessWidget {
  const ShellDock({
    super.key,
    required this.selectedId,
    required this.onSelect,
    required this.onMenu,
    this.showLabels = true,
    this.interactive = true,
  });

  final String selectedId;
  final ValueChanged<DockTabInfo> onSelect;
  final VoidCallback onMenu;
  final bool showLabels;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.dockHeight,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: AppSizes.dockHeight,
                  decoration: BoxDecoration(
                    color: AppColors.glassStrong,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.glassBorder),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.07),
                        Colors.white.withValues(alpha: 0.015),
                      ],
                    ),
                  ),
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
          const SizedBox(width: AppSizes.dockMenuGap),
          _MenuButton(onTap: onMenu, interactive: interactive),
        ],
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
  });

  final DockTabInfo tab;
  final bool selected;
  final bool showLabel;
  final bool interactive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color iconColor =
        selected ? AppColors.accent : AppColors.textPrimary;
    final Color labelColor =
        selected ? AppColors.textPrimary : AppColors.dockInactive;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: InkWell(
        key: ValueKey<String>('dock-${tab.id}'),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: interactive ? onTap : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _DockGlyph(tab: tab, selected: selected, color: iconColor),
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
    if (tab.id == 'profile') {
      return Container(
        width: AppSizes.dockIcon,
        height: AppSizes.dockIcon,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.glassBorder,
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
  const _MenuButton({required this.onTap, required this.interactive});

  final VoidCallback onTap;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Material(
          color: AppColors.glassStrong,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.glassBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey<String>('dock-menu'),
            onTap: interactive ? onTap : null,
            child: const SizedBox(
              width: AppSizes.dockMenu,
              height: AppSizes.dockMenu,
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
  }
}
