import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/progress/progress_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/poster_badges.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../library/save_to_list_sheet.dart';
import '../reader/chapter_downloads_screen.dart';
import '../reader/manga_reader_screen.dart';
import '../reader/novel_reader_screen.dart';
import '../library/downloads_screen.dart';
import '../player/local_video_player_screen.dart';
import 'person_screen.dart';
import 'trailer_screen.dart';

/// S29 - Title detail for all four v1 content types.
///
/// The screen is local-only: metadata, episodes and chapters come from the
/// fictional catalogue. Playback, comments, tokens and Premium are later-phase
/// surfaces and are not simulated here.
class TitleDetailScreen extends StatefulWidget {
  const TitleDetailScreen({
    super.key,
    required this.entry,
    this.heroTag,
    this.resumeProgress,
  });

  final CatalogueEntry entry;

  /// Set only when the detail was opened from the Home hero. Enables the
  /// CR-13 shared-element transition without clashing with poster rails.
  final String? heroTag;

  /// CR-28 saved position. The reader resumes at the stored chapter/page and
  /// the primary action becomes `Resume`.
  final ProgressEntry? resumeProgress;

  @override
  State<TitleDetailScreen> createState() => _TitleDetailScreenState();
}

class _TitleDetailScreenState extends State<TitleDetailScreen> {
  int _tab = 0;

  CatalogueEntry get entry => widget.entry;
  ContentType get type => entry.contentType;
  bool get isReading => type.isReading;

  List<String> get _tabs => <String>[
        isReading ? 'Chapters' : 'Episodes',
        'Cast',
        'Relations',
        'Details',
      ];

  Future<void> _toggleList() async {
    final bool changed = await showSaveToListSheet(context, entry);
    if (!mounted || !changed) return;
    setState(() {});
  }

  void _openPrimary() {
    final ProgressEntry? resume = widget.resumeProgress;
    if (type == ContentType.manga) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MangaReaderScreen(
            entry: entry,
            chapter: resume?.chapter ?? 1,
            initialPage: resume?.page ?? 0,
          ),
        ),
      );
      return;
    }
    if (type == ContentType.novel) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NovelReaderScreen(
            entry: entry,
            chapter: resume?.chapter ?? 1,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalVideoPlayerScreen(
          entry: entry,
          title: entry.title.title,
        ),
      ),
    );
  }

  void _openDownload() {
    if (isReading) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChapterDownloadsScreen(entry: entry),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DownloadsScreen(initialType: type),
      ),
    );
  }

  void _openTrailer() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrailerScreen(entry: entry),
      ),
    );
  }

  Future<void> _share() async {
    final String link = 'movexa://title/${entry.id}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    _snack('Local share link copied: $link');
  }

  void _snack(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    if (settings.profileKidsMode && entry.title.adultRated) {
      return AppPageScaffold(
        key: const ValueKey<String>('detail-kids-blocked'),
        title: entry.title.title,
        body: const AppEmptyView(
          icon: Icons.lock_outline_rounded,
          title: 'Not available in Kids Mode',
          message: 'Turn off Kids Mode in Edit profile to see this title.',
        ),
      );
    }
    final bool saved = settings.isSaved(entry.id);
    final List<String> savedLabels = <String>[
      for (final LibraryStatus value in settings.statusesFor(entry.id))
        value.label,
      for (final String id in settings.customListIdsFor(entry.id))
        if (settings.customList(id) != null) settings.customList(id)!.name,
    ];

    return Scaffold(
      key: const ValueKey<String>('detail-screen'),
      backgroundColor: palette.bg,
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: false,
            stretch: true,
            expandedHeight: AppSizes.detailHeroHeight,
            backgroundColor: palette.bg,
            surfaceTintColor: AppColors.transparent,
            leading: IconButton(
              key: const ValueKey<String>('app-page-back'),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('detail-share'),
                tooltip: 'Share',
                onPressed: _share,
                icon: const Icon(Icons.ios_share_rounded),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _Hero(entry: entry, heroTag: widget.heroTag),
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
                  PosterTitleText(
                    mediaTitle: entry.title,
                    type: type,
                    maxLines: 2,
                    style: AppText.detailTitle,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Wrap(
                    spacing: AppSpacing.x3,
                    runSpacing: AppSpacing.x1,
                    children: <Widget>[
                      Text(
                        '${entry.title.year}',
                        style: AppText.detailMeta,
                      ),
                      Text(
                        entry.title.episodeLabel,
                        style: AppText.detailMeta,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.rating,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            entry.title.ratingLabel,
                            style: AppText.detailMeta,
                          ),
                        ],
                      ),
                      Text(
                        entry.title.status,
                        style: AppText.detailMeta,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Wrap(
                    spacing: AppSpacing.x2,
                    runSpacing: AppSpacing.x2,
                    children: <Widget>[
                      MetaPill(label: type.label, color: palette.accent),
                      for (final String genre in entry.title.genres)
                        MetaPill(label: genre),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text(
                    entry.title.synopsis,
                    style: AppText.body,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _Actions(
                    primaryLabel: widget.resumeProgress != null
                        ? 'Resume'
                        : (isReading ? 'Read' : 'Play'),
                    primaryIcon: isReading
                        ? Icons.menu_book_rounded
                        : Icons.play_arrow_rounded,
                    saved: saved,
                    onPrimary: _openPrimary,
                    onList: _toggleList,
                    onDownload: _openDownload,
                  ),
                  if (widget.resumeProgress != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'Saved position: ${widget.resumeProgress!.unit} · '
                      '${(widget.resumeProgress!.percent * 100).round()}%',
                      style: AppText.caption.copyWith(color: palette.accent),
                    ),
                  ],
                  if (!isReading) ...<Widget>[
                    const SizedBox(height: AppSpacing.x3),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('detail-trailer'),
                      onPressed: _openTrailer,
                      icon: const Icon(Icons.movie_filter_outlined, size: 18),
                      label: const Text('Trailer'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x3),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: AppSizes.iconSmall,
                        color: palette.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.x2),
                      Expanded(
                        child: Text(
                          'Local metadata only. Viewing and reading progress '
                          'stays on this device.',
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (savedLabels.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'Saved to My List · ${savedLabels.join(', ')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: palette.accent),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x4),
                  _TabBar(
                    labels: _tabs,
                    selected: _tab,
                    onSelected: (int value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  _TabBody(
                    tab: _tab,
                    entry: entry,
                    onPerson: (MockPerson person) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PersonScreen(person: person),
                        ),
                      );
                    },
                    onRelated: (CatalogueEntry related) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => TitleDetailScreen(entry: related),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.x6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.entry, this.heroTag});

  final CatalogueEntry entry;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    Widget artwork = Artwork(
      artIndex: entry.title.artIndex,
      seed: entry.title.title,
      asset: entry.title.artAsset,
      glyphSize: AppSizes.heroGlyph,
      glyphOpacity: 0.10,
      glyphAlignment: Alignment.topRight,
    );
    if (heroTag != null) {
      artwork = Hero(tag: heroTag!, child: artwork);
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        artwork,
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
              stops: <double>[0, 0.55, 1],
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
                entry.title.tagline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.headline.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                entry.title.type.toUpperCase(),
                style: AppText.overline.copyWith(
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

class _Actions extends StatelessWidget {
  const _Actions({
    required this.primaryLabel,
    required this.primaryIcon,
    required this.saved,
    required this.onPrimary,
    required this.onList,
    required this.onDownload,
  });

  final String primaryLabel;
  final IconData primaryIcon;
  final bool saved;
  final VoidCallback onPrimary;
  final VoidCallback onList;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: FilledButton.icon(
            key: const ValueKey<String>('detail-primary'),
            onPressed: onPrimary,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.detailAction),
            ),
            icon: Icon(primaryIcon, size: AppSizes.iconMedium),
            label: Text(primaryLabel),
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        _ActionButton(
          keyName: 'detail-list',
          icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          label: saved ? 'Saved' : 'My List',
          active: saved,
          onTap: onList,
        ),
        const SizedBox(width: AppSpacing.x2),
        _ActionButton(
          keyName: 'detail-download',
          icon: Icons.download_rounded,
          label: 'Download',
          onTap: onDownload,
        ),
        if (MediaQuery.sizeOf(context).width < 360) ...<Widget>[
          const SizedBox(width: AppSpacing.x2),
          Icon(
            Icons.info_outline_rounded,
            size: AppSizes.iconSmall,
            color: palette.textTertiary,
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.keyName,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String keyName;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Tooltip(
      message: label,
      child: Material(
        color:
            active ? palette.accent.withValues(alpha: 0.16) : palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          key: ValueKey<String>(keyName),
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onTap,
          child: SizedBox(
            width: AppSizes.detailAction,
            height: AppSizes.detailAction,
            child: Icon(
              icon,
              size: AppSizes.iconMedium,
              color: active ? palette.accent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.x4),
        itemBuilder: (BuildContext context, int index) {
          final bool active = index == selected;
          return InkWell(
            key: ValueKey<String>('detail-tab-$index'),
            borderRadius: BorderRadius.circular(AppRadius.small),
            onTap: () => onSelected(index),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: active ? palette.accent : AppColors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                labels[index],
                style: AppText.tabLabel.copyWith(
                  color: active ? palette.accent : palette.textTertiary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TabBody extends StatelessWidget {
  const _TabBody({
    required this.tab,
    required this.entry,
    required this.onPerson,
    required this.onRelated,
  });

  final int tab;
  final CatalogueEntry entry;
  final ValueChanged<MockPerson> onPerson;
  final ValueChanged<CatalogueEntry> onRelated;

  @override
  Widget build(BuildContext context) {
    switch (tab) {
      case 0:
        return _Episodes(entry: entry);
      case 1:
        return _Cast(onPerson: onPerson);
      case 2:
        return _Relations(entry: entry, onRelated: onRelated);
      default:
        return _Details(entry: entry);
    }
  }
}

class _Episodes extends StatelessWidget {
  const _Episodes({required this.entry});

  final CatalogueEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int count = entry.title.episodes;
    final String label = entry.contentType.isReading ? 'Chapter' : 'Episode';
    return Column(
      children: <Widget>[
        for (int index = 0; index < count; index++)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.x2),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                key: ValueKey<String>('detail-unit-${index + 1}'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x3,
                  vertical: 2,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: AppText.listTitle,
                  ),
                ),
                title: Text(
                  '$label ${index + 1}',
                  style: AppText.rowLabel,
                ),
                subtitle: Text(
                  entry.contentType.isReading
                      ? '${18 + index} pages · local sample'
                      : '${24 + (index % 3) * 2} min · local sample',
                  style: AppText.listSubtitle,
                ),
                trailing: Icon(
                  entry.contentType.isReading
                      ? Icons.menu_book_outlined
                      : Icons.play_circle_outline_rounded,
                  color: palette.textTertiary,
                ),
                onTap: () {
                  final int chapter = index + 1;
                  if (entry.contentType.isReading) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => entry.contentType == ContentType.manga
                            ? MangaReaderScreen(
                                entry: entry,
                                chapter: chapter,
                              )
                            : NovelReaderScreen(
                                entry: entry,
                                chapter: chapter,
                              ),
                      ),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LocalVideoPlayerScreen(
                        entry: entry,
                        title: '$label $chapter · ${entry.title.title}',
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Cast extends StatelessWidget {
  const _Cast({required this.onPerson});

  final ValueChanged<MockPerson> onPerson;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      children: <Widget>[
        for (final MockPerson person in MockLibrary.people.take(3))
          ListTile(
            key: ValueKey<String>('detail-person-${person.id}'),
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: palette.surface2,
              child: Text(
                person.name.substring(0, 1),
                style: AppText.listTitle,
              ),
            ),
            title: Text(person.name, style: AppText.rowLabel),
            subtitle: Text(person.role, style: AppText.listSubtitle),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: palette.textTertiary,
            ),
            onTap: () => onPerson(person),
          ),
      ],
    );
  }
}

class _Relations extends StatelessWidget {
  const _Relations({required this.entry, required this.onRelated});

  final CatalogueEntry entry;
  final ValueChanged<CatalogueEntry> onRelated;

  @override
  Widget build(BuildContext context) {
    final bool kidsMode =
        AppSettingsScope.maybeOf(context)?.profileKidsMode ?? false;
    final List<CatalogueEntry> related = MockCatalogue.forType(
      entry.contentType,
      kidsMode: kidsMode,
    )
        .where((title) => title.id != entry.id)
        .take(3)
        .map(
          (title) => CatalogueEntry(
            contentType: entry.contentType,
            title: title,
          ),
        )
        .toList(growable: false);
    return Column(
      children: <Widget>[
        for (final CatalogueEntry relatedEntry in related)
          ListTile(
            key: ValueKey<String>('detail-related-${relatedEntry.id}'),
            contentPadding: EdgeInsets.zero,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.small),
              child: SizedBox(
                width: 44,
                height: 62,
                child: Artwork(
                  artIndex: relatedEntry.title.artIndex,
                  seed: relatedEntry.title.title,
                  glyphSize: 26,
                  glyphOpacity: 0.18,
                ),
              ),
            ),
            title: Text(
              relatedEntry.title.title,
              style: AppText.rowLabel,
            ),
            subtitle: Text(
              '${relatedEntry.title.year} · ${relatedEntry.title.type}',
              style: AppText.listSubtitle,
            ),
            onTap: () => onRelated(relatedEntry),
          ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.entry});

  final CatalogueEntry entry;

  @override
  Widget build(BuildContext context) {
    final List<List<String>> rows = <List<String>>[
      <String>['Canonical ID', entry.id],
      <String>['Type', entry.contentType.label],
      <String>['Year', '${entry.title.year}'],
      <String>['Status', entry.title.status],
      <String>['Audio', entry.title.audio],
      <String>['Subtitles', entry.title.subtitles],
      <String>['Source', entry.title.source],
      <String>['Metadata', 'Local fixture · updated this session'],
    ];
    final AppPalette palette = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x2,
      ),
      child: Column(
        children: <Widget>[
          for (int index = 0; index < rows.length; index++) ...<Widget>[
            if (index > 0) Divider(color: palette.divider, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 104,
                    child: Text(
                      rows[index][0],
                      style: AppText.listSubtitle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[index][1],
                      style: AppText.rowSubtitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
