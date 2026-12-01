import 'package:flutter/material.dart';

import '../../../core/content/content_type.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../../../core/ui/poster_badges.dart';
import '../models/home_models.dart';
import 'section_header.dart';

/// Horizontal poster rail from the Phase 2.2 reference.
///
/// Posters use the kit 106.7 × 163.8 dp card. CR-30 moves the rating to the
/// top-left, adds the language/DUB/SUB badge top-right and keeps the title
/// suffix visible. See All opens the matching catalogue grid.
class ContentRow extends StatelessWidget {
  const ContentRow({
    super.key,
    required this.row,
    required this.type,
    required this.showTitle,
    required this.showRating,
    required this.onOpen,
    required this.onSeeAll,
  });

  final HomeRow row;
  final ContentType type;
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
                  type: type,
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
    required this.type,
    required this.showTitle,
    required this.showRating,
    required this.onTap,
  });

  final MediaTitle title;
  final ContentType type;
  final bool showTitle;
  final bool showRating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppShapes shapes = AppShapes.of(context);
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
              borderRadius: BorderRadius.circular(
                AppSizes.posterRadius * shapes.posterScale,
              ),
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
                        left: 6,
                        child: PosterRatingPill(rating: title.rating),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: PosterLanguageBadge(
                        mediaTitle: title,
                        type: type,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showTitle) ...<Widget>[
              const SizedBox(height: AppSizes.posterTitleGap),
              PosterTitleText(
                mediaTitle: title,
                type: type,
                maxLines: 2,
                style: AppText.posterTitle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
