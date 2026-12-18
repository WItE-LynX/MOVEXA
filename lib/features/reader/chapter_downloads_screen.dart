import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';

/// S36 - Chapter downloads.
///
/// Local sample download state for one manga or novel title. No file is
/// created and no network request is made. The owning-profile notice mirrors
/// the Phase 3 local-only rule.
class ChapterDownloadsScreen extends StatefulWidget {
  const ChapterDownloadsScreen({super.key, required this.entry});

  final CatalogueEntry entry;

  @override
  State<ChapterDownloadsScreen> createState() => _ChapterDownloadsScreenState();
}

class _ChapterDownloadsScreenState extends State<ChapterDownloadsScreen> {
  late final List<_ChapterTask> _tasks = <_ChapterTask>[
    _ChapterTask(
        number: 1, state: _TaskState.complete, progress: 1, size: '38 MB'),
    _ChapterTask(
        number: 2, state: _TaskState.complete, progress: 1, size: '41 MB'),
    _ChapterTask(
      number: 3,
      state: _TaskState.downloading,
      progress: 0.46,
      size: '18 MB',
    ),
    _ChapterTask(
        number: 4, state: _TaskState.paused, progress: 0.22, size: '9 MB'),
    _ChapterTask(
        number: 5, state: _TaskState.failed, progress: 0.12, size: '5 MB'),
  ];

  Future<void> _delete(_ChapterTask task) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Delete Chapter ${task.number}?',
      message: 'The partial file and its entry are removed. This cannot be '
          'undone from the Recycle Bin because downloads are not library '
          'items.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _tasks.remove(task));
  }

  void _toggle(_ChapterTask task) {
    setState(() {
      switch (task.state) {
        case _TaskState.downloading:
          task.state = _TaskState.paused;
          break;
        case _TaskState.paused:
        case _TaskState.failed:
          task.state = _TaskState.downloading;
          if (task.state == _TaskState.failed) task.progress = 0.12;
          break;
        case _TaskState.complete:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int complete =
        _tasks.where((task) => task.state == _TaskState.complete).length;
    return AppPageScaffold(
      key: const ValueKey<String>('chapter-downloads'),
      title: '${widget.entry.title.title} · Downloads',
      body: _tasks.isEmpty
          ? AppEmptyView(
              icon: Icons.download_done_rounded,
              title: 'No chapter downloads',
              message: 'Downloaded chapters from this title will appear here. '
                  'This screen is local-only in Phase 3.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x2,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                InfoBanner(
                  message: 'Only the local profile that created these entries '
                      'can open them. Files never transfer between devices and '
                      'nothing is fetched from the network in Phase 3.',
                ),
                Row(
                  children: <Widget>[
                    MetaPill(
                      label: '$complete complete',
                      color: palette.success,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    MetaPill(
                      label: '${_tasks.length} entries',
                      icon: Icons.folder_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x4),
                for (final _ChapterTask task in _tasks)
                  _TaskRow(
                    key: ValueKey<String>('chapter-task-${task.number}'),
                    task: task,
                    onToggle: () => _toggle(task),
                    onDelete: () => _delete(task),
                  ),
                const SizedBox(height: AppSpacing.x4),
                Text(
                  'No expiry model is approved. Entries stay until you remove '
                  'them.',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
    );
  }
}

enum _TaskState { downloading, paused, complete, failed }

class _ChapterTask {
  _ChapterTask({
    required this.number,
    required this.state,
    required this.progress,
    required this.size,
  });

  final int number;
  _TaskState state;
  double progress;
  final String size;

  String get stateLabel {
    switch (state) {
      case _TaskState.downloading:
        return 'Downloading';
      case _TaskState.paused:
        return 'Paused';
      case _TaskState.complete:
        return 'Downloaded';
      case _TaskState.failed:
        return 'Failed';
    }
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  final _ChapterTask task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = switch (task.state) {
      _TaskState.complete => palette.success,
      _TaskState.failed => palette.danger,
      _TaskState.paused => palette.warning,
      _TaskState.downloading => palette.accent,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x2),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x3,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surface2,
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Text('${task.number}', style: AppText.listTitle),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Chapter ${task.number}',
                        style: AppText.rowLabel,
                      ),
                    ),
                    MetaPill(label: task.stateLabel, color: tone),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: task.progress,
                    minHeight: AppSizes.progressTrack,
                    backgroundColor: palette.surface2,
                    color: tone,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  '${task.size} · local sample',
                  style: AppText.listSubtitle,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          if (task.state != _TaskState.complete)
            IconButton(
              tooltip:
                  task.state == _TaskState.downloading ? 'Pause' : 'Resume',
              onPressed: onToggle,
              icon: Icon(
                task.state == _TaskState.downloading
                    ? Icons.pause_rounded
                    : task.state == _TaskState.failed
                        ? Icons.refresh_rounded
                        : Icons.play_arrow_rounded,
              ),
            ),
          IconButton(
            key: ValueKey<String>('chapter-delete-${task.number}'),
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: palette.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
