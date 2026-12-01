import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/content/content_type.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';

/// Opens the four-section glass popup used by the Home hamburger.
///
/// The popup is anchored above the dock on the right, matching the menu
/// button. Anime, Movies & Series, Manga and Novels switch the whole app
/// content type. Songs and Visuals were removed and never appear here.
Future<void> showSectionSwitcher(
  BuildContext context, {
  required ContentType selectedMode,
  required ValueChanged<ContentType> onSelectMode,
  VoidCallback? onOpenSenpai,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close sections',
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      return SafeArea(
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.only(
              right: AppSizes.dockSideInset,
              bottom: AppSizes.dockHeight +
                  AppSizes.dockBottomMargin +
                  AppSpacing.x2,
            ),
            child: SectionSwitcher(
              selectedMode: selectedMode,
              onSelectMode: (ContentType mode) {
                Navigator.of(context).pop();
                onSelectMode(mode);
              },
              onOpenSenpai: onOpenSenpai == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onOpenSenpai();
                    },
            ),
          ),
        ),
      );
    },
    transitionBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      final Animation<double> curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            alignment: Alignment.bottomRight,
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class SectionSwitcher extends StatelessWidget {
  const SectionSwitcher({
    super.key,
    required this.selectedMode,
    required this.onSelectMode,
    this.onOpenSenpai,
  });

  final ContentType selectedMode;
  final ValueChanged<ContentType> onSelectMode;
  final VoidCallback? onOpenSenpai;

  @override
  Widget build(BuildContext context) {
    final AppShapes shapes = AppShapes.of(context);
    final double glassIntensity =
        AppSettingsScope.maybeOf(context)?.glassIntensity ?? 1;
    final bool performanceMode =
        AppSettingsScope.maybeOf(context)?.performanceModeOn ?? false;
    final double blur =
        AppColors.dockGlassBlur(glassIntensity) * (performanceMode ? 0.5 : 1);
    Widget panel = Container(
      key: const ValueKey<String>('section-switcher'),
      width: AppSizes.switcherWidth,
      decoration: BoxDecoration(
        color: AppColors.dockGlassTint(
          glassIntensity,
          tint: shapes.glassTint,
        ),
        borderRadius: BorderRadius.circular(AppSizes.switcherRadius),
        border: Border.all(color: AppColors.dockGlassBorder),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.dockGlassHighlightTop,
            AppColors.dockGlassHighlightBottom,
          ],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.dockGlassShadow,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Row(
              children: <Widget>[
                Text(
                  'SECTIONS',
                  style: AppText.sectionOverline.copyWith(
                    color: Colors.white54,
                    letterSpacing: 1.8,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.layers_outlined,
                  size: 15,
                  color: Colors.white.withValues(alpha: 0.34),
                ),
              ],
            ),
          ),
          for (final _SectionEntry entry in _entries)
            _SectionRow(
              key: ValueKey<String>('section-${entry.id}'),
              entry: entry,
              selected: entry.mode == selectedMode,
              onTap: () => onSelectMode(entry.mode),
            ),
          if (onOpenSenpai != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
              child: Divider(
                height: 1,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            _SenpaiRow(onTap: onOpenSenpai!),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
    if (blur > 0) {
      panel = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: panel,
      );
    }
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.switcherRadius),
        child: panel,
      ),
    );
  }
}

class _SenpaiRow extends StatelessWidget {
  const _SenpaiRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: const ValueKey<String>('section-senpai'),
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.switcherRowHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Senpai',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.rowLabel.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      'NEW',
                      style: AppText.pill.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.42),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionEntry {
  const _SectionEntry({
    required this.id,
    required this.label,
    required this.icon,
    required this.mode,
  });

  final String id;
  final String label;
  final IconData icon;
  final ContentType mode;
}

const List<_SectionEntry> _entries = <_SectionEntry>[
  _SectionEntry(
    id: 'anime',
    label: 'Anime',
    icon: Icons.animation_rounded,
    mode: ContentType.anime,
  ),
  _SectionEntry(
    id: 'movieTv',
    label: 'Movies & Series',
    icon: Icons.movie_outlined,
    mode: ContentType.movieTv,
  ),
  _SectionEntry(
    id: 'manga',
    label: 'Manga',
    icon: Icons.menu_book_outlined,
    mode: ContentType.manga,
  ),
  _SectionEntry(
    id: 'novel',
    label: 'Novels',
    icon: Icons.auto_stories_outlined,
    mode: ContentType.novel,
  ),
];

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    super.key,
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _SectionEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? AppColors.accent : Colors.white;
    final Color iconColor =
        selected ? AppColors.accent : Colors.white.withValues(alpha: 0.62);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: selected
            ? AppColors.accent.withValues(alpha: 0.16)
            : AppColors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.switcherRowHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  Icon(entry.icon, size: 20, color: iconColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.rowLabel.copyWith(
                        color: foreground,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
