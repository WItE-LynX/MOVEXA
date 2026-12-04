import 'package:flutter/material.dart';

import '../../../core/content/content_type.dart';
import '../../../core/network/artwork_cache.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../../../core/ui/poster_badges.dart';
import '../../../core/ui/prefetching_list.dart';
import '../models/home_models.dart';
import 'section_header.dart';

/// Continue Watching/Reading rail with the wide 157 × 89 dp cards.
class ContinueRow extends StatelessWidget {
  const ContinueRow({
    super.key,
    required this.row,
    required this.type,
    required this.onOpen,
    required this.onSeeAll,
    this.onRemove,
  });

  final HomeRow row;
  final ContentType type;
  final ValueChanged<MediaTitle> onOpen;
  final VoidCallback onSeeAll;

  /// CR-28 long-press action. Null hides the long-press affordance.
  final ValueChanged<HomeRowItem>? onRemove;

  @override
  Widget build(BuildContext context) {
    final int imageCacheWidth = ArtworkCache.decodeWidth(
      context,
      AppSizes.continueCardWidth,
    );
    final int imageCacheHeight = ArtworkCache.decodeWidth(
      context,
      AppSizes.continueCardHeight,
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
            seeAllKey: const ValueKey<String>('see-all-continue'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: AppSizes.continueCardHeight,
            child: PrefetchingList(
              urls: <String?>[
                for (final HomeRowItem item in row.items) item.title.posterUrl,
              ],
              cacheWidth: imageCacheWidth,
              cacheHeight: imageCacheHeight,
              signature: 'continue-${type.name}-${row.items.length}',
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageInset,
                ),
                itemCount: row.items.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppSizes.continueCardGap),
                itemBuilder: (BuildContext context, int index) {
                  final HomeRowItem item = row.items[index];
                  return _ContinueCard(
                    key: ValueKey<String>('continue-card-$index'),
                    item: item,
                    type: type,
                    imageCacheWidth: imageCacheWidth,
                    imageCacheHeight: imageCacheHeight,
                    onTap: () => onOpen(item.title),
                    onLongPress:
                        onRemove == null ? null : () => onRemove!(item),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    super.key,
    required this.item,
    required this.type,
    required this.imageCacheWidth,
    required this.imageCacheHeight,
    required this.onTap,
    this.onLongPress,
  });

  final HomeRowItem item;
  final ContentType type;
  final int imageCacheWidth;
  final int imageCacheHeight;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final double progress = (item.progress ?? 0).clamp(0, 1).toDouble();
    return Semantics(
      button: true,
      label: '${item.title.title}, ${item.title.episodeLabel}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.continueCardRadius),
        child: SizedBox(
          width: AppSizes.continueCardWidth,
          height: AppSizes.continueCardHeight,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Artwork(
                artIndex: item.title.artIndex,
                asset: item.title.artAsset,
                seed: item.title.title,
                glyphSize: 38,
                glyphOpacity: 0.10,
                glyphAlignment: Alignment.topRight,
                imageUrl: item.title.posterUrl,
                imageCacheWidth: imageCacheWidth,
                imageCacheHeight: imageCacheHeight,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.24),
                      Colors.black.withValues(alpha: 0.86),
                    ],
                    stops: const <double>[0.25, 0.55, 1],
                  ),
                ),
              ),
              // The ink layer sits above the artwork so the splash is visible,
              // and below the text overlays. The overlays are wrapped in
              // IgnorePointer so the whole card stays tappable and
              // long-pressable (CR-28 remove).
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: const SizedBox.expand(),
                ),
              ),
              IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Positioned(
                      top: 6,
                      left: 6,
                      child: PosterRatingPill(rating: item.title.rating),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: PosterLanguageBadge(
                        mediaTitle: item.title,
                        type: type,
                      ),
                    ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 9,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          PosterTitleText(
                            mediaTitle: item.title,
                            type: type,
                            maxLines: 1,
                            style: AppText.continueTitle.copyWith(
                              shadows: const <Shadow>[
                                Shadow(color: Colors.black54, blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle ?? item.title.episodeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.continueSubtitle.copyWith(
                              shadows: const <Shadow>[
                                Shadow(color: Colors.black54, blurRadius: 8),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (progress > 0)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          width: (AppSizes.continueCardWidth * progress)
                              .clamp(2, AppSizes.continueCardWidth)
                              .toDouble(),
                          height: 3,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(3),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
