import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/state_views.dart';
import '../downloads/download_playback.dart';
import '../downloads/download_service.dart';

/// S07 - Downloads.
///
/// Real HTTP downloads grouped by content type and then by title. The list is
/// made of title folders; opening one shows the large hero poster and every
/// downloaded episode/chapter inside, matching the title detail page.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, this.initialType});

  final ContentType? initialType;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  static const List<ContentType> _sections = <ContentType>[
    ContentType.movieTv,
    ContentType.anime,
    ContentType.manga,
    ContentType.novel,
  ];

  @override
  void initState() {
    super.initState();
    unawaited(DownloadService.instance.load());
  }

  void _open(DownloadTask item) {
    unawaited(openDownloadedEpisode(context, item));
  }

  void _openFolder(ContentType type, String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DownloadFolderScreen(type: type, title: title),
      ),
    );
  }

  Future<void> _remove(DownloadTask item) =>
      _confirmRemoveDownload(context, item);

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
          final int completed = tasks
              .where((DownloadTask task) =>
                  task.status == DownloadStatus.completed)
              .length;
          return CustomScrollView(
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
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
                              completed == tasks.length
                                  ? '${tasks.length} download'
                                      '${tasks.length == 1 ? '' : 's'} · saved '
                                      'in app storage'
                                  : '$completed of ${tasks.length} downloaded '
                                      '· saved in app storage',
                              style: AppText.listSubtitle,
                            ),
                          ],
                        ),
                      ),
                      MetaPill(
                        label: '$completed',
                        icon: Icons.download_done_rounded,
                        color: palette.accent,
                      ),
                    ],
                  ),
                ),
              ),
              if (tasks.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyView(
                    icon: Icons.download_for_offline_outlined,
                    title: 'No downloads yet',
                    message: 'Open a title, choose a download link and its '
                        'episode will appear here under Movies/Series, Anime, '
                        'Manga or Novels.',
                  ),
                )
              else
                for (final ContentType type in _sections)
                  SliverToBoxAdapter(
                    child: _TypeSection(
                      type: type,
                      tasks: tasks
                          .where(
                              (DownloadTask task) => task.contentType == type)
                          .toList(growable: false),
                      onOpen: _open,
                      onRemove: _remove,
                      onOpenFolder: _openFolder,
                    ),
                  ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSizes.shellBottomInset),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _confirmRemoveDownload(
  BuildContext context,
  DownloadTask item,
) async {
  final bool confirmed = await showAppDialog(
    context,
    title: 'Remove download?',
    message: 'The saved file and its entry are removed. This does not '
        'affect My List.',
    confirmLabel: 'Remove',
    destructive: true,
  );
  if (!confirmed) return;
  await DownloadService.instance.remove(item);
}

class _TypeSection extends StatelessWidget {
  const _TypeSection({
    required this.type,
    required this.tasks,
    required this.onOpen,
    required this.onRemove,
    required this.onOpenFolder,
  });

  final ContentType type;
  final List<DownloadTask> tasks;
  final ValueChanged<DownloadTask> onOpen;
  final ValueChanged<DownloadTask> onRemove;
  final void Function(ContentType type, String title) onOpenFolder;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<_TitleFolder> folders = _folders(tasks);
    final int completed = tasks
        .where((DownloadTask task) => task.status == DownloadStatus.completed)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            key: ValueKey<String>('download-section-${type.name}'),
            children: <Widget>[
              Icon(type.icon, size: AppSizes.iconSmall, color: palette.accent),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  type.label,
                  style: AppText.railTitle.copyWith(fontSize: 17),
                ),
              ),
              Text(
                tasks.isEmpty
                    ? 'No downloads'
                    : '$completed/${tasks.length} ready',
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          if (folders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x3,
                vertical: AppSpacing.x3,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: palette.divider),
              ),
              child: Text(
                'Nothing downloaded for ${type.label} yet.',
                style: AppText.listSubtitle,
              ),
            )
          else
            for (final _TitleFolder folder in folders)
              _TitleFolderCard(
                key: ValueKey<String>(
                  'download-folder-${type.name}-${folder.title}',
                ),
                type: type,
                folder: folder,
                onOpenFolder: () => onOpenFolder(type, folder.title),
              ),
        ],
      ),
    );
  }

  List<_TitleFolder> _folders(List<DownloadTask> tasks) {
    final Map<String, List<DownloadTask>> grouped =
        <String, List<DownloadTask>>{};
    final List<String> order = <String>[];
    for (final DownloadTask task in tasks) {
      final String key = task.titleKey;
      if (!grouped.containsKey(key)) order.add(key);
      grouped.putIfAbsent(key, () => <DownloadTask>[]).add(task);
    }
    return <_TitleFolder>[
      for (final String title in order)
        _TitleFolder(title: title, tasks: grouped[title]!),
    ];
  }
}

class _TitleFolder {
  const _TitleFolder({required this.title, required this.tasks});

  final String title;
  final List<DownloadTask> tasks;

  String? get posterUrl {
    for (final DownloadTask task in tasks) {
      final String? url = task.posterUrl;
      if (url != null && url.isNotEmpty) return url;
    }
    return null;
  }

  int get completed => tasks
      .where((DownloadTask task) => task.status == DownloadStatus.completed)
      .length;

  int get active => tasks
      .where((DownloadTask task) =>
          task.status == DownloadStatus.downloading ||
          task.status == DownloadStatus.queued)
      .length;

  int get bytes => tasks.fold<int>(
        0,
        (int sum, DownloadTask task) =>
            sum +
            (task.status == DownloadStatus.completed
                ? task.receivedBytes
                : task.downloadedBytes),
      );

  double get progress {
    if (tasks.isEmpty) return 0;
    return tasks.fold<double>(
          0,
          (double sum, DownloadTask task) => sum + task.progress,
        ) /
        tasks.length;
  }
}

/// The compact folder row on the Downloads list. The poster and the title are
/// one tap target: both enter the title folder.
class _TitleFolderCard extends StatelessWidget {
  const _TitleFolderCard({
    super.key,
    required this.type,
    required this.folder,
    required this.onOpenFolder,
  });

  final ContentType type;
  final _TitleFolder folder;
  final VoidCallback onOpenFolder;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? poster = folder.posterUrl;
    final bool downloading = folder.active > 0;
    final String subtitle = downloading
        ? 'Downloading ${folder.active} · '
            '${(folder.progress * 100).round()}% · '
            '${DownloadTask.bytes(folder.bytes)}'
        : '${folder.completed}/${folder.tasks.length} '
            '${type.unitPlural.toLowerCase()} · '
            '${DownloadTask.bytes(folder.bytes)}';
    return Semantics(
      button: true,
      label: 'Open ${folder.title} downloads',
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.x3),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onOpenFolder,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x3),
              child: Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.small),
                    child: SizedBox(
                      key: ValueKey<String>(
                        'download-folder-poster-${type.name}-${folder.title}',
                      ),
                      width: 58,
                      height: 80,
                      child: poster == null || poster.trim().isEmpty
                          ? _PosterFallback(type: type, title: folder.title)
                          : Image.network(
                              poster,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _PosterFallback(
                                  type: type, title: folder.title),
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          folder.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: downloading
                                ? palette.accent
                                : palette.textTertiary,
                          ),
                        ),
                        if (downloading) ...<Widget>[
                          const SizedBox(height: AppSpacing.x2),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value:
                                  folder.progress == 0 ? null : folder.progress,
                              minHeight: 3,
                              backgroundColor: palette.surface2,
                              color: palette.accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: palette.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.type, required this.title});

  final ContentType type;
  final String title;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<Color> colors = AppColors.posterGradients[
        title.hashCode.abs() % AppColors.posterGradients.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(type.icon, color: palette.textPrimary, size: 22),
      ),
    );
  }
}

/// One title's download folder: a detail-page-style hero with the large main
/// poster and the downloaded episodes beneath it.
class DownloadFolderScreen extends StatefulWidget {
  const DownloadFolderScreen({
    super.key,
    required this.type,
    required this.title,
  });

  final ContentType type;
  final String title;

  @override
  State<DownloadFolderScreen> createState() => _DownloadFolderScreenState();
}

class _DownloadFolderScreenState extends State<DownloadFolderScreen> {
  void _open(DownloadTask item) {
    unawaited(openDownloadedEpisode(context, item));
  }

  Future<void> _remove(DownloadTask item) =>
      _confirmRemoveDownload(context, item);

  void _retry(DownloadTask item) {
    unawaited(DownloadService.instance.retry(item));
  }

  @override
  Widget build(BuildContext context) {
    final DownloadService service = DownloadService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (BuildContext context, Widget? _) {
        final List<DownloadTask> tasks = <DownloadTask>[
          for (final DownloadTask task in service.tasks)
            if (task.contentType == widget.type &&
                task.titleKey == widget.title)
              task,
        ]..sort((DownloadTask a, DownloadTask b) =>
            a.createdAt.compareTo(b.createdAt));
        if (tasks.isEmpty) {
          return AppPageScaffold(
            key: const ValueKey<String>('download-folder-screen'),
            title: widget.title,
            body: AppEmptyView(
              key: const ValueKey<String>('download-folder-empty'),
              icon: Icons.folder_off_outlined,
              title: 'Folder is empty',
              message: 'Every download for this title was removed.',
            ),
          );
        }
        final _TitleFolder folder =
            _TitleFolder(title: widget.title, tasks: tasks);
        return Scaffold(
          key: const ValueKey<String>('download-folder-screen'),
          backgroundColor: AppPalette.of(context).bg,
          body: CustomScrollView(
            slivers: <Widget>[
              SliverAppBar(
                pinned: false,
                stretch: true,
                expandedHeight: AppSizes.detailHeroHeight,
                backgroundColor: AppPalette.of(context).bg,
                surfaceTintColor: AppColors.transparent,
                leading: IconButton(
                  key: const ValueKey<String>('download-folder-back'),
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: _FolderHero(
                    type: widget.type,
                    folder: folder,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    AppSpacing.x4,
                    AppSpacing.pageInset,
                    AppSpacing.x2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: AppSpacing.x2,
                        runSpacing: AppSpacing.x2,
                        children: <Widget>[
                          MetaPill(
                            label: widget.type.label,
                            color: AppPalette.of(context).accent,
                          ),
                          MetaPill(
                            label: '${folder.completed}/${folder.tasks.length} '
                                '${widget.type.unitPlural.toLowerCase()}',
                          ),
                          MetaPill(label: DownloadTask.bytes(folder.bytes)),
                        ],
                      ),
                      if (folder.active > 0) ...<Widget>[
                        const SizedBox(height: AppSpacing.x3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: LinearProgressIndicator(
                            value:
                                folder.progress == 0 ? null : folder.progress,
                            minHeight: 4,
                            backgroundColor: AppPalette.of(context).surface2,
                            color: AppPalette.of(context).accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.x4),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              widget.type.isReading ? 'Chapters' : 'Episodes',
                              style: AppText.railTitle.copyWith(fontSize: 17),
                            ),
                          ),
                          Text(
                            '${folder.tasks.length} saved',
                            style: AppText.caption.copyWith(
                              color: AppPalette.of(context).textTertiary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Container(
                        decoration: BoxDecoration(
                          color: AppPalette.of(context).surface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(
                            color: AppPalette.of(context).divider,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: <Widget>[
                            for (int index = 0;
                                index < folder.tasks.length;
                                index++) ...<Widget>[
                              if (index > 0)
                                Divider(
                                  height: 1,
                                  indent: 52,
                                  endIndent: AppSpacing.x3,
                                  color: AppPalette.of(context).divider,
                                ),
                              _DownloadEpisodeRow(
                                key: ValueKey<String>(
                                  'download-${folder.tasks[index].id}',
                                ),
                                task: folder.tasks[index],
                                posterUrl:
                                    (folder.tasks[index].episodePosterUrl ?? '')
                                            .trim()
                                            .isNotEmpty
                                        ? folder.tasks[index].episodePosterUrl
                                        : folder.posterUrl,
                                fallbackIcon: widget.type.icon,
                                onOpen: () => _open(folder.tasks[index]),
                                onRemove: () => _remove(folder.tasks[index]),
                                onRetry: () => _retry(folder.tasks[index]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: AppSizes.shellBottomInset + AppSpacing.x4,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Detail-page style hero: the folder poster fills the top, a dark gradient
/// keeps the back button and title legible, and the title sits over the art.
class _FolderHero extends StatelessWidget {
  const _FolderHero({required this.type, required this.folder});

  final ContentType type;
  final _TitleFolder folder;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? poster = folder.posterUrl;
    final Widget fallback = _PosterFallback(type: type, title: folder.title);
    return Stack(
      key: const ValueKey<String>('download-folder-hero'),
      fit: StackFit.expand,
      children: <Widget>[
        if (poster == null || poster.trim().isEmpty)
          fallback
        else
          Image.network(
            poster,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) => fallback,
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AppColors.overlaySoft,
                AppColors.overlayMedium,
                AppColors.bg,
              ],
              stops: <double>[0, 0.58, 1],
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.pageInset,
          right: AppSpacing.pageInset,
          bottom: AppSpacing.x4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                type.label.toUpperCase(),
                style: AppText.overline.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                folder.title,
                key: const ValueKey<String>('download-folder-title'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.headline.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                '${folder.completed}/${folder.tasks.length} '
                '${type.unitPlural.toLowerCase()} ready',
                style: AppText.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DownloadEpisodeRow extends StatelessWidget {
  const _DownloadEpisodeRow({
    super.key,
    required this.task,
    required this.onOpen,
    required this.onRemove,
    required this.onRetry,
    this.posterUrl,
    this.fallbackIcon = Icons.download_rounded,
  });

  final DownloadTask task;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onRetry;

  /// The title folder's poster, repeated beside each episode so the row still
  /// reads as part of the folder when it scrolls.
  final String? posterUrl;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool complete = task.status == DownloadStatus.completed;
    final bool active = task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.queued;
    final Color tone = switch (task.status) {
      DownloadStatus.completed => palette.success,
      DownloadStatus.failed => palette.danger,
      DownloadStatus.cancelled => palette.warning,
      DownloadStatus.queued => palette.textTertiary,
      DownloadStatus.downloading => palette.accent,
    };
    final Widget poster = posterUrl == null || posterUrl!.trim().isEmpty
        ? Container(
            color: palette.surface2,
            child: Icon(
              fallbackIcon,
              size: 18,
              color: palette.textTertiary,
            ),
          )
        : Image.network(
            posterUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: palette.surface2,
              child: Icon(
                fallbackIcon,
                size: 18,
                color: palette.textTertiary,
              ),
            ),
          );
    return InkWell(
      onTap: complete ? onOpen : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x3,
          AppSpacing.x2,
          AppSpacing.x2,
          AppSpacing.x2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.small),
              child: SizedBox(width: 36, height: 50, child: poster),
            ),
            const SizedBox(width: AppSpacing.x2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    task.episodeKey,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowLabel,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    <String>[
                      if (task.quality != null && task.quality!.isNotEmpty)
                        task.quality!,
                      if (task.language != null && task.language!.isNotEmpty)
                        task.language!,
                      task.provider,
                      task.sizeLabel,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                  if (active) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        key: ValueKey<String>('download-progress-${task.id}'),
                        value: task.progress == 0 ? null : task.progress,
                        minHeight: AppSizes.progressTrack,
                        backgroundColor: palette.surface2,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      task.statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: palette.textTertiary,
                        fontSize: 10.5,
                      ),
                    ),
                  ] else if (!complete)
                    Text(
                      task.statusLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: tone),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.x1),
            // The completed tick sits at the trailing edge, with the row menu
            // after it, so the download state is readable at a glance.
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                complete
                    ? Icons.check_circle_rounded
                    : active
                        ? Icons.downloading_rounded
                        : Icons.error_outline_rounded,
                key: complete
                    ? ValueKey<String>('download-tick-${task.id}')
                    : null,
                size: 20,
                color: tone,
              ),
            ),
            if (task.status == DownloadStatus.failed)
              IconButton(
                key: ValueKey<String>('download-retry-${task.id}'),
                tooltip: 'Retry download',
                visualDensity: VisualDensity.compact,
                onPressed: onRetry,
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: palette.accent,
                ),
              ),
            if (!complete)
              IconButton(
                tooltip: 'Cancel download',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: palette.textTertiary,
                ),
              )
            else
              PopupMenuButton<String>(
                key: ValueKey<String>('download-menu-${task.id}'),
                tooltip: 'Download actions',
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: palette.textTertiary,
                ),
                onSelected: (String value) {
                  if (value == 'play') {
                    onOpen();
                  } else if (value == 'remove') {
                    onRemove();
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'play',
                    child: Text('Play'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'remove',
                    child: Text('Remove download'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
