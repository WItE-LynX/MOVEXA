import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';

/// S35 - Novel reader.
///
/// Local sample text, immediate font/size/theme changes and saved chapter
/// progress. No translation fetch and no network request.
class NovelReaderScreen extends StatefulWidget {
  const NovelReaderScreen({
    super.key,
    required this.entry,
    this.chapter = 1,
  });

  final CatalogueEntry entry;
  final int chapter;

  @override
  State<NovelReaderScreen> createState() => _NovelReaderScreenState();
}

class _NovelReaderScreenState extends State<NovelReaderScreen> {
  late int _chapter = widget.chapter;
  bool _chrome = true;
  bool _savedEnd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _save(0));
  }

  int get _totalChapters =>
      widget.entry.title.episodes <= 0 ? 1 : widget.entry.title.episodes;

  /// [withinChapter] is 0 at the start and 1 at the end of this chapter.
  void _save(double withinChapter) {
    if (!mounted) return;
    final double percent =
        (((_chapter - 1) + withinChapter.clamp(0, 1)) / _totalChapters)
            .clamp(0, 1)
            .toDouble();
    AppSettingsScope.of(context).recordProgress(
      titleId: widget.entry.id,
      contentType: widget.entry.contentType,
      unit: 'Chapter $_chapter',
      percent: percent,
      chapter: _chapter,
    );
  }

  void _nextChapter() {
    setState(() {
      _chapter += 1;
      _savedEnd = false;
    });
    _save(0);
  }

  void _previousChapter() {
    if (_chapter <= 1) return;
    setState(() {
      _chapter -= 1;
      _savedEnd = false;
    });
    _save(0);
  }

  void _cycleTheme(AppSettingsController settings) {
    final ReaderTheme next = switch (settings.novelTheme) {
      ReaderTheme.dark => ReaderTheme.sepia,
      ReaderTheme.sepia => ReaderTheme.light,
      ReaderTheme.light => ReaderTheme.dark,
    };
    settings.setNovelTheme(next);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final ReaderTheme theme = settings.novelTheme;
    final Color surface = switch (theme) {
      ReaderTheme.dark => AppColors.readerDarkBg,
      ReaderTheme.sepia => AppColors.readerSepiaBg,
      ReaderTheme.light => AppColors.readerLightBg,
    };
    final Color ink = switch (theme) {
      ReaderTheme.dark => AppColors.textPrimary,
      ReaderTheme.sepia => AppColors.readerSepiaText,
      ReaderTheme.light => AppColors.readerLightText,
    };
    final double fontSize = settings.novelFontSize;
    final double lineHeight = settings.novelLineHeight;

    return FullscreenLandscape(
      child: Scaffold(
        key: const ValueKey<String>('novel-reader'),
        backgroundColor: surface,
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _chrome = !_chrome),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification notification) {
                      if (notification.metrics.maxScrollExtent <= 0) {
                        return false;
                      }
                      final double value = notification.metrics.pixels /
                          notification.metrics.maxScrollExtent;
                      if (value > 0.92 && !_savedEnd) {
                        _savedEnd = true;
                        _save(0.95);
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      key: const ValueKey<String>('novel-scroll'),
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.readerPageInset,
                        AppSpacing.x8,
                        AppSizes.readerPageInset,
                        AppSizes.readerBottomBarHeight + AppSpacing.x4,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppSizes.readerMaxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'CHAPTER $_chapter',
                                style: AppText.readerChapter.copyWith(
                                  color: ink.withValues(alpha: 0.60),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.x2),
                              Text(
                                _chapterTitle(_chapter),
                                style: AppText.readerHeading.copyWith(
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.x5),
                              for (int index = 0;
                                  index < 7;
                                  index++) ...<Widget>[
                                Text(
                                  MockReader.novelParagraphs[
                                      (index + _chapter - 1) %
                                          MockReader.novelParagraphs.length],
                                  style: AppText.readerBody.copyWith(
                                    color: ink,
                                    fontSize: fontSize,
                                    height: lineHeight,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.x4),
                              ],
                              const SizedBox(height: AppSpacing.x4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppSpacing.x4),
                                decoration: BoxDecoration(
                                  color: ink.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.card,
                                  ),
                                  border: Border.all(
                                    color: ink.withValues(alpha: 0.16),
                                  ),
                                ),
                                child: Column(
                                  children: <Widget>[
                                    Text(
                                      'End of Chapter $_chapter',
                                      style: AppText.title.copyWith(color: ink),
                                    ),
                                    const SizedBox(height: AppSpacing.x2),
                                    Text(
                                      'Progress is saved locally. The next '
                                      'chapter is a local sample.',
                                      textAlign: TextAlign.center,
                                      style: AppText.body.copyWith(
                                        color: ink.withValues(alpha: 0.70),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.x4),
                                    FilledButton.icon(
                                      key: const ValueKey<String>(
                                        'novel-next-chapter',
                                      ),
                                      onPressed: _nextChapter,
                                      icon: const Icon(
                                        Icons.arrow_forward_rounded,
                                      ),
                                      label: const Text('Next chapter'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _NovelChrome(
                visible: _chrome,
                top: _NovelTop(
                  title: widget.entry.title.title,
                  chapter: _chapter,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                bottom: _NovelBottom(
                  chapter: _chapter,
                  fontSize: fontSize,
                  onPrevious: _chapter <= 1 ? null : _previousChapter,
                  onNext: _nextChapter,
                  onSmaller: () => settings.setNovelFontSize(fontSize - 1),
                  onLarger: () => settings.setNovelFontSize(fontSize + 1),
                  onTheme: () => _cycleTheme(settings),
                  themeLabel: switch (theme) {
                    ReaderTheme.dark => 'Dark',
                    ReaderTheme.sepia => 'Sepia',
                    ReaderTheme.light => 'Light',
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _chapterTitle(int chapter) {
    return MockReader
        .chapterTitles[(chapter - 1) % MockReader.chapterTitles.length];
  }
}

class _NovelChrome extends StatelessWidget {
  const _NovelChrome({
    required this.visible,
    required this.top,
    required this.bottom,
  });

  final bool visible;
  final Widget top;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: AppDurations.fast,
        child: Column(
          children: <Widget>[
            top,
            const Spacer(),
            bottom,
          ],
        ),
      ),
    );
  }
}

class _NovelTop extends StatelessWidget {
  const _NovelTop({
    required this.title,
    required this.chapter,
    required this.onBack,
  });

  final String title;
  final int chapter;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.overlayStrong, AppColors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x2,
        AppSpacing.x2,
        AppSpacing.x4,
        AppSpacing.x5,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowLabel,
                ),
                Text(
                  'Chapter $chapter · Novel',
                  style: AppText.listSubtitle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NovelBottom extends StatelessWidget {
  const _NovelBottom({
    required this.chapter,
    required this.fontSize,
    required this.onPrevious,
    required this.onNext,
    required this.onSmaller,
    required this.onLarger,
    required this.onTheme,
    required this.themeLabel,
  });

  final int chapter;
  final double fontSize;
  final VoidCallback? onPrevious;
  final VoidCallback onNext;
  final VoidCallback onSmaller;
  final VoidCallback onLarger;
  final VoidCallback onTheme;
  final String themeLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.readerBottomBarHeight,
      child: Container(
        key: const ValueKey<String>('novel-bottom-chrome'),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: <Color>[AppColors.overlayHeavy, AppColors.transparent],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x5,
          AppSpacing.x4,
          AppSpacing.x3,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous chapter',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x4,
                  ),
                  child: Text(
                    'Chapter $chapter',
                    style: AppText.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next chapter',
                  onPressed: onNext,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton(
                  tooltip: 'Smaller text',
                  onPressed: onSmaller,
                  icon: const Icon(Icons.text_decrease_rounded),
                ),
                Text(
                  '${fontSize.round()} sp',
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: 'Larger text',
                  onPressed: onLarger,
                  icon: const Icon(Icons.text_increase_rounded),
                ),
                const SizedBox(width: AppSpacing.x3),
                TextButton.icon(
                  key: const ValueKey<String>('novel-theme'),
                  onPressed: onTheme,
                  icon: const Icon(Icons.contrast_rounded, size: 18),
                  label: Text(themeLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
