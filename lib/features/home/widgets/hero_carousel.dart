import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/home_models.dart';

class HeroCarousel extends StatelessWidget {
  const HeroCarousel({
    super.key,
    required this.items,
    required this.controller,
    required this.index,
    required this.onPageChanged,
    required this.onOpen,
    required this.onInfo,
    required this.onList,
    required this.savedIds,
  });

  final List<MediaTitle> items;
  final PageController controller;
  final int index;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<MediaTitle> onOpen;
  final ValueChanged<MediaTitle> onInfo;
  final ValueChanged<MediaTitle> onList;
  final Set<String> savedIds;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 440,
      child: Stack(
        children: <Widget>[
          PageView.builder(
            controller: controller,
            itemCount: items.length,
            onPageChanged: onPageChanged,
            itemBuilder: (BuildContext context, int page) {
              final MediaTitle title = items[page];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x5,
                ),
                child: _HeroCard(
                  title: title,
                  saved: savedIds.contains(title.id),
                  onOpen: () => onOpen(title),
                  onInfo: () => onInfo(title),
                  onList: () => onList(title),
                ),
              );
            },
          ),
          Positioned(
            top: AppSpacing.x4,
            right: AppSpacing.pageInset + AppSpacing.x2,
            child: Row(
              children: <Widget>[
                for (int page = 0; page < items.length; page++)
                  AnimatedContainer(
                    duration: AppDurations.fast,
                    curve: Curves.easeOut,
                    width: page == index ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: page == index
                          ? AppPalette.of(context).accent
                          : AppPalette.of(context)
                              .textPrimary
                              .withValues(alpha: 0.36),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.saved,
    required this.onOpen,
    required this.onInfo,
    required this.onList,
  });

  final MediaTitle title;
  final bool saved;
  final VoidCallback onOpen;
  final VoidCallback onInfo;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<Color> gradient =
        AppColors.posterGradients[title.artIndex % AppColors.posterGradients.length];
    final String initial = title.title.isEmpty ? '?' : title.title.substring(0, 1);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.dialog),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
            ),
          ),
          Positioned(
            top: -10,
            right: -10,
            child: Text(
              initial,
              style: AppText.largeTitle.copyWith(
                fontSize: AppSizes.heroGlyph,
                height: 1,
                color: palette.textPrimary.withValues(alpha: 0.06),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[AppColors.transparent, AppColors.scrim],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                    vertical: AppSpacing.x1,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'FEATURED · ${title.type.toUpperCase()}',
                    style: AppText.overline.copyWith(
                      color: palette.onAccent,
                      fontSize: AppText.overline.fontSize!,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  title.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.largeTitle,
                ),
                const SizedBox(height: AppSpacing.x1),
                Wrap(
                  spacing: AppSpacing.x3,
                  runSpacing: AppSpacing.x1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      '${title.year}',
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: palette.warning,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          title.ratingLabel,
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      title.episodeLabel,
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  title.tagline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: palette.textPrimary.withValues(alpha: 0.86),
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                Wrap(
                  spacing: AppSpacing.x2,
                  runSpacing: AppSpacing.x2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('View details'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onInfo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.textPrimary,
                        backgroundColor:
                            palette.surface.withValues(alpha: 0.42),
                        side: BorderSide(color: palette.divider),
                      ),
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                      label: const Text('Info'),
                    ),
                    IconButton(
                      tooltip: saved ? 'Change list status' : 'Add to My List',
                      onPressed: onList,
                      style: IconButton.styleFrom(
                        backgroundColor: palette.surface.withValues(alpha: 0.6),
                        foregroundColor: palette.textPrimary,
                        minimumSize: const Size(
                          AppSpacing.minTapTarget,
                          AppSpacing.minTapTarget,
                        ),
                      ),
                      icon: Icon(
                        saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: saved ? palette.accent : palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
