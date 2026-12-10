import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'source_auto_resolve.dart';
import 'source_models.dart';

/// The source line under the detail page's Play row.
///
/// Zangetsu-style: a source pill on the left, the result the source matched
/// underneath, and “Wrong title?” beside the pill once there is a match to
/// correct. Auto Resolve is the default; a pinned source keeps its name here.
class SourceMatchLine extends StatelessWidget {
  const SourceMatchLine({
    super.key,
    required this.state,
    required this.pinnedSource,
    required this.onPickSource,
    required this.onRetry,
    this.onWrongTitle,
    this.onCancel,
    this.kind = SourceKind.streaming,
  });

  final SourceAutoResolveState state;
  final SourceEntry? pinnedSource;
  final VoidCallback onPickSource;
  final VoidCallback onRetry;
  final VoidCallback? onWrongTitle;
  final VoidCallback? onCancel;

  /// The content shelf this resolver is searching. Reading shelves say
  /// “chapter” instead of “episode” and explain the built-in reader.
  final SourceKind kind;

  bool get _reading =>
      kind == SourceKind.manga || kind == SourceKind.novel;

  String get _shelf => switch (kind) {
        SourceKind.manga => 'manga',
        SourceKind.novel => 'novel',
        SourceKind.streaming => 'streaming',
      };

  String get _unit => _reading ? 'chapter' : 'episode';

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool searching = state.isSearching;
    final bool failed = state.status == SourceAutoResolveStatus.failed;
    final bool matched = state.hasMatch;
    final SourceAutoMatch? match = state.match;
    final String label = pinnedSource?.name ?? 'Auto Resolve';

    return Container(
      key: const ValueKey<String>('detail-auto-resolve'),
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: matched
              ? palette.accent.withValues(alpha: 0.28)
              : palette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Material(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(999),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const ValueKey<String>('detail-source-pill'),
                    onTap: onPickSource,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
                      child: SizedBox(
                        height: 40,
                        child: Row(
                          children: <Widget>[
                            Icon(
                              pinnedSource == null
                                  ? Icons.auto_awesome_rounded
                                  : Icons.dns_rounded,
                              size: 16,
                              color: matched
                                  ? palette.accent
                                  : palette.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.button.copyWith(
                                  color: palette.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: palette.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (searching && onCancel != null)
                TextButton(
                  key: const ValueKey<String>('detail-auto-resolve-cancel'),
                  onPressed: onCancel,
                  child: const Text('Stop'),
                )
              else if (!searching && matched && onWrongTitle != null)
                TextButton(
                  key: const ValueKey<String>('detail-wrong-title'),
                  onPressed: onWrongTitle,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x2,
                    ),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: palette.accent,
                  ),
                  child: const Text('Wrong title?'),
                )
              else if (!searching)
                IconButton(
                  key: const ValueKey<String>('detail-auto-resolve-retry'),
                  tooltip: failed ? 'Try again' : 'Search again',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            _statusLine(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: failed ? palette.danger : palette.textSecondary,
            ),
          ),
          if (searching) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                minHeight: 3,
                color: palette.accent,
                backgroundColor: palette.surface2,
              ),
            ),
          ],
          if (failed &&
              onWrongTitle == null &&
              state.candidates > 0) ...<Widget>[
            const SizedBox(height: AppSpacing.x1),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey<String>('detail-auto-resolve-failed-retry'),
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ),
          ],
          if (match != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              _matchDetail(match),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.overline.copyWith(color: palette.textTertiary),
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
        if (state.candidates == 0) {
          if (_reading) {
            return kind == SourceKind.manga
                ? 'No runnable manga source yet. In Sources, tap each '
                    'installed Mihon source once to download its extension '
                    'file; until then Read opens the built-in sample reader.'
                : 'Novel extension code is metadata-only in this build, so '
                    'Read opens the built-in reader.';
          }
          return 'No installed source can be searched. Add a CloudStream '
              'extension in Sources.';
        }
        return 'Ready to search ${state.candidates} installed '
            '${_reading ? '$_shelf ' : ''}source'
            '${state.candidates == 1 ? '' : 's'}.';
      case SourceAutoResolveStatus.searching:
        final SourceResolveProgress? progress = state.progress;
        if (progress == null) {
          return pinnedSource == null
              ? 'Searching installed sources…'
              : 'Searching ${pinnedSource!.name}…';
        }
        return 'Searching ${progress.current} of ${progress.total} · '
            '${progress.sourceName}…';
      case SourceAutoResolveStatus.matched:
        return match == null
            ? 'Matched an installed source.'
            : 'Found “${match.result.name}” on ${match.source.name}.';
      case SourceAutoResolveStatus.failed:
        if (state.candidates == 0) {
          if (_reading) {
            return kind == SourceKind.manga
                ? 'No runnable manga source yet. In Sources, tap each '
                    'installed Mihon source once to download its extension '
                    'file; until then Read opens the built-in sample reader.'
                : 'Novel extension code is metadata-only in this build, so '
                    'Read opens the built-in reader.';
          }
          return 'No installed source can be searched. Add a CloudStream '
              'extension in Sources.';
        }
        return pinnedSource == null
            ? 'No installed ${_reading ? '$_shelf ' : ''}source matched '
                'this title.'
            : 'No match on ${pinnedSource!.name}.';
    }
  }

  String _matchDetail(SourceAutoMatch match) {
    final int count = match.media?.episodes.length ?? 0;
    if (count == 0) {
      return _reading
          ? 'Chapter data is loading.'
          : 'Play opens this source. Episode data is loading.';
    }
    return '$count $_unit${count == 1 ? '' : 's'} '
        '${_reading ? 'found' : 'ready'} · ${match.provider}';
  }
}
