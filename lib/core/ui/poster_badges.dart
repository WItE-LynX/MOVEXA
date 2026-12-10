import 'package:flutter/material.dart';

import '../content/content_type.dart';
import '../content/title_language.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import '../../features/home/models/home_models.dart';
import '../../features/sources/source_capabilities.dart';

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
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final String? language = chosenLanguage ?? settings?.contentLanguage;
    // Installed sources report audio under the metadata id on the detail page
    // and under the extension's own title name in a source browse, so check
    // both spellings before deciding HINDI vs DUB.
    final Set<String> observed = settings == null
        ? const <String>{}
        : <String>{
            ...SourceCapabilityStore(settings).audioForTitle(mediaTitle.id),
            ...SourceCapabilityStore(settings).audioForTitle(mediaTitle.title),
          };
    final String? label = posterLanguageBadge(
      mediaTitle,
      type,
      language,
      observedAudio: observed,
    );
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
        key: ValueKey<String>('poster-title-${mediaTitle.id}'),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
        textAlign: textAlign,
      );
    }
    final String suffix = ' [$language]';
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextDirection direction = Directionality.of(context);
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        final double maxWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : double.infinity;
        // A Text widget merges its style with the ambient DefaultTextStyle.
        // Measure and paint with that same merged style, or a theme font can
        // make the painted line wider than the measured one and clip the
        // language suffix.
        final TextStyle effective =
            DefaultTextStyle.of(context).style.merge(style);

        TextPainter measure(String text) {
          return TextPainter(
            text: TextSpan(text: text, style: effective),
            maxLines: maxLines,
            textDirection: direction,
            textScaler: scaler,
          )..layout(maxWidth: maxWidth);
        }

        // Keep the base and the suffix in one paragraph so the suffix lands at
        // the end of the last line. The old split row put " [English]" after
        // the first line of a wrapped title, reading as "Midnight [English
        // Signal".
        final String full = '$base$suffix';
        if (!measure(full).didExceedMaxLines) {
          return Text(
            full,
            key: ValueKey<String>('poster-title-${mediaTitle.id}'),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: effective,
            textAlign: textAlign,
          );
        }

        // The full string needs more lines than the card has. Shorten the base
        // until the visible suffix fits at the end, so the language never
        // disappears behind the ellipsis.
        int low = 0;
        int high = base.length;
        String best = suffix.trim();
        while (low <= high) {
          final int mid = (low + high) ~/ 2;
          final String candidate =
              '${base.substring(0, mid).trimRight()}…$suffix';
          if (!measure(candidate).didExceedMaxLines) {
            best = candidate;
            low = mid + 1;
          } else {
            high = mid - 1;
          }
        }
        return Text(
          best,
          key: ValueKey<String>('poster-title-${mediaTitle.id}'),
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: effective,
          textAlign: textAlign,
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
