import 'package:flutter/material.dart';

import '../../features/home/models/home_models.dart';
import '../content/content_type.dart';
import '../network/artwork_cache.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import 'network_artwork.dart';
import 'poster_badges.dart';

/// Shared poster card used by Home rows and the S45 preview.
///
/// Artwork is a deterministic token gradient; no network image is loaded.
class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.title,
    required this.artIndex,
    this.mediaTitle,
    this.contentType,
    this.rating,
    this.progress,
    this.style = PosterStyle.poster,
    this.showTitle = true,
    this.showRating = true,
    this.saved = false,
    this.onTap,
    this.onBookmark,
  });

  final String title;
  final int artIndex;

  /// When set, CR-30 language badge and title suffix are resolved from the
  /// real mock title instead of the plain [title] string.
  final MediaTitle? mediaTitle;
  final ContentType? contentType;
  final double? rating;
  final double? progress;
  final PosterStyle style;
  final bool showTitle;
  final bool showRating;
  final bool saved;
  final VoidCallback? onTap;
  final VoidCallback? onBookmark;

  double get width {
    switch (style) {
      case PosterStyle.poster:
        return AppSizes.posterWidth;
      case PosterStyle.compact:
        return 96;
      case PosterStyle.wide:
        return 220;
    }
  }

  double get imageHeight {
    switch (style) {
      case PosterStyle.poster:
        return AppSizes.posterHeight;
      case PosterStyle.compact:
        return 144;
      case PosterStyle.wide:
        return 124;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final double posterRadius = AppRadius.poster * shapes.posterScale;
    final List<Color> gradient =
        AppColors.posterGradients[artIndex % AppColors.posterGradients.length];
    final String initial = title.isEmpty ? '?' : title.substring(0, 1);
    final int imageCacheWidth = ArtworkCache.decodeWidth(context, width);
    final int imageCacheHeight = ArtworkCache.decodeWidth(
      context,
      imageHeight,
      max: 720,
    );

    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            button: onTap != null,
            label: rating == null
                ? title
                : '$title, rated ${rating!.toStringAsFixed(1)}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(posterRadius),
              child: SizedBox(
                height: imageHeight,
                width: width,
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
                    Center(
                      child: Text(
                        initial,
                        style: AppText.largeTitle.copyWith(
                          fontSize: AppSizes.posterGlyph,
                          color: palette.textPrimary.withValues(alpha: 0.16),
                        ),
                      ),
                    ),
                    if (mediaTitle?.posterUrl != null)
                      NetworkArtwork(
                        url: mediaTitle!.posterUrl,
                        cacheWidth: imageCacheWidth,
                        cacheHeight: imageCacheHeight,
                      ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            AppColors.transparent,
                            AppColors.scrim,
                          ],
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
                    if (showRating && rating != null)
                      Positioned(
                        top: AppSpacing.x2,
                        left: AppSpacing.x2,
                        child: PosterRatingPill(rating: rating!),
                      ),
                    if (mediaTitle != null && contentType != null)
                      Positioned(
                        top: AppSpacing.x2,
                        right: AppSpacing.x2,
                        child: PosterLanguageBadge(
                          mediaTitle: mediaTitle!,
                          type: contentType!,
                        ),
                      ),
                    if (onBookmark != null)
                      Positioned(
                        bottom: AppSpacing.x2,
                        left: AppSpacing.x2,
                        child: IconButton(
                          tooltip:
                              saved ? 'Change list status' : 'Add to My List',
                          onPressed: onBookmark,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.scrim,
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
                            size: 20,
                            color: saved ? palette.accent : palette.textPrimary,
                          ),
                        ),
                      ),
                    if (onBookmark == null && saved)
                      Positioned(
                        bottom: AppSpacing.x2,
                        left: AppSpacing.x2,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: AppColors.scrim,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: PosterSavedMark(saved: true),
                          ),
                        ),
                      ),
                    if (progress != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          height: AppSpacing.x1,
                          color: palette.surface2,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress!.clamp(0, 1).toDouble(),
                            child: ColoredBox(color: palette.accent),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (showTitle) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            if (mediaTitle != null && contentType != null)
              PosterTitleText(
                mediaTitle: mediaTitle!,
                type: contentType!,
                maxLines: style == PosterStyle.poster ? 2 : 1,
                style: AppText.caption.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              )
            else
              Text(
                title,
                maxLines: style == PosterStyle.poster ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
