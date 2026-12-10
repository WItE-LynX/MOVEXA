// Shared chrome for both readers, ported from the Zangetsu reference.
//
// The manga reader and the novel reader deliberately show the SAME floating
// pill bars and the SAME settings-sheet vocabulary, so switching between the
// two never feels like leaving the reader. Pure presentation: callers wire
// every callback through to their own state.

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// One height for every top-bar pill. The round buttons and the centre title
/// pill must match, otherwise the row looks lopsided.
const double kReaderPillHeight = 50;

/// Opaque fill shared by every pill. Slightly lighter than the app background
/// so a pill still reads as a raised surface on a black page.
const Color _kPillFill = Color(0xFF15151B);
const Color _kPillBorder = Color(0x1AFFFFFF);

/// Faint enough to lift the pill off a bright manga page without haloing on a
/// dark one; the border does the rest.
const List<BoxShadow> _kPillShadow = <BoxShadow>[
  BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2)),
];

/// Shared pill surface used by the round buttons, the title pill and the
/// bottom bar so the three can never drift apart.
class ReaderPillSurface extends StatelessWidget {
  const ReaderPillSurface({
    super.key,
    required this.child,
    required this.radius,
    this.padding = EdgeInsets.zero,
    this.onTap,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _kPillFill,
        borderRadius: r,
        border: Border.all(color: _kPillBorder),
        boxShadow: _kPillShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Round icon button in its own pill (back / translate / settings).
class ReaderPillIconButton extends StatelessWidget {
  const ReaderPillIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = kReaderPillHeight,
    this.selected = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Widget button = SizedBox(
      width: size,
      height: size,
      child: ReaderPillSurface(
        radius: size / 2,
        onTap: onTap,
        child: Center(
          child: Icon(
            icon,
            color: selected ? AppColors.accent : Colors.white,
            size: 21,
          ),
        ),
      ),
    );
    // Labelled for TalkBack: an icon-only round button is otherwise an
    // unnamed tap target.
    return tooltip == null
        ? button
        : Tooltip(
            message: tooltip!,
            child: Semantics(button: true, label: tooltip, child: button),
          );
  }
}

/// Centre pill showing the work title and the current chapter/page.
class ReaderTitlePill extends StatelessWidget {
  const ReaderTitlePill({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: '$title, $subtitle',
        child: SizedBox(
          height: kReaderPillHeight,
          child: ReaderPillSurface(
            radius: kReaderPillHeight / 2,
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    height: 1.15,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The single bottom pill. Children are laid out in a row inside it.
class ReaderBottomPill extends StatelessWidget {
  const ReaderBottomPill({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ReaderPillSurface(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// One reader chrome-bar icon button. [enabled] both dims the icon and
/// detaches [onTap] so a disabled button cannot be tapped through.
Widget readerBarButton(
  IconData icon,
  VoidCallback onTap, {
  bool enabled = true,
  Color color = Colors.white,
}) {
  return IconButton(
    icon: Icon(icon, color: enabled ? color : color.withValues(alpha: 0.3)),
    onPressed: enabled ? onTap : null,
  );
}

/// Shared page/chapter progress slider — rounded track, white thumb on the
/// accent colour, matching the player scrubber.
class ReaderSlider extends StatelessWidget {
  const ReaderSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.onChangeStart,
    required this.onChanged,
    this.onChangeEnd,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: AppColors.accent,
        inactiveTrackColor: Colors.white24,
        thumbColor: Colors.white,
        overlayColor: AppColors.accent.withValues(alpha: 0.2),
        trackHeight: 7,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      ),
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        onChangeStart: onChangeStart,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Settings-sheet vocabulary
// ---------------------------------------------------------------------------

/// Rounded/bordered/shadowed sheet container shared by both readers and the
/// global Reader settings page. Open with
/// `showModalBottomSheet(backgroundColor: Colors.transparent,
/// isScrollControlled: true, builder: (_) => readerSheetBody(...))`.
class ReaderSheetShell extends StatelessWidget {
  const ReaderSheetShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final BorderRadius r = BorderRadius.circular(24);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        10,
        0,
        10,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: r,
                    border: Border.all(color: palette.divider),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: 40,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: ClipRRect(borderRadius: r, child: child),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard reader-sheet body: grabber, title, then the rows. The single
/// implementation stops both readers' sheets drifting apart.
Widget readerSheetBody({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<Widget> children,
}) {
  final AppPalette palette = AppPalette.of(context);
  return ReaderSheetShell(
    key: const ValueKey<String>('reader-sheet'),
    child: SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.textTertiary.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(title, style: AppText.headline),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ...children,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget readerSheetSection(String label) {
  return Builder(
    builder: (BuildContext context) {
      final AppPalette palette = AppPalette.of(context);
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(
          label.toUpperCase(),
          style: AppText.caption.copyWith(
            color: palette.textTertiary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      );
    },
  );
}

/// Equal-width option picker for a reader settings sheet. All options live in
/// one rounded, bordered strip; the selected segment fills solid accent.
class ReaderSegmentedControl extends StatelessWidget {
  const ReaderSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.enabled = true,
  });

  final List<({String value, String label})> options;
  final String selected;
  final ValueChanged<String> onSelect;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextStyle labelStyle = AppText.body.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        );
        double natural = 0;
        for (final ({String value, String label}) option in options) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: option.label, style: labelStyle),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          natural += painter.width + 28;
        }
        if (options.length <= 1 || natural <= constraints.maxWidth) {
          return _row(context, options, labelStyle);
        }
        final int mid = (options.length / 2).ceil();
        return Column(
          children: <Widget>[
            _row(context, options.sublist(0, mid), labelStyle),
            const SizedBox(height: 6),
            _row(context, options.sublist(mid), labelStyle),
          ],
        );
      },
    );
  }

  Widget _row(
    BuildContext context,
    List<({String value, String label})> opts,
    TextStyle labelStyle,
  ) {
    final AppPalette palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            children: <Widget>[
              for (int i = 0; i < opts.length; i++) ...<Widget>[
                if (i > 0)
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: palette.divider,
                  ),
                Expanded(child: _segment(context, opts[i], labelStyle)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    ({String value, String label}) option,
    TextStyle labelStyle,
  ) {
    final AppPalette palette = AppPalette.of(context);
    final bool isSelected = option.value == selected;
    return Material(
      color: isSelected ? palette.accent : Colors.transparent,
      child: InkWell(
        onTap: enabled ? () => onSelect(option.value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: labelStyle.copyWith(
              color: isSelected ? Colors.white : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// One setting row inside a reader sheet's grouped card: a small leading icon
/// + label, an optional trailing widget inline, and the row's own control on
/// the line below.
class ReaderSheetRow extends StatelessWidget {
  const ReaderSheetRow({
    super.key,
    required this.icon,
    required this.label,
    this.trailing,
    this.child,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget? trailing;
  final Widget? child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: palette.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (child != null) ...<Widget>[
            const SizedBox(height: 8),
            child!,
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// Groups a section's [ReaderSheetRow]s into one rounded card with a thin
/// divider between each.
class ReaderSheetGroup extends StatelessWidget {
  const ReaderSheetGroup({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<Widget> children = <Widget>[];
    for (int i = 0; i < rows.length; i++) {
      if (i > 0) {
        children.add(Divider(height: 1, thickness: 1, color: palette.divider));
      }
      children.add(rows[i]);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Chapter picker shared by both readers. The title pill opens it, matching
/// the Zangetsu reference where tapping the centre pill jumps to any chapter.
Future<void> showReaderChapterList({
  required BuildContext context,
  required String title,
  required int chapterCount,
  required int currentChapter,
  required ValueChanged<int> onSelect,
  String Function(int chapter)? labelFor,
  String Function(int chapter)? subtitleFor,
  ValueChanged<int>? onDownload,
}) {
  final int count = chapterCount <= 0 ? 1 : chapterCount;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      final AppPalette palette = AppPalette.of(ctx);
      return ReaderSheetShell(
        key: const ValueKey<String>('reader-chapter-list'),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.textTertiary.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(title, style: AppText.headline),
                        ),
                        Text(
                          '$count chapters',
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (int chapter = 1; chapter <= count; chapter++)
                      Material(
                        color: chapter == currentChapter
                            ? palette.accent.withValues(alpha: 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: ValueKey<String>('reader-chapter-$chapter'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            if (chapter != currentChapter) onSelect(chapter);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 34,
                                  child: Text(
                                    '$chapter',
                                    style: AppText.caption.copyWith(
                                      color: chapter == currentChapter
                                          ? palette.accent
                                          : palette.textTertiary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        labelFor?.call(chapter) ??
                                            'Chapter $chapter',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.body.copyWith(
                                          color: chapter == currentChapter
                                              ? palette.accent
                                              : palette.textPrimary,
                                          fontWeight: chapter == currentChapter
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                      if (subtitleFor != null)
                                        Text(
                                          subtitleFor(chapter),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.caption.copyWith(
                                            color: palette.textTertiary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (onDownload != null)
                                  IconButton(
                                    key: ValueKey<String>(
                                      'reader-chapter-download-$chapter',
                                    ),
                                    tooltip: 'Download chapter',
                                    onPressed: () {
                                      Navigator.of(ctx).pop();
                                      onDownload(chapter);
                                    },
                                    icon: Icon(
                                      Icons.download_rounded,
                                      size: 20,
                                      color: palette.textSecondary,
                                    ),
                                  )
                                else if (chapter == currentChapter)
                                  Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: palette.accent,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
