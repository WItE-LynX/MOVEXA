import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/home_models.dart';

/// Six-section Home drawer. P2-D19: the first four sections switch the local
/// mode; Songs and Visuals show a later-phase notice.
class HomeDrawer extends StatelessWidget {
  const HomeDrawer({
    super.key,
    required this.selectedMode,
    required this.onSelectMode,
    required this.onUnavailable,
    required this.onClose,
  });

  final ContentMode selectedMode;
  final ValueChanged<ContentMode> onSelectMode;
  final ValueChanged<String> onUnavailable;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      width: AppSizes.drawerWidth,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(AppRadius.sheet),
        ),
        border: Border(right: BorderSide(color: palette.divider)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x6,
                AppSpacing.x5,
                AppSpacing.x3,
                AppSpacing.x4,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: AppSizes.drawerAvatar,
                    height: AppSizes.drawerAvatar,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'M',
                      style: AppText.rowTitle.copyWith(
                        color: palette.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'MOVEXA',
                          style: AppText.barTitle.copyWith(letterSpacing: 2),
                        ),
                        Text(
                          'Choose a section',
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close sections',
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close_rounded,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.divider),
            const SizedBox(height: AppSpacing.x3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x6),
              child: Text('SECTIONS', style: AppText.overline),
            ),
            const SizedBox(height: AppSpacing.x2),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x3,
                ),
                children: <Widget>[
                  for (final ContentMode mode in ContentMode.values)
                    _DrawerRow(
                      key: ValueKey<String>('drawer-${mode.name}'),
                      icon: _modeIcon(mode),
                      label: mode.label,
                      selected: mode == selectedMode,
                      onTap: () => onSelectMode(mode),
                    ),
                  _DrawerRow(
                    key: const ValueKey<String>('drawer-songs'),
                    icon: Icons.music_note_outlined,
                    label: 'Songs',
                    onTap: () => onUnavailable('Songs'),
                  ),
                  _DrawerRow(
                    key: const ValueKey<String>('drawer-visuals'),
                    icon: Icons.photo_library_outlined,
                    label: 'Visuals',
                    onTap: () => onUnavailable('Visuals'),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.divider),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x6),
              child: Text(
                'Anime, Movies & Series, Manga and Novels switch the local '
                'Home feed. Songs and Visuals arrive in a later phase.',
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _modeIcon(ContentMode mode) {
    switch (mode) {
      case ContentMode.anime:
        return Icons.animation_rounded;
      case ContentMode.movieTv:
        return Icons.movie_outlined;
      case ContentMode.manga:
        return Icons.menu_book_outlined;
      case ContentMode.novel:
        return Icons.auto_stories_outlined;
    }
  }
}

class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x1),
      child: Material(
        color: selected
            ? palette.accent.withValues(alpha: AppOpacity.accentSoft)
            : AppColors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.small),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.drawerItemHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: AppSizes.dockIcon,
                    color: selected ? palette.accent : palette.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Text(
                      label,
                      style: AppText.rowTitle.copyWith(
                        color: selected ? palette.accent : palette.textPrimary,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: AppSizes.drawerCheck,
                      color: palette.accent,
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
