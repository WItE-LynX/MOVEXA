import 'package:flutter/material.dart';

import '../content/rail_catalogue.dart';
import '../theme/app_theme.dart';

/// CR-40: the one-line, muted segment chips used under a rail header and on
/// that rail's See All page.
class RailSegmentBar extends StatelessWidget {
  const RailSegmentBar({
    super.key,
    required this.segments,
    required this.selectedId,
    required this.onSelected,
    required this.keyPrefix,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.pageInset,
    ),
    this.centered = false,
  });

  final List<RailSegment> segments;
  final String selectedId;
  final ValueChanged<RailSegment> onSelected;
  final String keyPrefix;
  final EdgeInsetsGeometry padding;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontalInset =
            padding.resolve(Directionality.of(context)).left;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: centered
                  ? (constraints.maxWidth - horizontalInset * 2)
                      .clamp(0.0, double.infinity)
                      .toDouble()
                  : 0,
            ),
            child: Row(
              mainAxisSize:
                  centered ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: centered
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: <Widget>[
                for (final RailSegment segment in segments)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.x2),
                    child: _SegmentChip(
                      key: ValueKey<String>('$keyPrefix-${segment.id}'),
                      label: segment.label,
                      selected: segment.id == selectedId,
                      palette: palette,
                      onTap: () => onSelected(segment),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color border =
        selected ? palette.accent.withValues(alpha: 0.55) : palette.divider;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: selected
                  ? palette.accent.withValues(alpha: 0.14)
                  : palette.surface.withValues(alpha: 0.32),
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppText.caption.copyWith(
                color: selected ? palette.accent : palette.textTertiary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
