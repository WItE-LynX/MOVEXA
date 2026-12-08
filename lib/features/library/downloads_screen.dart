import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../downloads/download_service.dart';
import '../player/local_video_player_screen.dart';

/// S07 - Downloads.
///
/// Shows real HTTP downloads started from an installed extension. Files are
/// written to the app's private documents directory, so no storage permission
/// is needed and removing the app removes its downloads.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, this.initialType});

  final ContentType? initialType;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late _DownloadTab _tab = _tabFor(widget.initialType);

  static _DownloadTab _tabFor(ContentType? type) {
    if (type == ContentType.manga) return _DownloadTab.manga;
    if (type == ContentType.novel) return _DownloadTab.novel;
    return _DownloadTab.video;
  }

  @override
  void initState() {
    super.initState();
    unawaited(DownloadService.instance.load());
  }

  Future<void> _remove(DownloadTask item) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Remove download?',
      message: 'The saved file and its entry are removed. This does not '
          'affect My List.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await DownloadService.instance.remove(item);
  }

  void _open(DownloadTask item) {
    final String? path = item.filePath;
    if (path == null || item.status != DownloadStatus.completed) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalVideoPlayerScreen(
          title: item.name,
          filePath: path,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final DownloadService service = DownloadService.instance;
    return AppPageScaffold(
      key: const ValueKey<String>('downloads-screen'),
      title: 'Downloads',
      body: AnimatedBuilder(
        animation: service,
        builder: (BuildContext context, Widget? _) {
          final List<DownloadTask> tasks = service.tasks;
          final List<DownloadTask> visible = _tab == _DownloadTab.video
              ? tasks
              : const <DownloadTask>[];
          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                  AppSpacing.pageInset,
                  AppSpacing.x3,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Local storage', style: AppText.title),
                          Text(
                            '${tasks.length} download'
                            '${tasks.length == 1 ? '' : 's'} · saved in app '
                            'storage',
                            style: AppText.listSubtitle,
                          ),
                        ],
                      ),
                    ),
                    MetaPill(
                      label: '${visible.length}',
                      icon: Icons.download_done_rounded,
                      color: palette.accent,
                    ),
                  ],
                ),
              ),
              _DownloadTabs(
                selected: _tab,
                onSelected: (_DownloadTab tab) => setState(() => _tab = tab),
              ),
              const SizedBox(height: AppSpacing.x3),
              Expanded(
                child: LocalLoader(
                  child: visible.isEmpty
                      ? AppEmptyView(
                          icon: Icons.download_for_offline_outlined,
                          title: 'No ${_tab.label.toLowerCase()} downloads',
                          message: _tab == _DownloadTab.video
                              ? 'Open an installed source, choose an episode '
                                  'link and tap Download.'
                              : 'Manga and novel downloads are not supported '
                                  'by CloudStream video extensions.',
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageInset,
                            0,
                            AppSpacing.pageInset,
                            AppSpacing.x8,
                          ),
                          children: <Widget>[
                            const InfoBanner(
                              message: 'Downloads use the same extension links '
                                  'as playback. HLS streams are saved as .ts '
                                  'segments; encrypted HLS must be streamed.',
                            ),
                            for (final DownloadTask item in visible)
                              _DownloadRow(
                                key: ValueKey<String>('download-${item.id}'),
                                item: item,
                                onOpen: () => _open(item),
                                onRemove: () => _remove(item),
                              ),
                          ],
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _DownloadTab {
  video('Episodes'),
  manga('Manga'),
  novel('Novels');

  const _DownloadTab(this.label);

  final String label;
}

class _DownloadTabs extends StatelessWidget {
  const _DownloadTabs({required this.selected, required this.onSelected});

  final _DownloadTab selected;
  final ValueChanged<_DownloadTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
      child: Row(
        children: <Widget>[
          for (final _DownloadTab tab in _DownloadTab.values) ...<Widget>[
            if (tab != _DownloadTab.values.first)
              const SizedBox(width: AppSizes.chipGap),
            Material(
              color: selected == tab ? palette.accent : palette.surface2,
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected == tab ? palette.accent : palette.divider,
                ),
              ),
              child: InkWell(
                key: ValueKey<String>('download-tab-${tab.name}'),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                onTap: () => onSelected(tab),
                child: Container(
                  height: AppSizes.chipHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.chipPaddingH,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tab.label,
                    style: AppText.chipLabel.copyWith(
                      color: selected == tab
                          ? palette.onAccent
                          : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onRemove,
  });

  final DownloadTask item;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = switch (item.status) {
      DownloadStatus.completed => palette.success,
      DownloadStatus.failed => palette.danger,
      DownloadStatus.cancelled => palette.warning,
      DownloadStatus.queued => palette.textTertiary,
      DownloadStatus.downloading => palette.accent,
    };
    final bool complete = item.status == DownloadStatus.completed;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: complete ? onOpen : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.x2),
        padding: const EdgeInsets.all(AppSpacing.x3),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.divider),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Icon(
                complete
                    ? Icons.play_circle_outline_rounded
                    : Icons.movie_outlined,
                size: AppSizes.iconMedium,
                color: complete ? palette.accent : palette.textSecondary,
              ),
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
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowLabel,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x2),
                      MetaPill(
                        label: _label(item),
                        color: tone,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    <String>[
                      if (item.quality != null) item.quality!,
                      item.provider,
                      item.sizeLabel,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.listSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: item.progress,
                      minHeight: AppSizes.progressTrack,
                      backgroundColor: palette.surface2,
                      color: tone,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.x1),
            IconButton(
              tooltip: complete ? 'Remove' : 'Cancel download',
              onPressed: onRemove,
              icon: Icon(
                Icons.close_rounded,
                color: palette.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(DownloadTask task) {
    switch (task.status) {
      case DownloadStatus.downloading:
        return task.isHls
            ? '${task.receivedBytes}/${task.totalBytes ?? '?'}'
            : '${(task.progress * 100).round()}%';
      case DownloadStatus.queued:
        return 'Queued';
      case DownloadStatus.completed:
        return 'Downloaded';
      case DownloadStatus.cancelled:
        return 'Cancelled';
      case DownloadStatus.failed:
        return 'Failed';
    }
  }
}
