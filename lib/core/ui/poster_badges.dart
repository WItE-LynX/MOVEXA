import 'package:flutter/material.dart';

import '../content/content_type.dart';
import '../content/title_language.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import '../../features/home/models/home_models.dart';

/// CR-30 rating pill. Always placed in the poster's top-left corner.
class PosterRatingPill extends StatelessWidget {
  const PosterRatingPill({
    super.key,
    required this.rating,
    this.showStar = true,
  });

  final double rating;
  final bool showStar;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool badgeAccent =
        AppSettingsScope.maybeOf(context)?.badgeAccent ?? true;
    final Color starColor = badgeAccent ? palette.accent : AppColors.rating;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.scrim,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showStar) ...<Widget>[
            Icon(
              Icons.star_rounded,
              size: 10,
              color: starColor,
            ),
            const SizedBox(width: 2),
          ],
          Text(rating.toStringAsFixed(1), style: AppText.badge),
        ],
      ),
    );
  }
}

/// CR-30 language / DUB / SUB pill. Placed in the poster's top-right corner.
class PosterLanguagePill extends StatelessWidget {
  const PosterLanguagePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool badgeAccent =
        AppSettingsScope.maybeOf(context)?.badgeAccent ?? true;
    return Container(
      constraints: const BoxConstraints(maxWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.scrim,
        borderRadius: BorderRadius.circular(AppRadius.badge),
        border: Border.all(
          color: badgeAccent
              ? palette.accent.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.badge.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Resolves and draws the CR-30 top-right badge, or nothing when the title has
/// no available language. [chosenLanguage] defaults to the saved setting.
class PosterLanguageBadge extends StatelessWidget {
  const PosterLanguageBadge({
    super.key,
    required this.mediaTitle,
    required this.type,
    this.chosenLanguage,
    this.enabled = true,
  });

  final MediaTitle mediaTitle;
  final ContentType type;
  final String? chosenLanguage;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    final String? language =
        chosenLanguage ?? AppSettingsScope.maybeOf(context)?.contentLanguage;
    final String? label = posterLanguageBadge(mediaTitle, type, language);
    if (label == null || label.isEmpty) return const SizedBox.shrink();
    return PosterLanguagePill(label: label);
  }
}

/// CR-30 title line. When the chosen language is available the suffix stays
/// visible: the base title ellipsizes, the ` [Language]` part does not.
class PosterTitleText extends StatelessWidget {
  const PosterTitleText({
    super.key,
    required this.mediaTitle,
    required this.type,
    required this.style,
    this.maxLines = 2,
    this.chosenLanguage,
    this.textAlign,
  });

  final MediaTitle mediaTitle;
  final ContentType type;
  final TextStyle style;
  final int maxLines;
  final String? chosenLanguage;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final String? language =
        chosenLanguage ?? AppSettingsScope.maybeOf(context)?.contentLanguage;
    final String base = mediaTitle.title;
    final bool hasSuffix = language != null &&
        language.isNotEmpty &&
        languageAvailableFor(mediaTitle, type, language);
    if (!hasSuffix) {
      return Text(
        base,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
        textAlign: textAlign,
      );
    }
    final String suffix = ' [$language]';
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!constraints.hasBoundedWidth) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  base,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                  textAlign: textAlign,
                ),
              ),
              Text(suffix, maxLines: 1, softWrap: false, style: style),
            ],
          );
        }
        // Measure the suffix so the base title yields exactly enough room for
        // it. This keeps ` [Hindi]` visible instead of letting the ellipsis
        // swallow it, and guarantees the row never overflows a narrow card.
        final TextPainter painter = TextPainter(
          text: TextSpan(text: suffix, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final double suffixWidth = painter.width;
        final double baseWidth = (constraints.maxWidth - suffixWidth)
            .clamp(0.0, constraints.maxWidth);
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            SizedBox(
              width: baseWidth,
              child: Text(
                base,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: style,
                textAlign: textAlign,
              ),
            ),
            Flexible(
              child: Text(
                suffix,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: style,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Saved bookmark / selection check live bottom-left so they never collide
/// with the rating (top-left) or language (top-right) badges.
class PosterSavedMark extends StatelessWidget {
  const PosterSavedMark({
    super.key,
    required this.saved,
    this.selected = false,
    this.size = AppSizes.iconSmall,
  });

  final bool saved;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return Icon(
        Icons.check_circle_rounded,
        size: size,
        color: AppPalette.of(context).accent,
      );
    }
    if (!saved) return const SizedBox.shrink();
    return Icon(
      Icons.bookmark_rounded,
      size: size,
      color: AppPalette.of(context).accent,
    );
  }
}
