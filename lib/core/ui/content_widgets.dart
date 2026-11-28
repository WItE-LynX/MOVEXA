import 'package:flutter/material.dart';

import '../content/content_type.dart';
import '../theme/app_theme.dart';
import 'artwork.dart';
import 'state_views.dart';
import '../../features/catalogue/data/mock_catalogue.dart';

/// Pill chips used by Search, My List, Genres and Schedule.
///
/// Height and padding are the kit 35.4 dp chip and 12.2 dp side padding. The
/// selected chip uses the active accent, never a raw colour.
class TypeFilterChips extends StatelessWidget {
  const TypeFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.includeAll = false,
    this.allLabel = 'All',
    this.keys = true,
  });

  final ContentType? selected;
  final ValueChanged<ContentType?> onSelected;
  final bool includeAll;
  final String allLabel;
  final bool keys;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
      child: Row(
        children: <Widget>[
          if (includeAll)
            _FilterChip(
              key: keys ? const ValueKey<String>('type-chip-all') : null,
              label: allLabel,
              selected: selected == null,
              onTap: () => onSelected(null),
            ),
          for (final ContentType type in ContentType.values) ...<Widget>[
            if (includeAll || type != ContentType.values.first)
              const SizedBox(width: AppSizes.chipGap),
            _FilterChip(
              key: keys ? ValueKey<String>('type-chip-${type.name}') : null,
              label: type.shortLabel,
              selected: selected == type,
              onTap: () => onSelected(type),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? palette.accent : palette.surface2,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? palette.accent : palette.divider,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: Container(
            height: AppSizes.chipHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.chipPaddingH,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppText.chipLabel.copyWith(
                color: selected ? palette.onAccent : palette.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact metadata pill: content type, status or "Downloaded".
class MetaPill extends StatelessWidget {
  const MetaPill({
    super.key,
    required this.label,
    this.color,
    this.icon,
  });

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = color ?? palette.textSecondary;
    return Container(
      height: AppSizes.statusPillHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: tone),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.pill.copyWith(color: tone),
            ),
          ),
        ],
      ),
    );
  }
}

/// Poster tile for the 3-column grids in S06, S10 and S11.
///
/// The card is the kit 112 x 167.2 See-all geometry; the grid computes its own
/// width so the three columns fit the page inset on every phone.
class CataloguePoster extends StatelessWidget {
  const CataloguePoster({
    super.key,
    required this.entry,
    this.showTitle = true,
    this.showRating = true,
    this.progress,
    this.saved = false,
    this.selected = false,
    this.statusLabel,
    this.statusColor,
    this.onTap,
    this.onLongPress,
  });

  final CatalogueEntry entry;
  final bool showTitle;
  final bool showRating;
  final double? progress;
  final bool saved;
  final bool selected;

  /// CR-09: when set, the card's meta line becomes a list-status pill.
  final String? statusLabel;
  final Color? statusColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String title = entry.title.title;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '$title, ${entry.contentType.label}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AspectRatio(
            aspectRatio: AppSizes.seeAllPosterWidth /
                AppSizes.seeAllPosterHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.seeAllRadius),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Artwork(
                    artIndex: entry.title.artIndex,
                    seed: title,
                    asset: entry.title.artAsset,
                    glyphSize: AppSizes.posterGlyph,
                    glyphOpacity: 0.16,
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
                      onLongPress: onLongPress,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  if (showRating)
                    Positioned(
                      top: AppSpacing.x2,
                      right: AppSpacing.x2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x1,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.scrim,
                          borderRadius: BorderRadius.circular(
                            AppRadius.badge,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: 10,
                              color: AppColors.rating,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              entry.title.ratingLabel,
                              style: AppText.badge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (saved)
                    Positioned(
                      top: AppSpacing.x2,
                      left: AppSpacing.x2,
                      child: Icon(
                        Icons.bookmark_rounded,
                        size: AppSizes.iconSmall,
                        color: palette.accent,
                      ),
                    ),
                  if (selected)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.22),
                          border: Border.all(
                            color: palette.accent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppSizes.seeAllRadius,
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.x1),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: AppSizes.iconMedium,
                              color: palette.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (progress != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: LinearProgressIndicator(
                        value: progress!.clamp(0, 1).toDouble(),
                        minHeight: AppSizes.progressBarHeight,
                        backgroundColor: palette.surface2,
                        color: palette.accent,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showTitle) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            if (statusLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.x1),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MetaPill(
                    label: statusLabel!,
                    color: statusColor ?? palette.accent,
                  ),
                ),
              )
            else
              Text(
                '${entry.contentType.shortLabel} · ${entry.title.year}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.pill.copyWith(
                  color: palette.textTertiary,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Non-scrolling 3-column poster grid used inside a page ListView.
class PosterGrid extends StatelessWidget {
  const PosterGrid({
    super.key,
    required this.entries,
    this.showTitle = true,
    this.showRating = true,
    this.savedIds = const <String>{},
    this.onOpen,
  });

  final List<CatalogueEntry> entries;
  final bool showTitle;
  final bool showRating;
  final Set<String> savedIds;
  final ValueChanged<CatalogueEntry>? onOpen;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: entries.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSizes.gridSpacing,
        mainAxisSpacing: AppSizes.gridRowSpacing,
        childAspectRatio: 0.47,
      ),
      itemBuilder: (BuildContext context, int index) {
        final CatalogueEntry entry = entries[index];
        return CataloguePoster(
          key: ValueKey<String>('poster-${entry.id}'),
          entry: entry,
          showTitle: showTitle,
          showRating: showRating,
          saved: savedIds.contains(entry.id),
          onTap: onOpen == null ? null : () => onOpen!(entry),
        );
      },
    );
  }
}

/// Shared library row for S06, S07, S08, S36 and S83.
class LibraryRow extends StatelessWidget {
  const LibraryRow({
    super.key,
    required this.entry,
    this.subtitle,
    this.status,
    this.progress,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final CatalogueEntry entry;
  final String? subtitle;
  final String? status;
  final double? progress;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      color: selected
          ? palette.accent.withValues(alpha: 0.10)
          : AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x2,
            vertical: AppSpacing.x2,
          ),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.listThumbRadius),
                child: SizedBox(
                  width: AppSizes.listThumbWidth,
                  height: AppSizes.listThumbHeight,
                  child: Artwork(
                    artIndex: entry.title.artIndex,
                    seed: entry.title.title,
                    asset: entry.title.artAsset,
                    glyphSize: AppSizes.sheetGlyph,
                    glyphOpacity: 0.18,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      entry.title.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.listTitle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle ??
                          '${entry.contentType.label} · ${entry.title.year}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.listSubtitle,
                    ),
                    if (status != null || progress != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.x2),
                      Row(
                        children: <Widget>[
                          if (status != null)
                            MetaPill(
                              label: status!,
                              color: palette.accent,
                            ),
                          if (progress != null) ...<Widget>[
                            if (status != null)
                              const SizedBox(width: AppSpacing.x2),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                child: LinearProgressIndicator(
                                  value: progress!.clamp(0, 1).toDouble(),
                                  minHeight: AppSizes.progressTrack,
                                  backgroundColor: palette.surface2,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            Text(
                              '${(progress! * 100).round()}%',
                              style: AppText.pill.copyWith(
                                color: palette.textTertiary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpacing.x2),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Standard page title row with an optional action.
class PageHeading extends StatelessWidget {
  const PageHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x4,
        AppSpacing.pageInset,
        AppSpacing.x3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppText.title),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppText.listSubtitle.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Vertical list skeleton used while local fixtures settle.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x4,
        AppSpacing.pageInset,
        AppSizes.shellBottomInset,
      ),
      itemCount: rows,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: AppSpacing.x4),
      itemBuilder: (BuildContext context, int index) {
        return const Row(
          children: <Widget>[
            SkeletonBox(
              width: AppSizes.listThumbWidth,
              height: AppSizes.listThumbHeight,
              radius: AppSizes.listThumbRadius,
            ),
            SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SkeletonBox(width: 180, height: 18),
                  SizedBox(height: AppSpacing.x2),
                  SkeletonBox(width: 120, height: 14),
                  SizedBox(height: AppSpacing.x3),
                  SkeletonBox(height: 4),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Local, deterministic "loading" gate so every discovery screen exposes the
/// same loading state without any network request.
class LocalLoader extends StatefulWidget {
  const LocalLoader({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 220),
  });

  final Widget child;
  final Duration delay;

  @override
  State<LocalLoader> createState() => _LocalLoaderState();
}

class _LocalLoaderState extends State<LocalLoader> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const ListSkeleton();
    return widget.child;
  }
}
