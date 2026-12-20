import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'source_auto_resolve.dart';

/// Status card for the detail page's source sweep.
///
/// It is deliberately small: Auto Resolve runs while the page is open, and the
/// viewer should be able to see which source is being asked and stop a slow
/// sweep without leaving the title.
class SourceAutoResolveCard extends StatelessWidget {
  const SourceAutoResolveCard({
    super.key,
    required this.state,
    this.onRetry,
    this.onCancel,
  });

  final SourceAutoResolveState state;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool matched = state.status == SourceAutoResolveStatus.matched;
    final bool failed = state.status == SourceAutoResolveStatus.failed;
    final bool searching = state.isSearching;
    final Color tone = failed
        ? palette.danger
        : matched
            ? palette.accent
            : palette.textSecondary;
    final IconData icon = matched
        ? Icons.check_circle_outline_rounded
        : searching
            ? Icons.auto_awesome_rounded
            : Icons.travel_explore_rounded;

    return Container(
      key: const ValueKey<String>('detail-auto-resolve'),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: matched
              ? palette.accent.withValues(alpha: 0.35)
              : palette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Icon(icon, size: 18, color: tone),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Auto Resolve', style: AppText.rowLabel),
                    const SizedBox(height: 2),
                    Text(
                      _statusLine(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (searching && onCancel != null)
                TextButton(
                  key: const ValueKey<String>('detail-auto-resolve-cancel'),
                  onPressed: onCancel,
                  child: const Text('Stop'),
                )
              else if (!searching && onRetry != null)
                IconButton(
                  key: const ValueKey<String>('detail-auto-resolve-retry'),
                  tooltip: matched ? 'Search again' : 'Try again',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                ),
            ],
          ),
          if (searching) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                minHeight: 3,
                color: palette.accent,
                backgroundColor: palette.surface2,
              ),
            ),
          ],
          if (matched) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Text(
              _matchDetail(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
          if (failed) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey<String>('detail-auto-resolve-failed-retry'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Try again'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _statusLine() {
    final SourceAutoMatch? match = state.match;
    switch (state.status) {
      case SourceAutoResolveStatus.idle:
        return state.candidates == 0
            ? 'Checking installed sources…'
            : 'Ready to search ${state.candidates} installed '
                'source${state.candidates == 1 ? '' : 's'}.';
      case SourceAutoResolveStatus.searching:
        final SourceResolveProgress? progress = state.progress;
        if (progress == null) {
          return state.candidates == 0
              ? 'Checking installed sources…'
              : 'Searching ${state.candidates} installed '
                  'source${state.candidates == 1 ? '' : 's'}…';
        }
        return 'Searching ${progress.current} of ${progress.total} · '
            '${progress.sourceName}…';
      case SourceAutoResolveStatus.matched:
        return match == null
            ? 'Matched an installed source.'
            : 'Found “${match.result.name}” on ${match.source.name}.';
      case SourceAutoResolveStatus.failed:
        return state.failureMessage;
    }
  }

  String _matchDetail() {
    final SourceAutoMatch? match = state.match;
    if (match == null) return '';
    final int count = match.media?.episodes.length ?? 0;
    if (count == 0) {
      return 'Play opens this source. Episode data is loading.';
    }
    return '$count episode${count == 1 ? '' : 's'} ready · ${match.provider}';
  }
}
