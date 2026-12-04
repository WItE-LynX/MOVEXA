import 'package:flutter/material.dart';

import '../../../core/content/content_type.dart';
import '../../../core/content/rail_catalogue.dart';
import '../../../core/network/artwork_cache.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../../../core/ui/poster_badges.dart';
import '../../../core/ui/prefetching_list.dart';
import '../../../core/ui/rail_segment_bar.dart';
import '../models/home_models.dart';
import 'section_header.dart';

/// Horizontal poster rail from the Phase 2.2 reference.
///
/// Posters use the kit 106.7 × 163.8 dp card. CR-30 moves the rating to the
/// top-left, adds the language/DUB/SUB badge top-right and keeps the title
/// suffix visible. CR-40 adds the one-line segment chips and animates the data
/// swap without moving the rail header. See All opens the matching grid.
class ContentRow extends StatelessWidget {
  const ContentRow({
    super.key,
    required this.row,
    required this.type,
    required this.showTitle,
    required this.showRating,
    required this.segments,
    required this.segment,
    required this.onSegmentChanged,
    required this.onOpen,
    required this.onSeeAll,
  });

  final HomeRow row;
  final ContentType type;
  final bool showTitle;
  final bool showRating;
  final List<RailSegment> segments;
  final RailSegment segment;
  final ValueChanged<RailSegment> onSegmentChanged;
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
    final List<HomeRowItem> items = segment.isMix
        ? row.items
        : row.items
            .where(
              (HomeRowItem item) => segment.matches(item.title),
            )
            .toList(growable: false);
    final int imageCacheWidth =
        ArtworkCache.decodeWidth(context, AppSizes.posterWidth);
    final int imageCacheHeight = ArtworkCache.decodeWidth(
      context,
      AppSizes.posterHeight,
      max: 720,
    );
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
          if (segments.length > 1) ...<Widget>[
            const SizedBox(height: 6),
            RailSegmentBar(
              segments: segments,
              selectedId: segment.id,
              onSelected: onSegmentChanged,
              keyPrefix: 'rail-segment-${row.id}',
            ),
          ],
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.035, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: SizedBox(
              key: ValueKey<String>(
                '${row.id}-${segment.id}-${items.length}',
              ),
              height: _railHeight,
              child: PrefetchingList(
                urls: <String?>[
                  for (final HomeRowItem item in items) item.title.posterUrl,
                ],
                cacheWidth: imageCacheWidth,
                cacheHeight: imageCacheHeight,
                signature: '${row.id}-${segment.id}',
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageInset,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: AppSizes.posterGap),
                  itemBuilder: (BuildContext context, int index) {
                    final HomeRowItem item = items[index];
                    return _PosterTile(
                      key: ValueKey<String>('${row.id}-poster-$index'),
                      title: item.title,
                      type: type,
                      showTitle: showTitle,
                      showRating: showRating,
                      imageCacheWidth: imageCacheWidth,
                      imageCacheHeight: imageCacheHeight,
                      onTap: () => onOpen(item.title),
                    );
                  },
                ),
              ),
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
    required this.imageCacheWidth,
    required this.imageCacheHeight,
    required this.onTap,
  });

  final MediaTitle title;
  final ContentType type;
  final bool showTitle;
  final bool showRating;
  final int imageCacheWidth;
  final int imageCacheHeight;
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
                      imageUrl: title.posterUrl,
                      imageCacheWidth: imageCacheWidth,
                      imageCacheHeight: imageCacheHeight,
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
