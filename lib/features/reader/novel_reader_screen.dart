import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/player_platform.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../sources/extension_host.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_host.dart';
import 'chapter_html.dart';
import 'reader_chrome.dart';
import 'reader_settings_sheet.dart';

/// S35 - Novel reader.
///
/// Local sample text, live font/size/spacing/theme changes and saved chapter
/// progress. When [sourceMatch] carries real chapters from an installed
/// LNReader or Mangayomi source, each chapter's text is fetched on demand;
/// otherwise the built-in sample text is shown. CR-43 wires every novel
/// preference exposed in Settings.
class NovelReaderScreen extends StatefulWidget {
  const NovelReaderScreen({
    super.key,
    required this.entry,
    this.chapter = 1,
    this.sourceMatch,
  });

  final CatalogueEntry entry;
  final int chapter;

  /// When set, chapters and text come from the matched novel source. Without
  /// it the built-in sample reader keeps working (tests, previews and titles
  /// that have no installed source).
  final SourceAutoMatch? sourceMatch;

  @override
  State<NovelReaderScreen> createState() => _NovelReaderScreenState();
}

class _NovelReaderScreenState extends State<NovelReaderScreen> {
  static const int _paragraphsPerPage = 3;

  final ScrollController _scroll = ScrollController();
  final PageController _paged = PageController();
  late int _chapter = widget.chapter;
  bool _chrome = true;
  bool _savedEnd = false;
  bool _platformApplied = false;
  int _pageIndex = 0;
  double _autoSpeed = 0;
  bool _autoPaged = false;
  Timer? _autoTimer;
  AppSettingsController? _settings;

  /// Chapter text cache keyed by the reader's 1-based chapter number. Only
  /// used when [_hasSourceChapters] is true.
  final Map<int, List<String>> _sourceCache = <int, List<String>>{};
  List<String>? _sourceParagraphs;
  bool _sourceLoading = false;
  String? _sourceError;
  int _sourceGeneration = 0;

  /// Chapters currently laid out in scroll mode. The reader appends the next
  /// chapter inline as the user approaches the end so no tap/button is needed.
  final List<int> _scrollChapters = <int>[];
  int? _scrollLoadingChapter;
  String? _scrollNextError;
  int _scrollAppendGeneration = 0;
  bool _scrollSampleAppendScheduled = false;

  List<ExtensionEpisode> get _sourceEpisodes {
    final ExtensionMedia? media = widget.sourceMatch?.media;
    return media?.episodes ?? const <ExtensionEpisode>[];
  }

  bool get _hasSourceChapters =>
      widget.sourceMatch != null && _sourceEpisodes.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scrollChapters.add(_chapter);
    WidgetsBinding.instance.addPostFrameCallback((_) => _save(0));
    if (_hasSourceChapters) {
      _sourceLoading = true;
      unawaited(_loadSourceChapter(initial: true));
    }
  }

  Future<void> _loadSourceChapter({bool initial = false, bool force = false}) async {
    final SourceAutoMatch? match = widget.sourceMatch;
    if (match == null || !_hasSourceChapters) return;
    final int chapter = _chapter;
    final int generation = ++_sourceGeneration;
    final List<String>? cached = force ? null : _sourceCache[chapter];
    if (cached != null) {
      if (!initial && mounted) {
        setState(() {
          _sourceLoading = false;
          _sourceError = null;
          _sourceParagraphs = cached;
          _pageIndex = 0;
        });
      } else {
        _sourceLoading = false;
        _sourceError = null;
        _sourceParagraphs = cached;
        _pageIndex = 0;
      }
      return;
    }
    if (!initial && mounted) {
      setState(() {
        _sourceLoading = true;
        _sourceError = null;
        _sourceParagraphs = null;
        _pageIndex = 0;
      });
    }
    final List<ExtensionEpisode> episodes = _sourceEpisodes;
    final int index = (chapter - 1).clamp(0, episodes.length - 1).toInt();
    final ExtensionEpisode episode = episodes[index];
    try {
      final String html = await SourceHost.chapterHtml(
        provider: match.provider,
        data: episode.data,
      );
      final List<String> paragraphs = htmlToChapterParagraphs(html);
      _sourceCache[chapter] = paragraphs;
      if (!mounted || generation != _sourceGeneration) return;
      setState(() {
        _sourceLoading = false;
        _sourceError = null;
        _sourceParagraphs = paragraphs;
        _pageIndex = 0;
      });
      if (_paged.hasClients) _paged.jumpToPage(0);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (error) {
      if (!mounted || generation != _sourceGeneration) return;
      setState(() {
        _sourceLoading = false;
        _sourceError = _cleanError(error);
        _sourceParagraphs = null;
      });
    }
  }

  String _cleanError(Object error) {
    final String text = error
        .toString()
        .replaceFirst(RegExp(r'^(Exception|StateError|FormatException):\s*'), '')
        .trim();
    return text.isEmpty ? 'The source did not return any text.' : text;
  }

  List<String> _sampleParagraphsFor(int chapter) => <String>[
        for (int index = 0; index < 7; index++)
          MockReader.novelParagraphs[
              (index + chapter - 1) % MockReader.novelParagraphs.length],
      ];

  List<String> _paragraphsFor(int chapter) {
    if (_hasSourceChapters) {
      return _sourceCache[chapter] ?? const <String>[];
    }
    return _sampleParagraphsFor(chapter);
  }

  /// Paragraphs currently shown. Real chapters use the fetched text (empty
  /// while loading or failed, so the body renders its loading/error card);
  /// samples keep the built-in rotated text.
  List<String> _paragraphs() {
    if (_hasSourceChapters) return _sourceParagraphs ?? const <String>[];
    return _sampleParagraphsFor(_chapter);
  }

  int _pageCountFor(List<String> paragraphs) {
    if (paragraphs.isEmpty) return 1;
    return (paragraphs.length / _paragraphsPerPage).ceil();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController settings = AppSettingsScope.of(context);
    _settings = settings;
    if (!_platformApplied) {
      _platformApplied = true;
      settings.rememberTitle(
        widget.entry.id,
        widget.entry.contentType,
        widget.entry.title.toJson(),
      );
      _applyPlatformSettings();
    }
    _configureAutoScroll(settings);
  }

  /// Applies every device-level novel preference. Called on entry and again
  /// after an in-reader edit so the changes take effect immediately.
  void _applyPlatformSettings() {
    final AppSettingsController? settings = _settings;
    if (settings == null) return;
    unawaited(PlayerPlatform.setKeepScreenOn(
      settings.getPref<bool>('reader.novel.keepScreenOn', true),
    ));
    final double brightness =
        settings.getPref<double>('reader.novel.brightness', 0);
    unawaited(PlayerPlatform.setBrightness(brightness > 0 ? brightness : -1));
    if (settings.getPref<bool>('reader.novel.volumeKeys', false)) {
      unawaited(PlayerPlatform.setVolumeKeysEnabled(true));
      PlayerPlatform.onVolumeKey((bool up) {
        if (!mounted) return;
        _turn(up);
      });
    } else {
      PlayerPlatform.clearVolumeKeyHandler();
      unawaited(PlayerPlatform.setVolumeKeysEnabled(false));
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _scroll.dispose();
    _paged.dispose();
    PlayerPlatform.clearVolumeKeyHandler();
    unawaited(PlayerPlatform.setVolumeKeysEnabled(false));
    unawaited(PlayerPlatform.setBrightness(-1));
    unawaited(PlayerPlatform.setKeepScreenOn(false));
    super.dispose();
  }

  int get _totalChapters {
    if (_hasSourceChapters) return _sourceEpisodes.length;
    return widget.entry.title.episodes <= 0 ? 1 : widget.entry.title.episodes;
  }

  bool get _pagedMode =>
      _settings?.getPref<String>('reader.novel.scrollMode', 'Scroll') ==
      'Paged';

  void _configureAutoScroll(AppSettingsController settings) {
    final double speed = settings.getPref<double>(
      'reader.novel.autoScrollSpeed',
      0,
    );
    final bool paged = _pagedMode;
    if (speed == _autoSpeed && paged == _autoPaged && _autoTimer != null) {
      return;
    }
    _autoSpeed = speed <= 0 ? 0 : speed.clamp(1, 10).toDouble();
    _autoPaged = paged;
    _autoTimer?.cancel();
    _autoTimer = null;
    if (_autoSpeed <= 0) return;
    if (paged) {
      final int seconds = (11 - _autoSpeed).round().clamp(2, 10);
      _autoTimer = Timer.periodic(Duration(seconds: seconds), (_) {
        if (mounted) _turn(true);
      });
    } else {
      _autoTimer = Timer.periodic(const Duration(milliseconds: 60), (_) {
        if (!mounted || !_scroll.hasClients) return;
        final double next = (_scroll.position.pixels + _autoSpeed * 0.35)
            .clamp(0.0, _scroll.position.maxScrollExtent);
        if (next >= _scroll.position.maxScrollExtent) {
          _autoTimer?.cancel();
          _autoTimer = null;
          return;
        }
        _scroll.jumpTo(next);
      });
    }
  }

  void _seek(double fraction) {
    final double value = fraction.clamp(0.0, 1.0);
    if (_pagedMode) {
      final int pages = _pageCountFor(_paragraphs());
      final int target =
          (value * (pages - 1)).round().clamp(0, pages - 1).toInt();
      if (_paged.hasClients) _paged.jumpToPage(target);
      setState(() => _pageIndex = target);
      _save(value);
      return;
    }
    if (!_scroll.hasClients) return;
    if (!_scroll.position.hasContentDimensions) return;
    _scroll.jumpTo(value * _scroll.position.maxScrollExtent);
    _save(value);
  }

  void _turn(bool forward) {
    if (_pagedMode) {
      final int pages = _pageCountFor(_paragraphs());
      final int target = forward ? _pageIndex + 1 : _pageIndex - 1;
      if (target < 0) return;
      if (target >= pages) {
        if (forward) _nextChapter();
        return;
      }
      _paged.animateToPage(
        target,
        duration: AppDurations.normal,
        curve: AppCurves.standard,
      );
      return;
    }
    if (!_scroll.hasClients) return;
    final double viewport = _scroll.position.viewportDimension * 0.82;
    final double target = forward
        ? _scroll.position.pixels + viewport
        : _scroll.position.pixels - viewport;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: AppDurations.normal,
      curve: AppCurves.standard,
    );
  }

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

  void _resetScrollFlow(int chapter) {
    _scrollAppendGeneration++;
    _scrollSampleAppendScheduled = false;
    _scrollChapters
      ..clear()
      ..add(chapter);
    _scrollLoadingChapter = null;
    _scrollNextError = null;
  }

  void _goToChapter(int chapter) {
    setState(() {
      _chapter = chapter;
      _savedEnd = false;
      _pageIndex = 0;
      _sourceParagraphs = null;
      _sourceError = null;
      _sourceLoading = false;
      _resetScrollFlow(chapter);
    });
    if (_paged.hasClients) _paged.jumpToPage(0);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _save(0);
    if (_hasSourceChapters) unawaited(_loadSourceChapter());
  }

  void _nextChapter() {
    if (_hasSourceChapters && _chapter >= _totalChapters) return;
    _goToChapter(_chapter + 1);
  }

  void _previousChapter() {
    if (_chapter <= 1) return;
    _goToChapter(_chapter - 1);
  }

  void _maybeAppendNextScrollChapter() {
    if (!mounted || _pagedMode || _scrollLoadingChapter != null ||
        _scrollNextError != null) {
      return;
    }
    final int last =
        _scrollChapters.isEmpty ? _chapter : _scrollChapters.last;
    final int next = last + 1;
    if (next > _totalChapters) return;
    if (!_hasSourceChapters) {
      if (_scrollSampleAppendScheduled) return;
      _scrollSampleAppendScheduled = true;
      setState(() {
        _scrollChapters.add(next);
        _chapter = next;
        _savedEnd = false;
      });
      // Several scroll notifications can arrive before the appended section
      // is laid out; only one sample chapter is appended per frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollSampleAppendScheduled = false;
      });
      _save(0);
      return;
    }
    final int generation = ++_scrollAppendGeneration;
    final SourceAutoMatch? match = widget.sourceMatch;
    final List<ExtensionEpisode> episodes = _sourceEpisodes;
    if (match == null || episodes.isEmpty) return;
    final int index = (next - 1).clamp(0, episodes.length - 1).toInt();
    final ExtensionEpisode episode = episodes[index];
    setState(() {
      _scrollLoadingChapter = next;
      _scrollNextError = null;
    });
    unawaited(() async {
      try {
        final String html = await SourceHost.chapterHtml(
          provider: match.provider,
          data: episode.data,
        );
        final List<String> paragraphs = htmlToChapterParagraphs(html);
        _sourceCache[next] = paragraphs;
        if (!mounted || generation != _scrollAppendGeneration) return;
        setState(() {
          _scrollChapters.add(next);
          _chapter = next;
          _savedEnd = false;
          _scrollLoadingChapter = null;
          _scrollNextError = null;
        });
        _save(0);
      } catch (error) {
        if (!mounted || generation != _scrollAppendGeneration) return;
        setState(() {
          _scrollLoadingChapter = null;
          _scrollNextError = _cleanError(error);
        });
      }
    }());
  }

  Future<void> _openSettings([ReaderSettingsTab? tab]) {
    final AppSettingsController? settings = _settings;
    if (settings == null) return Future<void>.value();
    return showReaderSettingsSheet(
      context: context,
      settings: settings,
      kind: ReaderSettingsKind.novel,
      initialTab: tab ?? ReaderSettingsTab.general,
      onChanged: () {
        if (!mounted) return;
        _applyPlatformSettings();
        _configureAutoScroll(settings);
        setState(() {});
      },
    );
  }

  Future<void> _openChapters() {
    return showReaderChapterList(
      context: context,
      title: widget.entry.title.title,
      chapterCount: _totalChapters,
      currentChapter: _chapter,
      labelFor: _chapterTitle,
      subtitleFor: _hasSourceChapters ? _chapterSubtitle : null,
      onSelect: (int chapter) {
        if (chapter == _chapter) return;
        _goToChapter(chapter);
      },
    );
  }

  String _chapterTitle(int chapter) {
    if (_hasSourceChapters) {
      final List<ExtensionEpisode> episodes = _sourceEpisodes;
      final int index = (chapter - 1).clamp(0, episodes.length - 1).toInt();
      final String name = episodes[index].name.trim();
      return name.isEmpty ? 'Chapter $chapter' : name;
    }
    return MockReader
        .chapterTitles[(chapter - 1) % MockReader.chapterTitles.length];
  }

  String _chapterSubtitle(int chapter) {
    final List<ExtensionEpisode> episodes = _sourceEpisodes;
    if (chapter < 1 || chapter > episodes.length) return '';
    final String description = episodes[chapter - 1].description?.trim() ?? '';
    return description;
  }

  static final RegExp _rtlCharacters = RegExp(
    r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]',
  );

  TextDirection _textDirection(AppSettingsController settings) {
    final String preference = settings.getPref<String>(
      'reader.novel.textDirection',
      'Auto',
    );
    if (preference == 'Right to left') return TextDirection.rtl;
    if (preference == 'Left to right') return TextDirection.ltr;
    final String text = _paragraphs().take(7).join(' ');
    return _rtlCharacters.hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  TextStyle _bodyStyle(
    AppSettingsController settings,
    Color ink, {
    bool heading = false,
  }) {
    final String family =
        settings.getPref<String>('reader.novel.font', 'System');
    final bool bold = settings.getPref<bool>('reader.novel.bold', false);
    return TextStyle(
      color: ink,
      fontFamily: family == 'System' ? null : family,
      fontSize: heading ? settings.novelFontSize + 4 : settings.novelFontSize,
      height: settings.novelLineHeight,
      fontWeight: bold
          ? (heading ? FontWeight.w800 : FontWeight.w600)
          : (heading ? FontWeight.w700 : FontWeight.w400),
    );
  }

  TextParagraph _paragraph(
    AppSettingsController settings,
    Color ink,
    String text,
    TextDirection direction,
  ) {
    final bool indent =
        settings.getPref<bool>('reader.novel.firstLineIndent', false);
    final bool justify =
        settings.getPref<String>('reader.novel.alignment', 'Left') == 'Justify';
    return TextParagraph(
      text: indent ? '\u3000\u3000$text' : text,
      style: _bodyStyle(settings, ink),
      align: justify ? TextAlign.justify : TextAlign.start,
      spacing: settings.getPref<double>('reader.novel.paragraphSpacing', 0.8),
      direction: direction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    _settings = settings;
    final ReaderTheme theme = settings.novelTheme;
    final Color surface = theme.background;
    final Color ink = theme.foreground;
    final double fontSize = settings.novelFontSize;
    final double margins = settings.getPref<double>('reader.novel.margins', 28);
    final String orientation =
        settings.getPref<String>('reader.novel.orientation', 'Portrait');
    final bool fullscreen =
        settings.getPref<bool>('reader.novel.fullscreen', true);
    final TextDirection direction = _textDirection(settings);
    final bool paged = _pagedMode;
    final List<String> paragraphs = _paragraphs();
    final int pagedPages = _pageCountFor(paragraphs);

    return FullscreenLandscape(
      key: ValueKey<String>('novel-fullscreen-$orientation-$fullscreen'),
      mode: orientation,
      fullscreen: fullscreen,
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
                  child: paged
                      ? _pagedBody(
                          settings,
                          ink,
                          margins,
                          fontSize,
                          direction,
                          paragraphs,
                          pagedPages,
                        )
                      : _scrollBody(
                          settings,
                          ink,
                          margins,
                          fontSize,
                          direction,
                          paragraphs,
                        ),
                ),
              ),
              _NovelChrome(
                visible: _chrome,
                top: _NovelTop(
                  title: widget.entry.title.title,
                  chapter: _chapter,
                  onBack: () => Navigator.of(context).maybePop(),
                  onToggleChrome: () => setState(() => _chrome = false),
                ),
                bottom: _NovelBottom(
                  scroll: _scroll,
                  paged: _paged,
                  pagedPages: pagedPages,
                  pagedPage: _pageIndex,
                  pagedMode: _pagedMode,
                  onSeek: _seek,
                  onPrevious: _chapter <= 1 ? null : _previousChapter,
                  onNext: _nextChapter,
                  onChapters: _openChapters,
                  onReadingMode: () =>
                      _openSettings(ReaderSettingsTab.readingMode),
                  onSmaller: () {
                    settings.setNovelFontSize(fontSize - 1);
                    setState(() {});
                  },
                  onLarger: () {
                    settings.setNovelFontSize(fontSize + 1);
                    setState(() {});
                  },
                  onSettings: () => _openSettings(ReaderSettingsTab.general),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scrollBody(
    AppSettingsController settings,
    Color ink,
    double margins,
    double fontSize,
    TextDirection direction,
    List<String> paragraphs,
  ) {
    final List<int> sections = _scrollChapters.isEmpty
        ? <int>[_chapter]
        : List<int>.of(_scrollChapters);
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification.depth != 0) return false;
        if (notification.metrics.axis != Axis.vertical) return false;
        final ScrollMetrics metrics = notification.metrics;
        if (metrics.maxScrollExtent > 0) {
          final double value = metrics.pixels / metrics.maxScrollExtent;
          if (value > 0.92 && !_savedEnd) {
            _savedEnd = true;
            _save(0.95);
          }
        }
        if (metrics.extentAfter < 600) _maybeAppendNextScrollChapter();
        return false;
      },
      child: SingleChildScrollView(
        key: const ValueKey<String>('novel-scroll'),
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(
          margins,
          AppSpacing.x8,
          margins,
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
                for (int i = 0; i < sections.length; i++)
                  KeyedSubtree(
                    key: ValueKey<String>('novel-section-${sections[i]}'),
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i == sections.length - 1
                            ? 0
                            : AppSpacing.x8,
                      ),
                      child: _chapterColumn(
                        settings,
                        ink,
                        fontSize,
                        direction,
                        chapter: sections[i],
                        paragraphs: _paragraphsFor(sections[i]),
                      ),
                    ),
                  ),
                if (_scrollLoadingChapter != null)
                  Padding(
                    key: const ValueKey<String>('novel-next-loading'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.x4,
                    ),
                    child: Row(
                      children: <Widget>[
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: AppSpacing.x3),
                        Text(
                          'Chapter $_scrollLoadingChapter',
                          style: AppText.caption.copyWith(
                            color: ink.withValues(alpha: 0.60),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_scrollNextError != null)
                  Padding(
                    key: const ValueKey<String>('novel-next-error'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.x3,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Could not load Chapter '
                            '${(_scrollChapters.isEmpty ? _chapter : _scrollChapters.last) + 1}: '
                            '$_scrollNextError',
                            style: AppText.caption.copyWith(
                              color: ink.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _scrollNextError = null);
                            _maybeAppendNextScrollChapter();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pagedBody(
    AppSettingsController settings,
    Color ink,
    double margins,
    double fontSize,
    TextDirection direction,
    List<String> paragraphs,
    int pages,
  ) {
    final bool sourcePending = _hasSourceChapters &&
        (_sourceLoading || _sourceError != null || paragraphs.isEmpty);
    final bool canAdvance = _chapter < _totalChapters;
    return PageView.builder(
      key: const ValueKey<String>('novel-paged'),
      controller: _paged,
      itemCount: pages + (canAdvance ? 1 : 0),
      onPageChanged: (int page) {
        if (page >= pages) {
          _nextChapter();
          return;
        }
        setState(() => _pageIndex = page);
        if (page == pages - 1 && !_savedEnd) {
          _savedEnd = true;
          _save(0.95);
        }
      },
      itemBuilder: (BuildContext context, int page) {
        if (page >= pages) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final int start = page * _paragraphsPerPage;
        final int end = (start + _paragraphsPerPage)
            .clamp(0, paragraphs.length)
            .toInt();
        final Widget content = SingleChildScrollView(
          key: ValueKey<String>('novel-page-$page'),
          padding: EdgeInsets.fromLTRB(
            margins,
            AppSpacing.x8,
            margins,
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
                  if (page == 0) ...<Widget>[
                    Text(
                      'CHAPTER $_chapter',
                      textDirection: direction,
                      style: AppText.readerChapter.copyWith(
                        color: ink.withValues(alpha: 0.60),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      _chapterTitle(_chapter),
                      textDirection: direction,
                      style: _bodyStyle(settings, ink, heading: true),
                    ),
                    const SizedBox(height: AppSpacing.x5),
                  ],
                  if (sourcePending)
                    ..._sourceStatusWidgets(settings, ink, fontSize, direction)
                  else
                    for (int index = start; index < end; index++)
                      _paragraph(
                        settings,
                        ink,
                        paragraphs[index],
                        direction,
                      ).build(fontSize),
                ],
              ),
            ),
          ),
        );
        return _paperPageTurn(page, content);
      },
    );
  }

  /// A light page-fold effect while dragging between novel pages. Off keeps
  /// the plain PageView slide; on tilts the incoming page around its spine.
  Widget _paperPageTurn(int page, Widget child) {
    final bool enabled =
        _settings?.getPref<bool>('reader.novel.pageTurn', true) ?? true;
    if (!enabled) return child;
    return AnimatedBuilder(
      animation: _paged,
      child: child,
      builder: (BuildContext context, Widget? child) {
        if (!_paged.hasClients) return child!;
        final double current = _paged.page ?? _pageIndex.toDouble();
        final double delta = (page - current).clamp(-1.0, 1.0);
        if (delta.abs() < 0.001) return child!;
        final double angle = -delta * 0.32;
        final Alignment alignment =
            delta > 0 ? Alignment.centerLeft : Alignment.centerRight;
        return Transform(
          alignment: alignment,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: Stack(
            fit: StackFit.passthrough,
            children: <Widget>[
              child!,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: 0.18 * delta.abs(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chapterColumn(
    AppSettingsController settings,
    Color ink,
    double fontSize,
    TextDirection direction, {
    required int chapter,
    required List<String> paragraphs,
  }) {
    final bool sourceMissing =
        _hasSourceChapters && !_sourceCache.containsKey(chapter);
    final bool sourcePending = sourceMissing ||
        (_hasSourceChapters && paragraphs.isEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'CHAPTER $chapter',
          textDirection: direction,
          style: AppText.readerChapter.copyWith(
            color: ink.withValues(alpha: 0.60),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          _chapterTitle(chapter),
          textDirection: direction,
          style: _bodyStyle(settings, ink, heading: true),
        ),
        const SizedBox(height: AppSpacing.x5),
        if (sourcePending)
          ..._sourceStatusWidgets(settings, ink, fontSize, direction)
        else
          for (final String paragraph in paragraphs)
            _paragraph(settings, ink, paragraph, direction).build(fontSize),
      ],
    );
  }

  /// Loading, error and empty states shared by scroll and paged modes.
  List<Widget> _sourceStatusWidgets(
    AppSettingsController settings,
    Color ink,
    double fontSize,
    TextDirection direction,
  ) {
    if (_sourceLoading) {
      return <Widget>[
        Padding(
          key: const ValueKey<String>('novel-chapter-loading'),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.x8),
          child: Center(
            child: Column(
              children: <Widget>[
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: ink.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'Loading chapter from '
                  '${widget.sourceMatch?.source.name ?? 'source'}…',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: ink.withValues(alpha: 0.70),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    if (_sourceError != null) {
      return <Widget>[
        Container(
          key: const ValueKey<String>('novel-chapter-error'),
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: ink.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: ink.withValues(alpha: 0.16)),
          ),
          child: Column(
            children: <Widget>[
              Icon(
                Icons.cloud_off_rounded,
                color: ink.withValues(alpha: 0.70),
                size: 28,
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                'Could not load this chapter',
                style: AppText.title.copyWith(color: ink),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                _sourceError!,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: ink.withValues(alpha: 0.70),
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              FilledButton.icon(
                key: const ValueKey<String>('novel-chapter-retry'),
                onPressed: () =>
                    unawaited(_loadSourceChapter(force: true)),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ];
    }
    return <Widget>[
      Padding(
        key: const ValueKey<String>('novel-chapter-empty'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x6),
        child: Text(
          _hasSourceChapters
              ? 'This chapter came back without readable text.'
              : 'This chapter has no text.',
          textDirection: direction,
          style: _bodyStyle(settings, ink),
        ),
      ),
    ];
  }
}

/// Paragraph with the configured spacing. Kept as a small helper so scroll and
/// paged modes share identical text styling.
class TextParagraph {
  const TextParagraph({
    required this.text,
    required this.style,
    required this.align,
    required this.spacing,
    this.direction = TextDirection.ltr,
  });

  final String text;
  final TextStyle style;
  final TextAlign align;
  final double spacing;
  final TextDirection direction;

  Widget build(double fontSize) {
    return Padding(
      padding: EdgeInsets.only(bottom: fontSize * spacing),
      child: Text(
        text,
        textAlign: align,
        textDirection: direction,
        style: style,
      ),
    );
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

const Color _kNovelChrome = Color(0xFF211A38);
const Color _kNovelChromeDeep = Color(0xFF191329);
const Color _kNovelText = Color(0xFFF5F2FF);
const Color _kNovelMuted = Color(0xFFB9B3CC);
const Color _kNovelTrack = Color(0xFF3A3159);

class _NovelTop extends StatelessWidget {
  const _NovelTop({
    required this.title,
    required this.chapter,
    required this.onBack,
    required this.onToggleChrome,
  });

  final String title;
  final int chapter;
  final VoidCallback onBack;
  final VoidCallback onToggleChrome;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey<String>('novel-top-chrome'),
      height: AppSizes.readerTopBarHeight,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: ColoredBox(color: _kNovelChrome)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: <Color>[
                    AppColors.accent.withValues(alpha: 0.38),
                    _kNovelChrome.withValues(alpha: 0.92),
                    _kNovelChromeDeep,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 6, 0),
              child: Row(
                children: <Widget>[
                  IconButton(
                    key: const ValueKey<String>('novel-back'),
                    tooltip: 'Back',
                    onPressed: onBack,
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: _kNovelText,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey<String>('novel-title'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onToggleChrome,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(
                              color: _kNovelText,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Chapter $chapter · Novel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              color: _kNovelMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Center(
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: _kNovelMuted.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: GestureDetector(
              key: const ValueKey<String>('novel-chrome-toggle'),
              behavior: HitTestBehavior.translucent,
              onTap: onToggleChrome,
            ),
          ),
        ],
      ),
    );
  }
}

class _NovelBottom extends StatelessWidget {
  const _NovelBottom({
    required this.scroll,
    required this.paged,
    required this.pagedPages,
    required this.pagedPage,
    required this.pagedMode,
    required this.onSeek,
    required this.onPrevious,
    required this.onNext,
    required this.onChapters,
    required this.onReadingMode,
    required this.onSmaller,
    required this.onLarger,
    required this.onSettings,
  });

  final ScrollController scroll;
  final PageController paged;
  final int pagedPages;
  final int pagedPage;
  final bool pagedMode;
  final ValueChanged<double> onSeek;
  final VoidCallback? onPrevious;
  final VoidCallback onNext;
  final VoidCallback onChapters;
  final VoidCallback onReadingMode;
  final VoidCallback onSmaller;
  final VoidCallback onLarger;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.readerBottomBarHeight,
      child: Container(
        key: const ValueKey<String>('novel-bottom-chrome'),
        decoration: const BoxDecoration(
          color: _kNovelChrome,
          border: Border(top: BorderSide(color: Color(0x22FFFFFF))),
        ),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                _NovelRoundButton(
                  key: const ValueKey<String>('novel-previous-chapter'),
                  icon: Icons.skip_previous_rounded,
                  tooltip: 'Previous chapter',
                  onTap: onPrevious,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[scroll, paged]),
                    builder: (BuildContext context, Widget? child) {
                      final double fraction;
                      final String left;
                      final String right;
                      if (pagedMode) {
                        fraction = pagedPages <= 1
                            ? 0
                            : (pagedPage / (pagedPages - 1)).clamp(0.0, 1.0);
                        left = '${pagedPage + 1}';
                        right = '$pagedPages';
                      } else {
                        final ScrollPosition? position =
                            scroll.hasClients ? scroll.position : null;
                        final double max =
                            position != null && position.hasContentDimensions
                                ? position.maxScrollExtent
                                : 0;
                        fraction = max <= 0
                            ? 0
                            : (position!.pixels / max).clamp(0.0, 1.0);
                        left = '${(fraction * 100).round()}';
                        right = '100';
                      }
                      return _NovelProgressSlider(
                        fraction: fraction,
                        left: left,
                        right: right,
                        onSeek: onSeek,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                _NovelRoundButton(
                  key: const ValueKey<String>('novel-next-chapter'),
                  icon: Icons.skip_next_rounded,
                  tooltip: 'Next chapter',
                  onTap: onNext,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Row(
                children: <Widget>[
                  _NovelTool(
                    key: const ValueKey<String>('novel-chapters'),
                    icon: Icons.format_list_bulleted_rounded,
                    tooltip: 'Chapters',
                    onTap: onChapters,
                  ),
                  _NovelTool(
                    key: const ValueKey<String>('novel-reading-mode'),
                    icon: Icons.public_rounded,
                    tooltip: 'Reading mode',
                    onTap: onReadingMode,
                  ),
                  _NovelTool(
                    key: const ValueKey<String>('novel-smaller-text'),
                    icon: Icons.text_decrease_rounded,
                    tooltip: 'Smaller text',
                    onTap: onSmaller,
                  ),
                  _NovelTool(
                    key: const ValueKey<String>('novel-larger-text'),
                    icon: Icons.text_increase_rounded,
                    tooltip: 'Larger text',
                    onTap: onLarger,
                  ),
                  _NovelTool(
                    key: const ValueKey<String>('novel-settings'),
                    icon: Icons.settings_rounded,
                    tooltip: 'Reader settings',
                    onTap: onSettings,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NovelRoundButton extends StatelessWidget {
  const _NovelRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Material(
          color: onTap == null
              ? _kNovelTrack.withValues(alpha: 0.3)
              : _kNovelTrack.withValues(alpha: 0.7),
          shape: const CircleBorder(
            side: BorderSide(color: Color(0x33FFFFFF)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(
              icon,
              color: onTap == null
                  ? _kNovelMuted.withValues(alpha: 0.4)
                  : _kNovelText,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _NovelTool extends StatelessWidget {
  const _NovelTool({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: Icon(icon, color: _kNovelMuted, size: 24),
        ),
      ),
    );
  }
}

class _NovelProgressSlider extends StatelessWidget {
  const _NovelProgressSlider({
    required this.fraction,
    required this.left,
    required this.right,
    required this.onSeek,
  });

  final double fraction;
  final String left;
  final String right;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('novel-page-slider'),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _kNovelTrack.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 30,
            child: Text(
              left,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: _kNovelText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                void select(double dx) {
                  onSeek((dx / constraints.maxWidth).clamp(0.0, 1.0));
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (TapDownDetails details) =>
                      select(details.localPosition.dx),
                  onHorizontalDragUpdate: (DragUpdateDetails details) =>
                      select(details.localPosition.dx),
                  child: SizedBox(
                    height: 42,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2B2347),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: fraction.clamp(0.0, 1.0),
                            child: Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment(
                            fraction.clamp(0.0, 1.0) * 2 - 1,
                            0,
                          ),
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 30,
            child: Text(
              right,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: _kNovelText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
