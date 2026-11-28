import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../models/home_models.dart';
import 'section_header.dart';

/// Continue Watching rail with the wide 157 × 89 dp progress cards.
class ContinueRow extends StatelessWidget {
  const ContinueRow({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onSeeAll,
  });

  final HomeRow row;
  final ValueChanged<MediaTitle> onOpen;
  final VoidCallback onSeeAll;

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
            seeAllKey: const ValueKey<String>('see-all-continue'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: AppSizes.continueCardHeight,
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

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final HomeRowItem item;
  final VoidCallback onTap;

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
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  child: const SizedBox.expand(),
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
                    Text(
                      item.title.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.continueTitle.copyWith(
                        shadows: const <Shadow>[
                          Shadow(color: Colors.black54, blurRadius: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.title.episodeLabel,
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
                        .clamp(18, AppSizes.continueCardWidth)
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
      ),
    );
  }
}
