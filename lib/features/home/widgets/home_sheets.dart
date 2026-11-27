import 'package:flutter/material.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/navigation/app_route.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_sheet.dart';
import '../models/home_models.dart';

Future<bool> showMediaInfoSheet(
  BuildContext context,
  MediaTitle media, {
  String? status,
}) async {
  final AppPalette palette = AppPalette.of(context);
  final bool? wantsStatus = await showAppSheet<bool>(
    context,
    title: 'Media info',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _MiniPoster(media: media),
            const SizedBox(width: AppSpacing.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(media.title, style: AppText.title),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    '${media.type} · ${media.year} · ${media.episodeLabel}',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: palette.warning,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${media.ratingLabel} / 10',
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        Text(media.synopsis, style: AppText.body),
        const SizedBox(height: AppSpacing.x4),
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x2,
          children: <Widget>[
            for (final String genre in media.genres)
              ActionChip(
                label: Text(genre),
                onPressed: () {
                  Navigator.of(context).pop(false);
                  AppNavigator.push(context, AppRoute.s05Search);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        _InfoRow(
          label: 'Status',
          value: status ?? 'Not in My List',
          onTap: () => Navigator.of(context).pop(true),
        ),
        _InfoRow(label: 'Type', value: media.type),
        _InfoRow(label: 'Year', value: '${media.year}'),
        _InfoRow(label: 'Rating', value: '${media.ratingLabel} / 10'),
        _InfoRow(label: 'Length', value: media.episodeLabel),
        _InfoRow(label: 'Audio', value: media.audio),
        _InfoRow(label: 'Subtitles', value: media.subtitles),
        _InfoRow(label: 'Source', value: media.source),
        const SizedBox(height: AppSpacing.x3),
        Text(
          'Fictional local metadata. No network request was made.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    ),
  );
  return wantsStatus ?? false;
}

Future<String?> showListStatusSheet(
  BuildContext context,
  MediaTitle media, {
  String? currentStatus,
}) {
  const List<String> statuses = <String>[
    'Watching',
    'Plan to watch',
    'Completed',
    'On hold',
    'Dropped',
  ];
  final AppPalette palette = AppPalette.of(context);
  return showAppSheet<String>(
    context,
    title: 'List status',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Choose a status for ${media.title}. This updates the local Phase 1 '
          'list only; no tracker or cloud write is made.',
          style: AppText.body,
        ),
        const SizedBox(height: AppSpacing.x4),
        for (final String status in statuses)
          Semantics(
            button: true,
            selected: status == currentStatus,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                status == currentStatus
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: status == currentStatus
                    ? palette.accent
                    : palette.textTertiary,
              ),
              title: Text(
                status,
                style: AppText.rowLabel,
              ),
              trailing: status == currentStatus
                  ? Icon(Icons.check_rounded, color: palette.accent)
                  : null,
              onTap: () => Navigator.of(context).pop(status),
            ),
          ),
        if (currentStatus != null) ...<Widget>[
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.delete_outline_rounded,
              color: palette.danger,
            ),
            title: Text(
              'Remove from My List',
              style: AppText.headline.copyWith(
                fontSize: AppText.rowLabel.fontSize!,
                color: palette.danger,
              ),
            ),
            onTap: () => Navigator.of(context).pop(''),
          ),
        ],
      ],
    ),
  );
}

class _MiniPoster extends StatelessWidget {
  const _MiniPoster({required this.media});

  final MediaTitle media;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<Color> gradient = AppColors
        .posterGradients[media.artIndex % AppColors.posterGradients.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.poster),
      child: SizedBox(
        width: 88,
        height: 124,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
          ),
          child: Center(
            child: Text(
              media.title.isEmpty ? '?' : media.title.substring(0, 1),
              style: AppText.largeTitle.copyWith(
                fontSize: AppSizes.sheetGlyph,
                color: palette.textPrimary.withValues(alpha: 0.2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 104,
              child: Text(
                label,
                style: AppText.caption.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.body.copyWith(
                  color: palette.textPrimary,
                  fontSize: AppText.rowSubtitle.fontSize!,
                ),
              ),
            ),
            if (onTap != null) ...<Widget>[
              const SizedBox(width: AppSpacing.x1),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.textTertiary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
