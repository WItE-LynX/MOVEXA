import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'source_models.dart';
import 'source_widgets.dart';

/// The source picked in [showSourcePickerSheet]. A null [sourceId] means
/// Auto Resolve.
class SourcePickerResult {
  const SourcePickerResult.auto() : sourceId = null;

  const SourcePickerResult.source(this.sourceId);

  final String? sourceId;

  bool get isAuto => sourceId == null;
}

/// Per-title source picker. Mirrors the "Source ▾" pill on the detail page:
/// Auto Resolve at the top, then every installed, runnable source for the
/// title's kind. The choice is local to this title; it never changes the
/// app-wide active source.
Future<SourcePickerResult?> showSourcePickerSheet(
  BuildContext context, {
  required List<SourceEntry> sources,
  String? pinnedSourceId,
  bool includeAuto = true,
  String title = 'Choose source',
  String? emptyMessage,
}) {
  final String noSourcesCopy = emptyMessage ??
      'No installed source can be searched yet. Add a CloudStream '
          'extension in Sources first.';
  final AppPalette palette = AppPalette.of(context);
  return showModalBottomSheet<SourcePickerResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: (BuildContext context) {
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: AppSpacing.x2),
              Center(
                child: Container(
                  width: AppSizes.sheetGrabberWidth,
                  height: AppSizes.sheetGrabberHeight,
                  decoration: BoxDecoration(
                    color: palette.textTertiary.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x4,
                  AppSpacing.x3,
                  AppSpacing.x4,
                  AppSpacing.x1,
                ),
                child: Text(title, style: AppText.headline),
              ),
              if (includeAuto)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x4,
                    0,
                    AppSpacing.x4,
                    AppSpacing.x3,
                  ),
                  child: Text(
                    'Auto Resolve tries every installed source in priority '
                    'order.',
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.x2,
                  ),
                  children: <Widget>[
                    if (includeAuto)
                      _PickerRow(
                        key: const ValueKey<String>('source-picker-auto'),
                        icon: Icons.auto_awesome_rounded,
                        title: 'Auto Resolve',
                        subtitle: 'Try every installed source',
                        selected: pinnedSourceId == null,
                        onTap: () => Navigator.of(context).pop(
                          const SourcePickerResult.auto(),
                        ),
                      ),
                    if (includeAuto && sources.isNotEmpty)
                      const Divider(height: 1, indent: AppSpacing.x4),
                    if (sources.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.x4),
                        child: Text(
                          noSourcesCopy,
                          style: AppText.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      )
                    else
                      for (final SourceEntry source in sources)
                        _PickerRow(
                          key: ValueKey<String>('source-picker-${source.id}'),
                          avatar: SourceAvatar(
                            name: source.name,
                            iconUrl: source.iconUrl,
                            size: 38,
                          ),
                          title: source.name,
                          subtitle: <String>[
                            if (source.language.trim().isNotEmpty)
                              source.language.toUpperCase(),
                            if (source.version.trim().isNotEmpty)
                              source.version,
                            if (source.id == pinnedSourceId) 'Pinned',
                          ].join(' · '),
                          selected: source.id == pinnedSourceId,
                          onTap: () => Navigator.of(context).pop(
                            SourcePickerResult.source(source.id),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
    this.avatar,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x3,
          ),
          child: Row(
            children: <Widget>[
              avatar ??
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Icon(
                      icon ?? Icons.dns_rounded,
                      size: 20,
                      color: palette.accent,
                    ),
                  ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.rowLabel.copyWith(
                        color: selected ? palette.accent : null,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, size: 20, color: palette.accent),
            ],
          ),
        ),
      ),
    );
  }
}
