import 'dart:async';

import 'package:flutter/material.dart';

import '../content/content_type.dart';
import '../content/title_language.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import '../../features/home/models/home_models.dart';
import '../../features/sources/source_capabilities.dart';
import '../../features/sources/source_language_detector.dart';
import '../../features/sources/source_library.dart';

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
///
/// While the card is alive, an installed-source detector is asked for this
/// exact title. The badge refreshes when a source observation arrives; until
/// then it keeps the metadata-only DUB/SUB fallback.
class PosterLanguageBadge extends StatefulWidget {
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
  State<PosterLanguageBadge> createState() => _PosterLanguageBadgeState();
}

class _PosterLanguageBadgeState extends State<PosterLanguageBadge> {
  String? _scanLanguage;

  @override
  void initState() {
    super.initState();
    // Installing MovieBox (or enabling another provider) is new evidence.
    // Re-ask immediately instead of trusting a miss from the old source set.
    SourceLibrary.revision.addListener(_sourcesChanged);
  }

  @override
  void dispose() {
    SourceLibrary.revision.removeListener(_sourcesChanged);
    super.dispose();
  }

  void _sourcesChanged() {
    if (!mounted) return;
    _scanLanguage = null;
    _requestScan();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _requestScan();
  }

  @override
  void didUpdateWidget(covariant PosterLanguageBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaTitle.id != widget.mediaTitle.id ||
        oldWidget.type != widget.type ||
        oldWidget.enabled != widget.enabled ||
        oldWidget.chosenLanguage != widget.chosenLanguage) {
      _scanLanguage = null;
      _requestScan();
    }
  }

  void _requestScan() {
    if (!widget.enabled) return;
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    if (settings == null) return;
    // The first sweep is for the language that was selected when the poster
    // appeared. If the setting changes while it is on screen, sweep again for
    // the new language instead of trusting the old result.
    final String language =
        (widget.chosenLanguage ?? settings.contentLanguage).trim();
    if (language.isEmpty || language == _scanLanguage) return;
    _scanLanguage = language;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        SourceLanguageDetector.forSettings(settings).scan(
          widget.mediaTitle,
          widget.type,
          language: language,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    return ValueListenableBuilder<int>(
      valueListenable: SourceCapabilityStore.revision,
      builder: (BuildContext context, int revision, Widget? child) {
        final AppSettingsController? settings =
            AppSettingsScope.maybeOf(context);
        final String? language =
            widget.chosenLanguage ?? settings?.contentLanguage;
        // Installed sources report audio under the metadata id on the detail
        // page and under the extension's own title name in a source browse, so
        // check both spellings before deciding HINDI vs DUB.
        final Set<String> observed = settings == null
            ? const <String>{}
            : <String>{
                ...SourceCapabilityStore(settings)
                    .audioForTitle(widget.mediaTitle.id),
                ...SourceCapabilityStore(settings)
                    .audioForTitle(widget.mediaTitle.title),
              };
        final String? label = posterLanguageBadge(
          widget.mediaTitle,
          widget.type,
          language,
          observedAudio: observed,
        );
        if (label == null || label.isEmpty) return const SizedBox.shrink();
        return PosterLanguagePill(label: label);
      },
    );
  }
}

/// CR-30 title line. The text is always the metadata title; the content
/// language only drives the top-right badge, never a suffix or a translation.
class PosterTitleText extends StatelessWidget {
  const PosterTitleText({
    super.key,
    required this.mediaTitle,
    required this.type,
    required this.style,
    this.maxLines = 2,
    this.textAlign,
  });

  final MediaTitle mediaTitle;
  final ContentType type;
  final TextStyle style;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      titleWithLanguage(mediaTitle, type, null),
      key: ValueKey<String>('poster-title-${mediaTitle.id}'),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
      textAlign: textAlign,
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
