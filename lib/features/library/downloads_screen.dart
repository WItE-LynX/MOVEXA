import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';

/// S07 - Downloads.
///
/// Local shell only: no network download starts and no file is written. The
/// offline video pipeline is a later phase, so the gate is explained rather
/// than faked.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, this.initialType});

  final ContentType? initialType;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late _DownloadTab _tab = _tabFor(widget.initialType);
  late final List<_DownloadItem> _items = <_DownloadItem>[
    for (final MockDownload download in MockLibrary.downloads)
      _DownloadItem(download),
  ];

  static _DownloadTab _tabFor(ContentType? type) {
    if (type == ContentType.manga) return _DownloadTab.manga;
    if (type == ContentType.novel) return _DownloadTab.novel;
    return _DownloadTab.video;
  }

  List<_DownloadItem> _visible(
    AppSettingsController settings, {
    bool allTabs = false,
  }) {
    return _items.where((item) {
      if (!allTabs && item.tab != _tab) return false;
      if (!settings.profileKidsMode) return true;
      final entry = MockCatalogue.entryFor(item.id);
      return entry == null || !entry.title.adultRated;
    }).toList(growable: false);
  }

  void _toggle(_DownloadItem item) {
    setState(() {
      switch (item.state) {
        case DownloadState.downloading:
          item.state = DownloadState.paused;
          break;
        case DownloadState.paused:
          item.state = DownloadState.downloading;
          break;
        case DownloadState.failed:
          item.state = DownloadState.downloading;
          item.progress = 0.08;
          break;
        case DownloadState.complete:
          break;
      }
    });
  }

  Future<void> _remove(_DownloadItem item) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Remove download?',
      message: 'The local entry and any partial data are removed. This does '
          'not affect My List.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _items.remove(item));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final List<_DownloadItem> visible = _visible(settings);
    final int visibleCount = _visible(settings, allTabs: true).length;
    return AppPageScaffold(
      key: const ValueKey<String>('downloads-screen'),
      title: 'Downloads',
      body: Column(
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
                        '1.3 GB used · 12.4 GB free · no network downloads',
                        style: AppText.listSubtitle,
                      ),
                    ],
                  ),
                ),
                MetaPill(
                  label: '$visibleCount',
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
                      message: 'Downloads created from a title detail page '
                          'appear here. Phase 3 keeps everything local.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageInset,
                        0,
                        AppSpacing.pageInset,
                        AppSpacing.x8,
                      ),
                      children: <Widget>[
                        InfoBanner(
                          message: 'Local download fixtures only. No network '
                              'request, storage permission or purchase is made '
                              'in this build.',
                        ),
                        for (final _DownloadItem item in visible)
                          _DownloadRow(
                            key: ValueKey<String>('download-${item.id}'),
                            item: item,
                            onToggle: () => _toggle(item),
                            onRemove: () => _remove(item),
                          ),
                      ],
                    ),
            ),
          ),
        ],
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

class _DownloadItem {
  _DownloadItem(MockDownload download)
      : id = download.id,
        label = download.label,
        detail = download.detail,
        size = download.size,
        type = download.type,
        tab = download.type == ContentType.manga
            ? _DownloadTab.manga
            : download.type == ContentType.novel
                ? _DownloadTab.novel
                : _DownloadTab.video,
        state = download.state,
        progress = download.progress;

  final String id;
  final String label;
  final String detail;
  final String size;
  final ContentType type;
  final _DownloadTab tab;
  DownloadState state;
  double progress;

  String get title {
    final entry = MockLibrary.downloads
        .where((download) => download.id == id)
        .first
        .entry;
    return entry?.title.title ?? id;
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onRemove,
  });

  final _DownloadItem item;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = switch (item.state) {
      DownloadState.complete => palette.success,
      DownloadState.failed => palette.danger,
      DownloadState.paused => palette.warning,
      DownloadState.downloading => palette.accent,
    };
    return Container(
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
              item.tab == _DownloadTab.video
                  ? Icons.movie_outlined
                  : Icons.menu_book_outlined,
              size: AppSizes.iconMedium,
              color: palette.textSecondary,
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
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowLabel,
                      ),
                    ),
                    MetaPill(
                      label: _label(item.state),
                      color: tone,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.label} · ${item.detail} · ${item.size}',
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
          const SizedBox(width: AppSpacing.x2),
          if (item.state != DownloadState.complete)
            IconButton(
              tooltip: item.state == DownloadState.downloading
                  ? 'Pause'
                  : item.state == DownloadState.failed
                      ? 'Retry'
                      : 'Resume',
              onPressed: onToggle,
              icon: Icon(
                item.state == DownloadState.downloading
                    ? Icons.pause_rounded
                    : item.state == DownloadState.failed
                        ? Icons.refresh_rounded
                        : Icons.play_arrow_rounded,
              ),
            ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              color: palette.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  String _label(DownloadState state) {
    switch (state) {
      case DownloadState.downloading:
        return '${(item.progress * 100).round()}%';
      case DownloadState.paused:
        return 'Paused';
      case DownloadState.complete:
        return 'Downloaded';
      case DownloadState.failed:
        return 'Failed';
    }
  }
}
