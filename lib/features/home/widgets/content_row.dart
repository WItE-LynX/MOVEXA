import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../models/home_models.dart';
import 'section_header.dart';

/// Horizontal poster rail from the Phase 2.2 reference.
///
/// Posters are 100 × 150 dp with a rating pill in the top-right corner and
/// a two-line title underneath. See All opens the matching catalogue grid.
class ContentRow extends StatelessWidget {
  const ContentRow({
    super.key,
    required this.row,
    required this.showTitle,
    required this.showRating,
    required this.onOpen,
    required this.onSeeAll,
  });

  final HomeRow row;
  final bool showTitle;
  final bool showRating;
  final ValueChanged<MediaTitle> onOpen;
  final VoidCallback onSeeAll;

  double get _railHeight {
    final double title = showTitle
        ? AppSizes.posterTitleGap + (AppSizes.posterTitleLine * 2)
        : 0;
    return AppSizes.posterHeight + title + 2;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: row.title,
            onSeeAll: onSeeAll,
            seeAllKey: ValueKey<String>('see-all-${row.id}'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _railHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              itemCount: row.items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSizes.posterGap),
              itemBuilder: (BuildContext context, int index) {
                final HomeRowItem item = row.items[index];
                return _PosterTile(
                  key: ValueKey<String>('${row.id}-poster-$index'),
                  title: item.title,
                  showTitle: showTitle,
                  showRating: showRating,
                  onTap: () => onOpen(item.title),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterTile extends StatelessWidget {
  const _PosterTile({
    super.key,
    required this.title,
    required this.showTitle,
    required this.showRating,
    required this.onTap,
  });

  final MediaTitle title;
  final bool showTitle;
  final bool showRating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: showRating
          ? '${title.title}, rated ${title.ratingLabel}'
          : title.title,
      child: SizedBox(
        width: AppSizes.posterWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.posterRadius),
              child: SizedBox(
                width: AppSizes.posterWidth,
                height: AppSizes.posterHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Artwork(
                      artIndex: title.artIndex,
                      asset: title.artAsset,
                      seed: title.title,
                      glyphSize: 48,
                      glyphOpacity: 0.14,
                      glyphAlignment: Alignment.center,
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: onTap,
                        child: const SizedBox.expand(),
                      ),
                    ),
                    if (showRating)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.64),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.star_rounded,
                                size: 10,
                                color: AppColors.rating,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                title.ratingLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (showTitle) ...<Widget>[
              const SizedBox(height: AppSizes.posterTitleGap),
              Text(
                title.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.posterTitle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
