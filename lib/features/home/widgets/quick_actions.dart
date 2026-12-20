import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../../../core/ui/press_scale.dart';

class QuickActionItem {
  const QuickActionItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.onTap,
    this.artIndex,
  });

  final String id;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// When set, the tile uses original gradient artwork instead of a flat
  /// surface. No third-party image is bundled.
  final int? artIndex;
}

/// Two wide Home shortcuts. The reference pairs a dark Schedule & lists tile
/// with a faded-art Genres tile.
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.items,
    this.bottomPadding = 28,
  });

  final List<QuickActionItem> items;

  /// Space below the tiles. Home passes a smaller value when the row is drawn
  /// inside the hero instead of in its own sliver.
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final List<Widget> tiles = <Widget>[];
    for (int index = 0; index < items.length; index++) {
      if (index > 0) {
        tiles.add(const SizedBox(width: AppSizes.quickTileGap));
      }
      tiles.add(Expanded(child: _QuickTile(item: items[index])));
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        bottomPadding,
      ),
      child: SizedBox(
        height: AppSizes.quickTileHeight,
        child: Row(children: tiles),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.item});

  final QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    final bool hasArt = item.artIndex != null;
    return Semantics(
      button: true,
      label: item.label,
      child: PressScale(
        haptic: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.quickTileRadius),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (hasArt)
                Artwork(
                  artIndex: item.artIndex!,
                  seed: item.label,
                  glyphSize: 86,
                  glyphOpacity: 0.10,
                  glyphAlignment: Alignment.centerRight,
                  dim: 0.28,
                )
              else
                const ColoredBox(color: AppColors.surface),
              if (hasArt)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        AppColors.accent.withValues(alpha: 0.34),
                        AppColors.quickTileTint.withValues(alpha: 0.42),
                      ],
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSizes.quickTileRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: hasArt ? 0.10 : 0.05),
                  ),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: ValueKey<String>('quick-${item.id}'),
                  borderRadius: BorderRadius.circular(AppSizes.quickTileRadius),
                  onTap: item.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: <Widget>[
                        Icon(item.icon, size: 17, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              // Dark artwork sits behind both tiles, so the
                              // label stays white even in the light theme.
                              style: AppText.quickLabel.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
