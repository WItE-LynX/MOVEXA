import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'source_auto_resolve.dart';
import 'source_models.dart';

/// Actions exposed by the resolver card's three-dot menu.
enum SourceMenuAction { solveCloudflare, signIn, sourceSettings }

/// The source line under the detail page's Play row.
///
/// Zangetsu-style: a rounded bar with the resolver (`Auto Resolve` plus the
/// matched ecosystem/source), a dropdown chevron and a three-dot menu for
/// Cloudflare, sign-in and extension settings. The matched title and the
/// “Wrong title?” action sit just below the bar.
class SourceMatchLine extends StatelessWidget {
  const SourceMatchLine({
    super.key,
    required this.state,
    required this.pinnedSource,
    required this.onPickSource,
    required this.onRetry,
    this.onWrongTitle,
    this.onCancel,
    this.onMenu,
    this.sourceTag,
    this.kind = SourceKind.streaming,
  });

  final SourceAutoResolveState state;
  final SourceEntry? pinnedSource;
  final VoidCallback onPickSource;
  final VoidCallback onRetry;
  final VoidCallback? onWrongTitle;
  final VoidCallback? onCancel;
  final ValueChanged<SourceMenuAction>? onMenu;

  /// `(CS · CineStream)`-style suffix for the resolved source.
  final String? sourceTag;

  /// The content shelf this resolver is searching. Reading shelves say
  /// “chapter” instead of “episode” and explain the built-in reader.
  final SourceKind kind;

  bool get _reading => kind == SourceKind.manga || kind == SourceKind.novel;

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
    final SourceEntry? activeSource = pinnedSource ?? match?.source;
    final String label = pinnedSource?.name ?? 'Auto Resolve';
    final String status = _statusLine();

    return Column(
      key: const ValueKey<String>('detail-auto-resolve'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: matched
                  ? palette.accent.withValues(alpha: 0.28)
                  : palette.divider,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const ValueKey<String>('detail-source-pill'),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    onTap: onPickSource,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            pinnedSource == null
                                ? Icons.auto_awesome_rounded
                                : Icons.dns_rounded,
                            size: 18,
                            color: matched
                                ? palette.accent
                                : palette.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.rowTitle.copyWith(
                                color: palette.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (sourceTag != null &&
                              sourceTag!.trim().isNotEmpty) ...<Widget>[
                            const SizedBox(width: AppSpacing.x1),
                            Flexible(
                              child: Text(
                                sourceTag!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(
                                  color: palette.textTertiary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: palette.textSecondary,
                          ),
                        ],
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
              else if (!searching && !matched)
                IconButton(
                  key: const ValueKey<String>('detail-auto-resolve-retry'),
                  tooltip: failed ? 'Try again' : 'Search again',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                ),
              if (onMenu != null && activeSource != null)
                PopupMenuButton<SourceMenuAction>(
                  key: const ValueKey<String>('detail-source-menu'),
                  tooltip: 'Source actions',
                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                  onSelected: onMenu,
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<SourceMenuAction>>[
                    _menuItem(
                      SourceMenuAction.solveCloudflare,
                      const ValueKey<String>('source-menu-cloudflare'),
                      'Solve Cloudflare',
                    ),
                    _menuItem(
                      SourceMenuAction.signIn,
                      const ValueKey<String>('source-menu-signin'),
                      'Sign in',
                    ),
                    _menuItem(
                      SourceMenuAction.sourceSettings,
                      const ValueKey<String>('source-menu-settings'),
                      'Source settings',
                    ),
                  ],
                ),
            ],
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
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  status,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: matched
                      ? AppText.rowLabel.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        )
                      : AppText.caption.copyWith(
                          color:
                              failed ? palette.danger : palette.textSecondary,
                        ),
                ),
              ),
            ),
            if ((matched || failed) &&
                onWrongTitle != null &&
                state.candidates > 0)
              TextButton(
                key: const ValueKey<String>('detail-wrong-title'),
                onPressed: onWrongTitle,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x1,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: palette.accent,
                ),
                child: const Text('Wrong title?'),
              ),
          ],
        ),
        if (match != null)
          Text(
            _matchDetail(match),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.overline.copyWith(color: palette.textTertiary),
          ),
        if (failed && onWrongTitle == null && state.candidates > 0) ...<Widget>[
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
      ],
    );
  }

  PopupMenuItem<SourceMenuAction> _menuItem(
    SourceMenuAction value,
    Key key,
    String label,
  ) {
    return PopupMenuItem<SourceMenuAction>(
      key: key,
      value: value,
      child: Text(label),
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
            : 'Found “${match.result.name}”';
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
