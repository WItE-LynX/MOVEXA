import 'dart:async';

import 'package:flutter/material.dart';

import '../content/content_type.dart';
import '../content/title_language.dart';
import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import '../../features/home/models/home_models.dart';
import '../../features/sources/source_capabilities.dart';
import '../../features/sources/source_language_detector.dart';
import '../../features/sources/source_language_index.dart';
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
    // Read without an inherited dependency: a rating pill only cares about
    // the badge-accent switch, not every settings notification.
    final AppSettingsController? settings = AppSettingsScope.maybeRead(context);
    if (settings == null) return _pill(palette, true);
    return ValueListenableBuilder<bool>(
      valueListenable: settings.badgeAccentListenable,
      builder: (BuildContext context, bool badgeAccent, Widget? child) =>
          _pill(palette, badgeAccent),
    );
  }

  Widget _pill(AppPalette palette, bool badgeAccent) {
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
  const PosterLanguagePill({
    super.key,
    required this.label,
    this.compact = false,
  });

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = AppSettingsScope.maybeRead(context);
    if (settings == null) return _pill(palette, true);
    return ValueListenableBuilder<bool>(
      valueListenable: settings.badgeAccentListenable,
      builder: (BuildContext context, bool badgeAccent, Widget? child) =>
          _pill(palette, badgeAccent),
    );
  }

  Widget _pill(AppPalette palette, bool badgeAccent) {
    return Container(
      constraints: BoxConstraints(maxWidth: compact ? 64 : 72),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 2 : 3,
      ),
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
          fontSize: compact ? 8 : null,
          letterSpacing: compact ? 0.2 : null,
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
    this.compact = false,
    this.autoScan = true,
  });

  final MediaTitle mediaTitle;
  final ContentType type;
  final String? chosenLanguage;
  final bool enabled;

  /// Smaller pill for list thumbnails such as Search rows.
  final bool compact;

  /// Whether this badge may start a new installed-source sweep. Search rows
  /// keep this off to stay instant; they still read evidence that Home or the
  /// detail page already recorded.
  final bool autoScan;

  @override
  State<PosterLanguageBadge> createState() => _PosterLanguageBadgeState();
}

class _PosterLanguageBadgeState extends State<PosterLanguageBadge> {
  String? _scanLanguage;
  AppSettingsController? _settings;
  String? _contentLanguage;
  static final Set<String> _auditSeen = <String>{};
  static int _auditTotal = 0;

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
    _settings?.removeListener(_onSettingsChanged);
    super.dispose();
  }

  String _effectiveLanguage(AppSettingsController? settings) =>
      (widget.chosenLanguage ?? settings?.contentLanguage ?? '').trim();

  /// Attaches one filtered listener instead of depending on the whole settings
  /// inherited notifier. A grid of posters must not rebuild every badge when
  /// an unrelated preference (volume, theme, companion, ...) changes.
  void _bindSettings(AppSettingsController? settings) {
    if (identical(settings, _settings)) return;
    _settings?.removeListener(_onSettingsChanged);
    _settings = settings;
    settings?.addListener(_onSettingsChanged);
    _contentLanguage = _effectiveLanguage(settings);
    _scanLanguage = null;
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    final String language = _effectiveLanguage(_settings);
    if (language == _contentLanguage) return;
    _contentLanguage = language;
    _scanLanguage = null;
    setState(() {});
    _requestScan();
  }

  void _sourcesChanged() {
    if (!mounted) return;
    _scanLanguage = null;
    _requestScan();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindSettings(AppSettingsScope.maybeRead(context));
    _requestScan();
  }

  @override
  void didUpdateWidget(covariant PosterLanguageBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaTitle.id != widget.mediaTitle.id ||
        oldWidget.type != widget.type ||
        oldWidget.enabled != widget.enabled ||
        oldWidget.autoScan != widget.autoScan ||
        oldWidget.chosenLanguage != widget.chosenLanguage) {
      _scanLanguage = null;
      _requestScan();
    }
  }

  void _requestScan() {
    if (!widget.enabled) return;
    if (!languageBadgesSupported(widget.type) ||
        languageBadgesSuppressedFor(widget.mediaTitle)) {
      return;
    }
    final AppSettingsController? settings = AppSettingsScope.maybeRead(context);
    if (settings == null) return;
    _bindSettings(settings);
    // The MovieBox Hindi index is global, not per-title. Every poster — Home,
    // Search or a list row — may start one silent harvest; later builds are a
    // stale-check no-op. This runs even for `autoScan: false` rows so a cold
    // Search screen does not stay badge-less until Home is visited.
    unawaited(MovieBoxHindiIndex.forSettings(settings).refreshIfStale());
    final String language = _effectiveLanguage(settings);
    _contentLanguage = language;
    if (!widget.autoScan) {
      // Diagnostic build only: sweep the visible Search row silently so the
      // audit can tell a matching miss from a title MovieBox really lacks.
      if (!kLanguageAuditEnabled ||
          language.isEmpty ||
          language == _scanLanguage) {
        return;
      }
      _scanLanguage = language;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          SourceLanguageDetector.forSettings(settings).scan(
            widget.mediaTitle,
            widget.type,
            language: language,
            visible: false,
          ),
        );
      });
      return;
    }
    // The first sweep is for the language that was selected when the poster
    // appeared. If the setting changes while it is on screen, sweep again for
    // the new language instead of trusting the old result.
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
    // Reading types never carry audio badges, and TMDB titles have no
    // dub/subtitle data to badge (A6-D10). Skip the store listener entirely.
    if (!languageBadgesSupported(widget.type) ||
        languageBadgesSuppressedFor(widget.mediaTitle)) {
      return const SizedBox.shrink();
    }
    final AppSettingsController? scopeSettings =
        AppSettingsScope.maybeRead(context);
    if (!identical(scopeSettings, _settings)) {
      _bindSettings(scopeSettings);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _requestScan();
      });
    }
    return ValueListenableBuilder<int>(
      valueListenable: SourceCapabilityStore.revision,
      builder: (BuildContext context, int revision, Widget? child) {
        final AppSettingsController? settings =
            AppSettingsScope.maybeRead(context);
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
                ...SourceLanguageIndex(settings).languagesFor(
                  widget.mediaTitle,
                  widget.type,
                ),
              };
        final String? label = posterLanguageBadge(
          widget.mediaTitle,
          widget.type,
          language,
          observedAudio: observed,
        );
        _auditMissing(settings, language, observed, label);
        if (label == null || label.isEmpty) return const SizedBox.shrink();
        return PosterLanguagePill(label: label, compact: widget.compact);
      },
    );
  }

  void _auditMissing(
    AppSettingsController? settings,
    String? language,
    Set<String> observed,
    String? label,
  ) {
    if (!kLanguageAuditEnabled || settings == null) return;
    final String chosen = language?.trim() ?? '';
    if (chosen.isEmpty) return;
    if (languageAvailableFor(
      widget.mediaTitle,
      widget.type,
      chosen,
      observedAudio: observed,
    )) {
      return;
    }
    if (_auditSeen.length > 2000) return;
    final String key =
        '${widget.mediaTitle.id}|${chosen.toLowerCase()}|${label ?? 'none'}';
    if (!_auditSeen.add(key)) return;
    _auditTotal++;
    final String reason = SourceLanguageIndex(settings).auditReason(
      widget.mediaTitle,
      widget.type,
      wanted: chosen,
    );
    final String others =
        observed.isEmpty ? '-' : (observed.toList()..sort()).join(',');
    debugPrint(
      'MOVEXA_BADGE_AUDIT id=${widget.mediaTitle.id} '
      'title="${widget.mediaTitle.title}" '
      'year=${widget.mediaTitle.year} type=${widget.mediaTitle.type} '
      'chosen=$chosen badge=${label ?? 'none'} observed=$others '
      'reason=$reason',
    );
    if (_auditTotal % 50 == 0) {
      debugPrint('MOVEXA_BADGE_AUDIT_SUMMARY audited=$_auditTotal');
    }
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
