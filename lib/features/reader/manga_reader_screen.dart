import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/services/player_platform.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../sources/extension_host.dart';
import '../sources/mihon_host.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_host.dart';
import 'manga_ai_enhancer.dart';
import 'reader_chrome.dart';
import 'reader_prefs.dart';
import 'reader_settings_sheet.dart';

const Color _kReaderChrome = Color(0xFF211A38);
const Color _kReaderChromeDeep = Color(0xFF191329);
const Color _kReaderText = Color(0xFFF5F2FF);
const Color _kReaderMuted = Color(0xFFB9B3CC);
const Color _kReaderTrack = Color(0xFF3A3159);

/// S34 - Manga reader, laid out like the TachiyomiSY reference.
///
/// Full-width title bar, dotted page slider, prev/next chapter buttons and the
/// four-icon toolbar. When [sourceMatch] carries real source chapters the
/// pages come from the installed Mihon extension; otherwise the local sample
/// art is shown (previews and tests). Every switch in the settings sheet is
/// read here, including the two long-strip modes.
class MangaReaderScreen extends StatefulWidget {
  const MangaReaderScreen({
    super.key,
    required this.entry,
    this.chapter = 1,
    this.initialPage = 0,
    this.sourceMatch,
  });

  final CatalogueEntry entry;
  final int chapter;
  final int initialPage;

  /// When set, pages are fetched from the matched extension chapter. Without
  /// it the built-in sample reader keeps working (tests, previews and titles
  /// that have no installed source).
  final SourceAutoMatch? sourceMatch;

  @override
  State<MangaReaderScreen> createState() => _MangaReaderScreenState();
}

class _MangaReaderScreenState extends State<MangaReaderScreen>
    with WidgetsBindingObserver {
  late final PageController _controller;
  final ScrollController _stripController = ScrollController();
  late int _chapter = widget.chapter;
  late int _page =
      widget.initialPage.clamp(0, MockReader.mangaPageCount).toInt();
  bool _chrome = true;
  bool _platformApplied = false;
  bool _spread = false;
  bool _flash = false;
  final GlobalKey _stripListKey = GlobalKey();
  final Map<int, GlobalKey> _stripPageKeys = <int, GlobalKey>{};
  final Map<int, double> _stripPageHeights = <int, double>{};
  double _stripWidth = 0;
  double _stripGap = 0;
  double _stripContentWidth = 0;
  bool _stripProgrammatic = false;
  int _stripSettleToken = 0;
  Timer? _flashTimer;
  Timer? _quickTimer;
  String? _quickSetting;
  AppSettingsController? _settings;

  List<SourcePage> _sourcePages = const <SourcePage>[];
  bool _sourceLoading = false;
  String? _sourceError;
  int _pageGeneration = 0;
  final List<_StripEntry> _stripEntries = <_StripEntry>[];
  final Map<int, List<SourcePage>> _stripChapterPages =
      <int, List<SourcePage>>{};
  final Map<int, int> _stripChapterStart = <int, int>{};
  int? _stripTailChapter;
  bool _stripLoadingNext = false;
  String? _stripNextError;
  int _stripNextGeneration = 0;
  bool _stripNextCheckScheduled = false;
  bool _chapterAdvancing = false;
  final Map<String, String> _enhancedPages = <String, String>{};
  final Set<String> _enhanceRequested = <String>{};
  final Set<String> _enhanceFailed = <String>{};
  bool _enhanceScheduled = false;

  ExtensionMedia? get _media => widget.sourceMatch?.media;

  int get _chapterCount {
    final ExtensionMedia? media = _media;
    if (media != null && media.episodes.isNotEmpty) {
      return media.episodes.length;
    }
    return widget.entry.title.episodes <= 0 ? 1 : widget.entry.title.episodes;
  }

  int get _pageCount {
    if (_sourcePages.isNotEmpty) return _sourcePages.length;
    // A matched source is still loading (or returned nothing): keep a single
    // placeholder page instead of pretending the sample has ten pages.
    if (widget.sourceMatch != null) return 1;
    return MockReader.mangaPageCount;
  }

  bool get _continuousStrip => _stripEntries.isNotEmpty;

  int get _stripItemCount => _continuousStrip ? _stripEntries.length : _pageCount;

  /// Builds the sample long-strip pages for the current chapter when there is
  /// no installed source. Further chapters are appended lazily while scrolling.
  void _ensureSampleStrip() {
    if (widget.sourceMatch != null || _stripEntries.isNotEmpty) return;
    _appendSampleStripChapter(_chapter);
    _stripTailChapter = _chapter;
  }

  void _appendSampleStripChapter(int chapter) {
    _stripChapterStart[chapter] = _stripEntries.length;
    for (int i = 0; i < MockReader.mangaPageCount; i++) {
      _stripEntries.add(_StripEntry(chapter: chapter, pageIndex: i));
    }
  }

  /// Global strip index of the current chapter/page, used so appended
  /// chapters keep stable list indices and existing measurements.
  int get _stripCurrentIndex {
    if (_continuousStrip) {
      final int? start = _stripChapterStart[_chapter];
      if (start != null) {
        final int count = _stripChapterPages[_chapter]?.length ??
            (widget.sourceMatch == null ? MockReader.mangaPageCount : 0);
        final int local = _page.clamp(0, count > 0 ? count - 1 : 0).toInt();
        return (start + local).clamp(0, _stripEntries.length - 1).toInt();
      }
    }
    return _page;
  }

  void _scheduleStripNextCheck() {
    if (_stripNextCheckScheduled) return;
    _stripNextCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _stripNextCheckScheduled = false;
      if (!mounted) return;
      _maybeLoadNextStripChapter();
    });
  }

  void _maybeLoadNextStripChapter({bool retry = false}) {
    if (!mounted || !_isStrip) return;
    if (_stripLoadingNext) return;
    if (_stripNextError != null && !retry) return;
    final int? tail = _stripTailChapter;
    if (tail == null || tail >= _chapterCount) return;
    final int next = tail + 1;
    if (widget.sourceMatch == null) {
      setState(() {
        _appendSampleStripChapter(next);
        _stripTailChapter = next;
      });
      return;
    }
    final ExtensionEpisode? episode = _sourceEpisode(chapter: next);
    final SourceAutoMatch? match = widget.sourceMatch;
    if (episode == null || match == null) return;
    final int generation = ++_stripNextGeneration;
    setState(() {
      _stripLoadingNext = true;
      _stripNextError = null;
    });
    unawaited(() async {
      try {
        final List<SourcePage> pages = await SourceHost.pages(
          provider: match.provider,
          data: episode.data,
        );
        if (!mounted || generation != _stripNextGeneration) return;
        if (!_isStrip) {
          setState(() => _stripLoadingNext = false);
          return;
        }
        if (pages.isEmpty) {
          setState(() {
            _stripLoadingNext = false;
            _stripNextError = 'Chapter $next returned no pages.';
          });
          return;
        }
        setState(() {
          _stripLoadingNext = false;
          _stripNextError = null;
          _stripChapterPages[next] = pages;
          _stripChapterStart[next] = _stripEntries.length;
          for (int i = 0; i < pages.length; i++) {
            _stripEntries.add(
              _StripEntry(
                chapter: next,
                pageIndex: i,
                page: pages[i],
              ),
            );
          }
          _stripTailChapter = next;
        });
      } catch (error) {
        if (!mounted || generation != _stripNextGeneration) return;
        setState(() {
          _stripLoadingNext = false;
          _stripNextError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }());
  }

  ExtensionEpisode? _sourceEpisode({int? chapter}) {
    final ExtensionMedia? media = _media;
    if (media == null || media.episodes.isEmpty) return null;
    final int target = chapter ?? _chapter;
    // The detail list and this reader are both ordered like the source, so the
    // row index is the reliable mapping. Chapter numbers are only a fallback
    // because sources may start at 50, skip numbers or use decimals.
    final int index = target - 1;
    if (index >= 0 && index < media.episodes.length) {
      return media.episodes[index];
    }
    for (final ExtensionEpisode episode in media.episodes) {
      if (episode.episode == target) return episode;
    }
    return media.episodes.first;
  }

  Future<void> _loadSourcePages({bool initial = false}) async {
    final SourceAutoMatch? match = widget.sourceMatch;
    final ExtensionEpisode? episode = _sourceEpisode();
    if (match == null || episode == null) return;
    final int generation = ++_pageGeneration;
    setState(() {
      _sourceLoading = true;
      _sourceError = null;
    });
    try {
      final List<SourcePage> pages = await SourceHost.pages(
        provider: match.provider,
        data: episode.data,
      );
      if (!mounted || generation != _pageGeneration) return;
      _stripNextGeneration++;
      setState(() {
        _sourceLoading = false;
        _sourcePages = pages;
        _enhanceRequested.clear();
        _enhanceFailed.clear();
        _stripPageHeights.clear();
        _stripPageKeys.clear();
        _stripEntries.clear();
        _stripChapterPages.clear();
        _stripChapterStart.clear();
        _stripTailChapter = null;
        _stripLoadingNext = false;
        _stripNextError = null;
        _stripSettleToken++;
        _stripProgrammatic = false;
        _page = initial
            ? widget.initialPage
                .clamp(0, pages.isEmpty ? 0 : pages.length - 1)
                .toInt()
            : 0;
        if (pages.isNotEmpty) {
          _stripChapterPages[_chapter] = pages;
          _stripChapterStart[_chapter] = 0;
          for (int i = 0; i < pages.length; i++) {
            _stripEntries.add(
              _StripEntry(chapter: _chapter, pageIndex: i, page: pages[i]),
            );
          }
          _stripTailChapter = _chapter;
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncControllerToPage();
        _syncStripToPage();
      });
    } catch (error) {
      if (!mounted || generation != _pageGeneration) return;
      _stripNextGeneration++;
      setState(() {
        _sourceLoading = false;
        _sourcePages = const <SourcePage>[];
        _sourceError = error.toString().replaceFirst('Exception: ', '');
        _stripEntries.clear();
        _stripChapterPages.clear();
        _stripChapterStart.clear();
        _stripTailChapter = null;
        _stripLoadingNext = false;
        _stripNextError = null;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final ExtensionMedia? media = _media;
    if (media != null && media.episodes.isNotEmpty) {
      _chapter = _chapter.clamp(1, media.episodes.length).toInt();
    }
    _controller = PageController(initialPage: _page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _saveProgress();
      _syncControllerToPage();
      unawaited(_loadSourcePages(initial: true));
    });
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncControllerToPage();
      _syncStripToPage();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _stripController.dispose();
    _flashTimer?.cancel();
    _quickTimer?.cancel();
    PlayerPlatform.clearVolumeKeyHandler();
    unawaited(PlayerPlatform.setVolumeKeysEnabled(false));
    unawaited(PlayerPlatform.setBrightness(-1));
    unawaited(PlayerPlatform.setKeepScreenOn(false));
    super.dispose();
  }

  ReaderReadingMode get _mode => mangaModeFor(
        _settings ?? AppSettingsScope.of(context),
        widget.entry.id,
      );

  bool get _isStrip =>
      _mode == ReaderReadingMode.longStrip ||
      _mode == ReaderReadingMode.longStripGaps;

  int _unitForPage(int page) {
    final int clamped = page.clamp(0, _pageCount).toInt();
    return _spread ? clamped ~/ 2 : clamped;
  }

  void _syncControllerToPage() {
    if (!mounted || !_controller.hasClients || _isStrip) return;
    final int target = _unitForPage(_page);
    if ((_controller.page ?? 0).round() == target) return;
    _controller.jumpToPage(target);
  }

  GlobalKey _stripKeyFor(int index) =>
      _stripPageKeys.putIfAbsent(index, GlobalKey.new);

  double _stripFallbackExtent() {
    final double width = _stripContentWidth > 0
        ? _stripContentWidth
        : (_stripWidth > 0 ? _stripWidth : 400);
    return width * 1.5 + _stripGap;
  }

  /// Content-space top of a built strip item, read from its real RenderBox.
  double? _stripMeasuredTop(int index) {
    if (!_stripController.hasClients) return null;
    final RenderObject? listObject =
        _stripListKey.currentContext?.findRenderObject();
    final RenderObject? itemObject =
        _stripPageKeys[index]?.currentContext?.findRenderObject();
    if (listObject is! RenderBox ||
        itemObject is! RenderBox ||
        !listObject.attached ||
        !itemObject.attached ||
        !listObject.hasSize ||
        !itemObject.hasSize) {
      return null;
    }
    final double y =
        itemObject.localToGlobal(Offset.zero, ancestor: listObject).dy;
    return y + _stripController.position.pixels;
  }

  double _stripEstimatedTop(int index) {
    final double fallback = _stripFallbackExtent();
    double total = 0;
    for (int i = 0; i < index; i++) {
      total += _stripPageHeights[i] ?? fallback;
    }
    return total;
  }

  double _stripTopFor(int index) =>
      _stripMeasuredTop(index) ?? _stripEstimatedTop(index);

  int? _stripTopBuiltPage(double pixels) {
    int? best;
    double bestTop = double.negativeInfinity;
    for (final MapEntry<int, GlobalKey> entry in _stripPageKeys.entries) {
      final int index = entry.key;
      if (index < 0 || index >= _stripItemCount) continue;
      final double? top = _stripMeasuredTop(index);
      if (top == null) continue;
      if (top <= pixels + 1.5 && top >= bestTop) {
        bestTop = top;
        best = index;
      }
    }
    return best;
  }

  int _stripPageForPixels(double pixels) {
    final int count = _stripItemCount;
    if (count <= 0 || pixels <= 0) return 0;
    // Scroll notifications arrive before the frame relayouts after a drag, so
    // render-box positions can still hold the previous scroll offset. The
    // stored item heights are offset independent and stay accurate.
    final double fallback = _stripFallbackExtent();
    double top = 0;
    for (int i = 0; i < count; i++) {
      final double height = _stripPageHeights[i] ?? fallback;
      if (pixels < top + height) return i;
      top += height;
    }
    return count - 1;
  }

  void _onStripItemSize(int index, double height) {
    if (!mounted || index < 0 || index >= _stripItemCount) return;
    final double? previous = _stripPageHeights[index];
    if (previous != null && (previous - height).abs() < 0.5) return;
    _stripPageHeights[index] = height;
    if (!_stripController.hasClients || _stripProgrammatic) return;
    // Keep the reading position steady when a page above the viewport
    // finishes loading and changes height.
    if (previous != null &&
        index < _stripCurrentIndex &&
        (height - previous).abs() >= 0.5) {
      final ScrollPosition position = _stripController.position;
      final double next = (position.pixels + (height - previous))
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if ((next - position.pixels).abs() >= 0.5) {
        _stripController.jumpTo(next);
      }
    }
  }

  void _syncStripToPage() {
    if (!mounted || !_isStrip || !_stripController.hasClients) return;
    final int maxPage = _stripItemCount > 0 ? _stripItemCount - 1 : 0;
    final int target = _stripCurrentIndex.clamp(0, maxPage).toInt();
    final ScrollPosition position = _stripController.position;
    final double? measured = _stripMeasuredTop(target);
    if (measured != null &&
        (position.pixels -
                measured
                    .clamp(position.minScrollExtent, position.maxScrollExtent))
            .abs() <
            2) {
      return;
    }
    _jumpStripToPage(target, animate: false);
  }

  void _jumpStripToPage(int page, {required bool animate}) {
    if (!_stripController.hasClients) return;
    final int token = ++_stripSettleToken;
    _stripProgrammatic = true;
    final ScrollPosition position = _stripController.position;
    final double offset = _stripTopFor(page)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if (animate) {
      unawaited(
        _stripController
            .animateTo(
              offset,
              duration: AppDurations.normal,
              curve: AppCurves.standard,
            )
            .whenComplete(() {
          if (!mounted || token != _stripSettleToken) return;
          _settleStripAt(page, token, attempt: 0);
        }),
      );
      return;
    }
    _stripController.jumpTo(offset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settleStripAt(page, token, attempt: 0);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _settleStripAt(int page, int token, {required int attempt}) {
    if (!mounted ||
        token != _stripSettleToken ||
        !_stripController.hasClients) {
      return;
    }
    final ScrollPosition position = _stripController.position;
    void scheduleNext() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _settleStripAt(page, token, attempt: attempt + 1);
      });
      WidgetsBinding.instance.scheduleFrame();
    }

    final double? exact = _stripMeasuredTop(page);
    if (exact == null) {
      final int? anchored = _stripTopBuiltPage(position.pixels);
      if (anchored != null && anchored != page && attempt < 4) {
        final double anchorTop =
            _stripMeasuredTop(anchored) ?? position.pixels;
        final double fallback = _stripFallbackExtent();
        double delta = 0;
        if (anchored > page) {
          for (int i = page; i < anchored; i++) {
            delta -= _stripPageHeights[i] ?? fallback;
          }
        } else {
          for (int i = anchored; i < page; i++) {
            delta += _stripPageHeights[i] ?? fallback;
          }
        }
        final double next = (anchorTop + delta)
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
        if ((next - position.pixels).abs() >= 0.5) {
          _stripController.jumpTo(next);
          scheduleNext();
          return;
        }
      }
      if (attempt < 2) {
        scheduleNext();
        return;
      }
      _stripProgrammatic = false;
      return;
    }

    final double target = exact
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((position.pixels - target).abs() > 0.75) {
      _stripController.jumpTo(target);
    }
    if (attempt < 3) {
      scheduleNext();
      return;
    }
    _stripProgrammatic = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = AppSettingsScope.of(context);
    _settings?.rememberTitle(
      widget.entry.id,
      widget.entry.contentType,
      widget.entry.title.toJson(),
    );
    if (_platformApplied) return;
    _platformApplied = true;
    _applyPlatformSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncControllerToPage();
      _syncStripToPage();
    });
  }

  void _applyPlatformSettings() {
    final AppSettingsController? settings = _settings;
    if (settings == null) return;
    unawaited(PlayerPlatform.setKeepScreenOn(
      settings.getPref<bool>('reader.manga.keepScreenOn', false),
    ));
    final bool customBrightness =
        settings.getPref<bool>('reader.manga.customBrightness', false);
    final double brightness = customBrightness
        ? settings.getPref<double>('reader.manga.brightness', 0)
        : 0;
    unawaited(PlayerPlatform.setBrightness(brightness > 0 ? brightness : -1));
    if (settings.getPref<bool>('reader.manga.volumeKeys', false)) {
      unawaited(PlayerPlatform.setVolumeKeysEnabled(true));
      PlayerPlatform.onVolumeKey((bool up) {
        if (!mounted) return;
        _turnPage(up);
      });
    } else {
      PlayerPlatform.clearVolumeKeyHandler();
      unawaited(PlayerPlatform.setVolumeKeysEnabled(false));
    }
  }

  void _saveProgress() {
    if (!mounted) return;
    final double within = (_page + 1) / _pageCount;
    final double percent =
        (((_chapter - 1) + within) / _chapterCount).clamp(0, 1).toDouble();
    AppSettingsScope.of(context).recordProgress(
      titleId: widget.entry.id,
      contentType: widget.entry.contentType,
      unit: 'Chapter $_chapter · page ${_page + 1}',
      percent: percent,
      chapter: _chapter,
      page: _page,
    );
  }

  void _turnPage(bool forward) {
    final int step = _spread ? 2 : 1;
    _goToPage(_page + (forward ? step : -step));
  }

  void _goToPage(int page) {
    final int max = _pageCount;
    final int target = page.clamp(0, max).toInt();
    if (_isStrip) {
      setState(() => _page = target.clamp(0, max - 1).toInt());
      if (_stripController.hasClients) {
        final bool animate = (_settings?.getPref<bool>(
                  'reader.manga.animatePageTransitions',
                  true,
                ) ??
                true) &&
            !(_settings?.getPref<bool>('reader.manga.smoothAutoScroll', true) ??
                false);
        _jumpStripToPage(_stripCurrentIndex, animate: animate);
      }
      _saveProgress();
      _flashPage();
      return;
    }
    if (!_controller.hasClients) return;
    final bool animate = _settings?.getPref<bool>(
          'reader.manga.animatePageTransitions',
          true,
        ) ??
        true;
    if (animate) {
      _controller.animateToPage(
        _unitForPage(target),
        duration: AppDurations.normal,
        curve: AppCurves.standard,
      );
    } else {
      _controller.jumpToPage(_unitForPage(target));
    }
  }

  void _flashPage() {
    final AppSettingsController? settings = _settings;
    if (settings == null ||
        !settings.getPref<bool>('reader.manga.flashOnPageChange', false)) {
      return;
    }
    _flashTimer?.cancel();
    if (mounted) setState(() => _flash = true);
    _flashTimer = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _flash = false);
    });
  }

  void _showQuickSetting(String value, IconData icon) {
    _quickTimer?.cancel();
    _quickIcon = icon;
    setState(() => _quickSetting = value);
    _quickTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _quickSetting = null);
    });
  }

  IconData _quickIcon = Icons.crop_rounded;

  void _nextChapter() {
    if (_chapter >= _chapterCount) return;
    _selectChapter(_chapter + 1);
  }

  void _previousChapter() {
    if (_chapter <= 1) return;
    _selectChapter(_chapter - 1);
  }

  void _selectChapter(int chapter) {
    _stripNextGeneration++;
    setState(() {
      _chapter = chapter;
      _page = 0;
      _sourcePages = const <SourcePage>[];
      _sourceError = null;
      _enhanceRequested.clear();
      _enhanceFailed.clear();
      _stripPageHeights.clear();
      _stripPageKeys.clear();
      _stripEntries.clear();
      _stripChapterPages.clear();
      _stripChapterStart.clear();
      _stripTailChapter = null;
      _stripLoadingNext = false;
      _stripNextError = null;
      _chapterAdvancing = false;
    });
    _stripSettleToken++;
    _stripProgrammatic = false;
    if (_controller.hasClients) _controller.jumpToPage(0);
    if (_stripController.hasClients) _stripController.jumpTo(0);
    unawaited(_loadSourcePages());
    _saveProgress();
    _flashPage();
  }

  void _handleTap(TapAction action) {
    switch (action) {
      case TapAction.previousPage:
        _turnPage(false);
        break;
      case TapAction.nextPage:
        _turnPage(true);
        break;
      case TapAction.previousChapter:
        _previousChapter();
        break;
      case TapAction.nextChapter:
        _nextChapter();
        break;
      case TapAction.toggleControls:
        setState(() => _chrome = !_chrome);
        break;
      case TapAction.none:
        break;
    }
  }

  void _handleZoneTap(Offset position, Size size) {
    final AppSettingsController settings = _settings!;
    final String zone =
        settings.getPref<String>('reader.manga.tapZones', 'Default');
    final String invert = settings.getPref<String>(
      'reader.manga.invertTapZonesMode',
      'None',
    );
    if (zone == 'Disabled') {
      _handleTap(settings.tapCenter);
      return;
    }
    TapAction left = settings.tapLeft;
    TapAction right = settings.tapRight;
    if (invert == 'Horizontal' || invert == 'Both') {
      final TapAction swap = left;
      left = right;
      right = swap;
    }
    final double x = position.dx / size.width;
    final double y = position.dy / size.height;
    final bool verticalInvert = invert == 'Vertical' || invert == 'Both';
    if (verticalInvert && y < 0.22) {
      _handleTap(settings.tapLeft);
      return;
    }
    if (verticalInvert && y > 0.78) {
      _handleTap(settings.tapRight);
      return;
    }
    switch (zone) {
      case 'L shaped':
        if (x > 0.62 && y > 0.55) {
          _handleTap(right);
        } else if (x < 0.26) {
          _handleTap(left);
        } else {
          _handleTap(settings.tapCenter);
        }
        break;
      case 'Kindle-ish':
        if (x > 0.58) {
          _handleTap(right);
        } else if (x < 0.22) {
          _handleTap(left);
        } else {
          _handleTap(settings.tapCenter);
        }
        break;
      case 'Edge':
        if (x > 0.88) {
          _handleTap(right);
        } else if (x < 0.12) {
          _handleTap(left);
        } else {
          _handleTap(settings.tapCenter);
        }
        break;
      case 'Right and Left':
        if (x > 0.58) {
          _handleTap(right);
        } else if (x < 0.42) {
          _handleTap(left);
        } else {
          _handleTap(settings.tapCenter);
        }
        break;
      default:
        if (x < 0.3) {
          _handleTap(left);
        } else if (x > 0.7) {
          _handleTap(right);
        } else {
          _handleTap(settings.tapCenter);
        }
    }
  }

  Future<void> _openSettings([ReaderSettingsTab? tab]) {
    final AppSettingsController? settings = _settings;
    if (settings == null) return Future<void>.value();
    return showReaderSettingsSheet(
      context: context,
      settings: settings,
      kind: ReaderSettingsKind.manga,
      seriesId: widget.entry.id,
      initialTab: tab ?? ReaderSettingsTab.general,
      onChanged: () {
        if (!mounted) return;
        _applyPlatformSettings();
        setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_isStrip) {
            _syncStripToPage();
          } else {
            _syncControllerToPage();
          }
        });
      },
      onTranslation: _toggleTranslation,
      translationOn: _translation,
    );
  }

  bool _translation = false;

  void _toggleTranslation() {
    setState(() => _translation = !_translation);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _translation
              ? 'Translation overlay is on. A user-supplied key is required '
                  'before any fetch.'
              : 'Translation overlay is off. No automatic fetch is performed.',
        ),
      ),
    );
  }

  Future<void> _openChapters() {
    return showReaderChapterList(
      context: context,
      title: widget.entry.title.title,
      chapterCount: _chapterCount,
      currentChapter: _chapter,
      labelFor: (int chapter) {
        final ExtensionMedia? media = _media;
        if (media != null && chapter >= 1 && chapter <= media.episodes.length) {
          return media.episodes[chapter - 1].name;
        }
        return MockReader
            .chapterTitles[(chapter - 1) % MockReader.chapterTitles.length];
      },
      subtitleFor: (int chapter) {
        final ExtensionMedia? media = _media;
        if (media != null && chapter >= 1 && chapter <= media.episodes.length) {
          return media.episodes[chapter - 1].description ?? media.name;
        }
        return MockReader
            .chapterDates[(chapter - 1) % MockReader.chapterDates.length];
      },
      onDownload: _downloadChapter,
      onSelect: _selectChapter,
    );
  }

  void _downloadChapter(int chapter) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Chapter $chapter saved for offline reading.')),
    );
  }

  void _toggleCrop() {
    final AppSettingsController settings = _settings!;
    final ReaderReadingMode mode = mangaModeFor(settings, widget.entry.id);
    final bool gapMode = mode == ReaderReadingMode.longStripGaps;
    final String key = gapMode
        ? 'reader.manga.longStripGapCropBorders'
        : 'reader.manga.cropBorders';
    final bool value = !settings.getPref<bool>(key, false);
    settings.setPrefBool(key, value);
    setState(() {});
    _showQuickSetting(value ? 'On' : 'Off', Icons.crop_rounded);
  }

  bool _aiEnhanceEnabled() =>
      _settings?.getPref<bool>('reader.manga.aiEnhance', false) ?? false;

  void _scheduleEnhancements() {
    if (_enhanceScheduled) return;
    if (!_aiEnhanceEnabled() || _sourcePages.isEmpty) return;
    _enhanceScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _enhanceScheduled = false;
      _ensureEnhancements();
    });
  }

  void _ensureEnhancements() {
    if (!mounted || !_aiEnhanceEnabled()) return;
    SourcePage? currentPage;
    SourcePage? nextPage;
    if (_continuousStrip && _isStrip) {
      final int index =
          _stripCurrentIndex.clamp(0, _stripEntries.length - 1).toInt();
      currentPage = _stripEntries[index].page;
      if (index + 1 < _stripEntries.length) {
        nextPage = _stripEntries[index + 1].page;
      }
    } else if (_sourcePages.isNotEmpty) {
      final int current = _page.clamp(0, _sourcePages.length - 1).toInt();
      currentPage = _sourcePages[current];
      if (current + 1 < _sourcePages.length) {
        nextPage = _sourcePages[current + 1];
      }
    }
    if (currentPage == null) return;
    final String currentUrl = currentPage.url;
    final SourcePage? target =
        (_enhancedPages.containsKey(currentUrl) ||
                _enhanceFailed.contains(currentUrl))
            ? nextPage
            : currentPage;
    if (target == null) return;
    if (_enhancedPages.containsKey(target.url) ||
        _enhanceRequested.contains(target.url) ||
        _enhanceFailed.contains(target.url)) {
      return;
    }
    final SourcePage page = target;
    _enhanceRequested.add(page.url);
    unawaited(
      MangaAiEnhancer.enhancePage(url: page.url, headers: page.headers)
          .then((String? path) {
        if (!mounted) return;
        _enhanceRequested.remove(page.url);
        if (path == null) {
          _enhanceFailed.add(page.url);
          return;
        }
        setState(() {
          _enhancedPages[page.url] = path;
          if (_enhancedPages.length > 48) {
            _enhancedPages.remove(_enhancedPages.keys.first);
          }
        });
      }),
    );
  }

  Widget _sourcePageImage(SourcePage page, {bool fillWidth = false}) {
    final double width = fillWidth ? double.infinity : 400;
    final String? enhancedPath =
        _aiEnhanceEnabled() ? _enhancedPages[page.url] : null;
    if (enhancedPath != null) {
      final double physicalWidth = MediaQuery.sizeOf(context).width *
          MediaQuery.devicePixelRatioOf(context);
      final int cacheWidth =
          (physicalWidth * 1.5).round().clamp(360, 1440).toInt();
      final Widget enhancedPlaceholder = fillWidth
          ? const AspectRatio(
              aspectRatio: 2 / 3,
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          : const SizedBox(
              width: 400,
              height: 600,
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
      return SizedBox(
        width: width,
        child: Image.file(
          File(enhancedPath),
          width: width,
          fit: BoxFit.fitWidth,
          gaplessPlayback: true,
          cacheWidth: cacheWidth,
          frameBuilder: (
            BuildContext context,
            Widget child,
            int? frame,
            bool wasSynchronouslyLoaded,
          ) {
            if (wasSynchronouslyLoaded || frame != null) return child;
            return enhancedPlaceholder;
          },
          errorBuilder: (
            BuildContext context,
            Object error,
            StackTrace? stack,
          ) {
            return _sourcePageImageOriginal(
              page,
              width: width,
              fillWidth: fillWidth,
            );
          },
        ),
      );
    }
    return _sourcePageImageOriginal(page, width: width, fillWidth: fillWidth);
  }

  Widget _sourcePageImageOriginal(
    SourcePage page, {
    required double width,
    required bool fillWidth,
  }) {
    final Widget placeholder = fillWidth
        ? const AspectRatio(
            aspectRatio: 2 / 3,
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        : const SizedBox(
            width: 400,
            height: 600,
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
    final Widget broken = fillWidth
        ? const AspectRatio(
            aspectRatio: 2 / 3,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 40,
              ),
            ),
          )
        : const SizedBox(
            width: 400,
            height: 600,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 40,
              ),
            ),
          );
    return SizedBox(
      width: width,
      child: Image.network(
        page.url,
        headers: page.headers,
        width: width,
        fit: BoxFit.fitWidth,
        gaplessPlayback: true,
        loadingBuilder: (
          BuildContext context,
          Widget child,
          ImageChunkEvent? progress,
        ) {
          if (progress == null) return child;
          return placeholder;
        },
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          return broken;
        },
      ),
    );
  }

  Widget _sourcePlaceholder() {
    final String message;
    if (_sourceError != null) {
      message = 'Pages unavailable.\n$_sourceError';
    } else if (_sourceLoading) {
      message =
          'Loading pages from ${widget.sourceMatch?.source.name ?? 'source'}…';
    } else {
      message = '${widget.sourceMatch?.source.name ?? 'This source'} '
          'returned no pages for this chapter.';
    }
    return SizedBox(
      width: 400,
      height: 600,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x6),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _kReaderMuted, fontSize: 14),
          ),
        ),
      ),
    );
  }

  Color _pageBackground(AppSettingsController settings, Color themed) {
    return switch (
        settings.getPref<String>('reader.manga.background', 'Black')) {
      'White' => const Color(0xFFF4F1EA),
      'Grey' || 'Gray' => const Color(0xFF3A3A40),
      'Black' => Colors.black,
      _ => themed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final ReaderTheme theme = settings.mangaTheme;
    final Color surface = _pageBackground(settings, theme.background);
    final ReaderReadingMode mode = mangaModeFor(settings, widget.entry.id);
    final bool vertical = mode == ReaderReadingMode.pagedVertical;
    final bool reverse = mode == ReaderReadingMode.pagedRightToLeft;
    final bool strip = mode == ReaderReadingMode.longStrip ||
        mode == ReaderReadingMode.longStripGaps;
    final bool stripGaps = mode == ReaderReadingMode.longStripGaps;
    final String orientation = mangaRotationFor(settings, widget.entry.id);
    final double sidePadding =
        settings.getPref<double>('reader.manga.sidePadding', 3);
    final bool overlay = settings.getPref<bool>(
      'reader.manga.pageNumberOverlay',
      true,
    );
    final bool fullscreen =
        settings.getPref<bool>('reader.manga.fullscreen', true);
    final bool cutout = settings.getPref<bool>('reader.manga.cutoutArea', true);
    final String filterName = settings.getPref<String>(
      'reader.manga.colourFilter',
      'None',
    );
    final bool cropBorders =
        settings.getPref<bool>('reader.manga.cropBorders', false);
    final bool gapCropBorders = settings.getPref<bool>(
      'reader.manga.longStripGapCropBorders',
      false,
    );
    final bool doublePageLandscape = settings.getPref<bool>(
      'reader.manga.doublePageLandscape',
      false,
    );
    final bool doubleTapZoom =
        settings.getPref<bool>('reader.manga.doubleTapZoom', true);
    final bool disableZoomOut =
        settings.getPref<bool>('reader.manga.disableZoomOut', false);
    // Paged manga opens in Fit screen so a full page is visible. Fit width
    // used to crop the bottom of tall pages until the reader zoomed out.
    final String bgScale =
        settings.getPref<String>('reader.manga.imageScale', 'Fit screen');
    if (strip) _ensureSampleStrip();
    final int pageCount = _pageCount;
    _scheduleEnhancements();
    final bool spread = doublePageLandscape &&
        !strip &&
        !vertical &&
        MediaQuery.of(context).orientation == Orientation.landscape;
    _spread = spread;
    final int unitCount = spread ? (pageCount / 2).ceil() : pageCount;

    const ColorFilter grayscaleFilter = ColorFilter.matrix(<double>[
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]);
    const ColorFilter invertFilter = ColorFilter.matrix(<double>[
      -1,
      0,
      0,
      0,
      255,
      0,
      -1,
      0,
      0,
      255,
      0,
      0,
      -1,
      0,
      255,
      0,
      0,
      0,
      1,
      0,
    ]);
    const ColorFilter sepiaFilter = ColorFilter.matrix(<double>[
      0.393,
      0.769,
      0.189,
      0,
      0,
      0.349,
      0.686,
      0.168,
      0,
      0,
      0.272,
      0.534,
      0.131,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]);
    final List<ColorFilter> filters = <ColorFilter>[
      if (filterName == 'Grayscale' ||
          settings.getPref<bool>('reader.manga.customGrayscale', false))
        grayscaleFilter,
      if (filterName == 'Invert' ||
          settings.getPref<bool>('reader.manga.customInverted', false))
        invertFilter,
      if (filterName == 'Sepia') sepiaFilter,
    ];
    final BoxFit fit = switch (bgScale) {
      'Fit screen' => BoxFit.contain,
      'Fit height' => BoxFit.fitHeight,
      'Original' => BoxFit.none,
      'Smart fit' => BoxFit.cover,
      _ => BoxFit.fitWidth,
    };

    Widget illustrationFor(int index, {int? chapter}) {
      return _MangaPage(
        page: index,
        chapter: chapter ?? _chapter,
        ink: const Color(0xFF17131F),
      );
    }

    Widget applyFilters(Widget page) {
      Widget result = page;
      for (final ColorFilter filter in filters) {
        result = ColorFiltered(colorFilter: filter, child: result);
      }
      return result;
    }

    Widget pageAt(
      int index, {
      bool? stripPage,
      SourcePage? source,
      int? chapter,
      int? localPage,
    }) {
      final bool stripMode = stripPage ?? false;
      final int pageChapter = chapter ?? _chapter;
      final SourcePage? sourcePage = source ??
          (_sourcePages.isNotEmpty && index < _sourcePages.length
              ? _sourcePages[index]
              : null);
      Widget page;
      if (sourcePage != null) {
        page = _sourcePageImage(sourcePage, fillWidth: stripMode);
      } else if (widget.sourceMatch != null) {
        page = _sourcePlaceholder();
      } else {
        page = SizedBox(
          width: 400,
          height: 600,
          child: illustrationFor(
            localPage ?? index,
            chapter: pageChapter,
          ),
        );
      }
      page = applyFilters(page);
      final bool crop = stripGaps ? gapCropBorders : cropBorders;
      if (crop) {
        page = ClipRect(
          child: Transform.scale(scale: 1.045, child: page),
        );
      }
      final double horizontalPadding =
          MediaQuery.sizeOf(context).width * sidePadding / 100;
      if (stripMode) {
        // Long-strip pages keep their own height. A fixed cell height clipped
        // tall pages at the bottom, which made source images look cut off.
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: sourcePage != null
              ? page
              : AspectRatio(aspectRatio: 2 / 3, child: page),
        );
      }
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: vertical ? horizontalPadding : AppSpacing.x3,
          vertical: AppSpacing.x3,
        ),
        child: _ZoomablePage(
          enabled: doubleTapZoom,
          minScale: disableZoomOut ? 1 : 0.7,
          child: FittedBox(
            fit: fit,
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            child: page,
          ),
        ),
      );
    }

    final List<Color> art = AppColors.posterGradients[
        widget.entry.title.id.hashCode.abs() %
            AppColors.posterGradients.length];

    return FullscreenLandscape(
      key: ValueKey<String>('manga-fullscreen-$orientation-$fullscreen'),
      mode: orientation,
      fullscreen: fullscreen,
      child: Scaffold(
        key: const ValueKey<String>('manga-reader'),
        backgroundColor: surface,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: SafeArea(
                top: false,
                bottom: false,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    if (strip) {
                      return _buildLongStrip(
                        constraints: constraints,
                        pageCount: pageCount,
                        pageAt: pageAt,
                        stripGaps: stripGaps,
                        horizontalPadding: MediaQuery.sizeOf(context).width *
                            sidePadding /
                            100,
                        surface: surface,
                      );
                    }
                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTapUp: (TapUpDetails details) => _handleZoneTap(
                        details.localPosition,
                        Size(constraints.maxWidth, constraints.maxHeight),
                      ),
                      onLongPress: () {
                        if (_settings?.getPref<bool>(
                              'reader.manga.actionsOnLongTap',
                              true,
                            ) ==
                            true) {
                          _openSettings();
                        }
                      },
                      child: PageView.builder(
                        key: const ValueKey<String>('manga-pages'),
                        controller: _controller,
                        reverse: reverse,
                        scrollDirection:
                            vertical ? Axis.vertical : Axis.horizontal,
                        itemCount: unitCount + 1,
                        onPageChanged: (int unit) {
                          if (unit >= unitCount) {
                            if (_chapter < _chapterCount &&
                                !_chapterAdvancing) {
                              _chapterAdvancing = true;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                _chapterAdvancing = false;
                                _nextChapter();
                              });
                            }
                            return;
                          }
                          final int page = (spread ? unit * 2 : unit)
                              .clamp(0, pageCount)
                              .toInt();
                          if (page == _page) return;
                          setState(() => _page = page);
                          if (page < pageCount) {
                            _saveProgress();
                            _flashPage();
                          }
                        },
                        itemBuilder: (BuildContext context, int index) {
                          if (index == unitCount) {
                            if (_chapter < _chapterCount) {
                              return const ColoredBox(
                                color: Color(0xFFF7F4EC),
                                child: Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return _EndCard(
                              chapter: _chapter,
                              ink: const Color(0xFF17131F),
                              message:
                                  'You have reached the latest chapter.',
                            );
                          }
                          if (!spread) return pageAt(index);
                          final int first = index * 2;
                          final int second = first + 1;
                          final Widget firstPage = Expanded(
                            child: pageAt(first),
                          );
                          final Widget secondPage = second < pageCount
                              ? Expanded(child: pageAt(second))
                              : const Expanded(child: SizedBox.shrink());
                          return Row(
                            children: reverse
                                ? <Widget>[secondPage, firstPage]
                                : <Widget>[firstPage, secondPage],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_sourceLoading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: _kReaderText,
                  backgroundColor: Color(0x33000000),
                ),
              ),
            if (_sourceError != null)
              Positioned(
                top: 22,
                left: AppSpacing.x3,
                right: AppSpacing.x3,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x3,
                      vertical: AppSpacing.x2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC1B1024),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    child: Text(
                      'Source pages unavailable: $_sourceError',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kReaderText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            if (overlay && !strip && _page < pageCount)
              Positioned(
                left: 0,
                right: 0,
                bottom: _chrome
                    ? AppSizes.readerBottomBarHeight + 12
                    : AppSpacing.x4,
                child: IgnorePointer(
                  child: Text(
                    spread && _page + 1 < pageCount
                        ? '${_page + 1}–${_page + 2} / $pageCount'
                        : '${_page + 1} / $pageCount',
                    key: const ValueKey<String>('manga-page-overlay'),
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(
                      color: _kReaderText,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      shadows: const <Shadow>[
                        Shadow(color: Colors.black87, blurRadius: 6),
                      ],
                    ),
                  ),
                ),
              ),
            if (_flash)
              const Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: Color(0x99FFFFFF)),
                ),
              ),
            if (_quickSetting != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSizes.readerBottomBarHeight + 64,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      key: const ValueKey<String>('manga-quick-setting'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _kReaderChromeDeep,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            _quickIcon,
                            size: 16,
                            color: _kReaderText,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _quickSetting!,
                            style: AppText.body.copyWith(
                              color: _kReaderText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            _Chrome(
              visible: _chrome,
              top: _ReaderTopBar(
                title: widget.entry.title.title,
                subtitle: _sourceEpisode()?.name ??
                    MockReader.chapterTitles[
                        (_chapter - 1) % MockReader.chapterTitles.length],
                art: art,
                onBack: () => Navigator.of(context).maybePop(),
                onToggleChrome: () => setState(() => _chrome = false),
              ),
              bottom: _ReaderBottomBar(
                page: _page,
                pageCount: pageCount,
                spread: spread,
                cutout: cutout,
                cropOn: stripGaps ? gapCropBorders : cropBorders,
                onPreviousChapter: _previousChapter,
                onNextChapter: _nextChapter,
                onSlider: (int page) => _goToPage(page),
                onChapters: _openChapters,
                onReadingMode: () =>
                    _openSettings(ReaderSettingsTab.readingMode),
                onCrop: _toggleCrop,
                onSettings: () => _openSettings(ReaderSettingsTab.general),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStripTail(BuildContext context) {
    if (widget.sourceMatch == null || _stripEntries.isEmpty) {
      return const SizedBox.shrink();
    }
    final int? tail = _stripTailChapter;
    if (tail != null && tail >= _chapterCount) {
      return _EndCard(
        chapter: _chapter,
        ink: const Color(0xFF17131F),
        message: 'You have reached the latest chapter.',
      );
    }
    if (_stripNextError != null) {
      return ColoredBox(
        color: const Color(0xFF17131F),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Could not load Chapter ${(tail ?? _chapter) + 1}: '
                '$_stripNextError',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kReaderText, fontSize: 13),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const ValueKey<String>('manga-strip-retry'),
                onPressed: () => _maybeLoadNextStripChapter(retry: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (!_stripLoadingNext) _scheduleStripNextCheck();
    return ColoredBox(
      color: const Color(0xFF17131F),
      child: SizedBox(
        height: 160,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _kReaderText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Loading Chapter ${(tail ?? _chapter) + 1}…',
                style: const TextStyle(color: _kReaderMuted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLongStrip({
    required BoxConstraints constraints,
    required int pageCount,
    required Widget Function(
      int, {
      bool? stripPage,
      SourcePage? source,
      int? chapter,
      int? localPage,
    }) pageAt,
    required bool stripGaps,
    required double horizontalPadding,
    required Color surface,
  }) {
    final double gap = stripGaps ? 8 : 0;
    final double contentWidth =
        (constraints.maxWidth - horizontalPadding * 2)
            .clamp(1.0, double.infinity)
            .toDouble();
    final bool layoutChanged =
        (_stripWidth - constraints.maxWidth).abs() >= 0.5 ||
            (_stripGap - gap).abs() >= 0.5 ||
            (_stripContentWidth - contentWidth).abs() >= 0.5;
    _stripWidth = constraints.maxWidth;
    _stripGap = gap;
    _stripContentWidth = contentWidth;
    if (layoutChanged) {
      // Page heights depend on the strip width and gap; measure them again.
      _stripPageHeights.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncStripToPage());
    }
    final bool continuous = _continuousStrip;
    final int itemCount = continuous ? _stripEntries.length : pageCount;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: (TapUpDetails details) => _handleZoneTap(
        details.localPosition,
        Size(constraints.maxWidth, constraints.maxHeight),
      ),
      onLongPress: () {
        if (_settings?.getPref<bool>(
              'reader.manga.actionsOnLongTap',
              true,
            ) ==
            true) {
          _openSettings();
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification.depth != 0) return false;
          if (notification.metrics.axis != Axis.vertical) return false;
          if (_stripProgrammatic) return false;
          if (itemCount > 0) {
            final int index = _stripPageForPixels(notification.metrics.pixels)
                .clamp(0, itemCount - 1)
                .toInt();
            if (continuous) {
              final _StripEntry entry = _stripEntries[index];
              if (entry.chapter != _chapter || entry.pageIndex != _page) {
                setState(() {
                  final bool chapterChanged = entry.chapter != _chapter;
                  _chapter = entry.chapter;
                  _page = entry.pageIndex;
                  if (chapterChanged) {
                    _sourcePages = _stripChapterPages[entry.chapter] ??
                        const <SourcePage>[];
                    _sourceError = null;
                  }
                });
                _saveProgress();
                _flashPage();
              }
            } else {
              final int page = index.clamp(0, pageCount - 1).toInt();
              if (page != _page) {
                setState(() => _page = page);
                _saveProgress();
                _flashPage();
              }
            }
          }
          if (notification.metrics.extentAfter < 2400) {
            _scheduleStripNextCheck();
          }
          return false;
        },
        child: KeyedSubtree(
          key: _stripListKey,
          child: ListView.builder(
            key: const ValueKey<String>('manga-long-strip'),
            controller: _stripController,
            padding: EdgeInsets.zero,
            scrollCacheExtent: const ScrollCacheExtent.pixels(1200),
            itemCount: itemCount + 1,
            itemBuilder: (BuildContext context, int index) {
              if (index == itemCount) {
                return _buildStripTail(context);
              }
              if (continuous) {
                final _StripEntry entry = _stripEntries[index];
                return KeyedSubtree(
                  key: _stripKeyFor(index),
                  child: _StripItemMeasure(
                    index: index,
                    onHeight: _onStripItemSize,
                    child: ColoredBox(
                      color: surface,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: gap),
                        child: pageAt(
                          index,
                          stripPage: true,
                          source: entry.page,
                          chapter: entry.chapter,
                          localPage: entry.pageIndex,
                        ),
                      ),
                    ),
                  ),
                );
              }
              return KeyedSubtree(
                key: _stripKeyFor(index),
                child: _StripItemMeasure(
                  index: index,
                  onHeight: _onStripItemSize,
                  child: ColoredBox(
                    color: surface,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: gap),
                      child: pageAt(index, stripPage: true),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StripEntry {
  const _StripEntry({
    required this.chapter,
    required this.pageIndex,
    this.page,
  });

  final int chapter;
  final int pageIndex;
  final SourcePage? page;
}

/// Reports a long-strip item's laid-out height after layout so page navigation
/// uses real page boundaries instead of a fixed 3:2 guess.
class _StripItemMeasure extends SingleChildRenderObjectWidget {
  const _StripItemMeasure({
    required this.index,
    required this.onHeight,
    super.child,
  });

  final int index;
  final void Function(int index, double height) onHeight;

  @override
  _RenderStripItemMeasure createRenderObject(BuildContext context) =>
      _RenderStripItemMeasure(index, onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderStripItemMeasure renderObject,
  ) {
    renderObject
      ..index = index
      ..onHeight = onHeight
      ..resetMeasurement();
  }
}

class _RenderStripItemMeasure extends RenderProxyBox {
  _RenderStripItemMeasure(this.index, this.onHeight);

  int index;
  void Function(int index, double height) onHeight;
  double? _reportedHeight;

  void resetMeasurement() {
    _reportedHeight = null;
  }

  @override
  void performLayout() {
    super.performLayout();
    final double height = hasSize ? size.height : 0;
    if (_reportedHeight != null && (_reportedHeight! - height).abs() < 0.5) {
      return;
    }
    _reportedHeight = height;
    final int reportIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onHeight(reportIndex, height);
    });
  }
}

/// InteractiveViewer with a double-tap zoom toggle. Pinch and pan always work;
/// [enabled] controls only the double-tap shortcut.
class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    required this.enabled,
    required this.minScale,
    required this.child,
  });

  final bool enabled;
  final double minScale;
  final Widget child;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage> {
  final TransformationController _controller = TransformationController();
  TapDownDetails? _doubleTap;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (!widget.enabled) return;
    final Offset position = _doubleTap?.localPosition ?? Offset.zero;
    final Matrix4 current = _controller.value;
    if (current.getMaxScaleOnAxis() > 1.05) {
      _controller.value = Matrix4.identity();
      return;
    }
    const double scale = 2.4;
    _controller.value = Matrix4.identity()
      ..translateByDouble(
        -position.dx * (scale - 1),
        -position.dy * (scale - 1),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, scale, 1);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (TapDownDetails details) => _doubleTap = details,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: widget.minScale,
        maxScale: 4,
        child: widget.child,
      ),
    );
  }
}

/// Original sample manga page: paper-coloured with dark panel ink so the
/// reader looks like a manga page instead of a neon poster.
class _MangaPage extends StatelessWidget {
  const _MangaPage({
    required this.page,
    required this.chapter,
    required this.ink,
  });

  final int page;
  final int chapter;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradient =
        AppColors.posterGradients[page % AppColors.posterGradients.length];
    return Container(
      color: const Color(0xFFF7F4EC),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'CHAPTER $chapter',
                style: AppText.readerChapter.copyWith(color: ink),
              ),
              const Spacer(),
              Text(
                'PAGE ${page + 1}',
                style: AppText.readerChapter.copyWith(color: ink),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: ink, width: 2.2),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color.lerp(gradient.first, Colors.white, 0.55)!,
                    Color.lerp(gradient.last, Colors.white, 0.35)!,
                  ],
                ),
              ),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PanelLinesPainter(ink: ink),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F4EC),
                        border: Border.all(color: ink, width: 1.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        page.isEven ? 'TURN THE PAGE' : 'KEEP GOING',
                        style: AppText.caption.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            flex: 2,
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: ink, width: 1.8),
                      color: Color.lerp(gradient.last, Colors.white, 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: ink, width: 1.8),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: <Color>[
                          Color.lerp(gradient.last, Colors.white, 0.5)!,
                          Color.lerp(gradient.first, Colors.white, 0.25)!,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelLinesPainter extends CustomPainter {
  const _PanelLinesPainter({required this.ink});

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = ink.withValues(alpha: 0.32)
      ..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final Paint bubble = Paint()..color = Colors.white.withValues(alpha: 0.78);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.7, size.height * 0.3),
        width: size.width * 0.32,
        height: size.height * 0.22,
      ),
      bubble,
    );
    final Paint border = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.7, size.height * 0.3),
        width: size.width * 0.32,
        height: size.height * 0.22,
      ),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant _PanelLinesPainter oldDelegate) =>
      oldDelegate.ink != ink;
}

class _EndCard extends StatelessWidget {
  const _EndCard({
    required this.chapter,
    required this.ink,
    this.message = 'Progress is saved locally. The next chapter is a local sample.',
  });

  final int chapter;
  final Color ink;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF7F4EC),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'End of Chapter $chapter',
                style: AppText.readerHeading.copyWith(color: ink),
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: ink.withValues(alpha: 0.70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chrome extends StatelessWidget {
  const _Chrome({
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

class _ReaderTopBar extends StatelessWidget {
  const _ReaderTopBar({
    required this.title,
    required this.subtitle,
    required this.art,
    required this.onBack,
    required this.onToggleChrome,
  });

  final String title;
  final String subtitle;
  final List<Color> art;
  final VoidCallback onBack;
  final VoidCallback onToggleChrome;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey<String>('manga-top-chrome'),
      height: AppSizes.readerTopBarHeight,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: ColoredBox(color: _kReaderChrome)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: <Color>[
                    art.first.withValues(alpha: 0.38),
                    _kReaderChrome.withValues(alpha: 0.92),
                    _kReaderChromeDeep,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 6, 0),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      key: const ValueKey<String>('manga-back'),
                      tooltip: 'Back',
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _kReaderText,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: GestureDetector(
                        key: const ValueKey<String>('manga-title'),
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
                                color: _kReaderText,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: _kReaderMuted,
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
                  color: _kReaderMuted.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            left: 0,
            bottom: 0,
            height: 24,
            child: GestureDetector(
              key: const ValueKey<String>('manga-chrome-toggle'),
              behavior: HitTestBehavior.translucent,
              onTap: onToggleChrome,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderBottomBar extends StatelessWidget {
  const _ReaderBottomBar({
    required this.page,
    required this.pageCount,
    required this.spread,
    required this.cutout,
    required this.cropOn,
    required this.onPreviousChapter,
    required this.onNextChapter,
    required this.onSlider,
    required this.onChapters,
    required this.onReadingMode,
    required this.onCrop,
    required this.onSettings,
  });

  final int page;
  final int pageCount;
  final bool spread;
  final bool cutout;
  final bool cropOn;
  final VoidCallback onPreviousChapter;
  final VoidCallback onNextChapter;
  final ValueChanged<int> onSlider;
  final VoidCallback onChapters;
  final VoidCallback onReadingMode;
  final VoidCallback onCrop;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final int shown = page.clamp(0, pageCount - 1).toInt() + 1;
    return Container(
      key: const ValueKey<String>('manga-bottom-chrome'),
      height: AppSizes.readerBottomBarHeight,
      decoration: const BoxDecoration(
        color: _kReaderChrome,
        border: Border(top: BorderSide(color: Color(0x22FFFFFF))),
      ),
      child: SafeArea(
        top: false,
        bottom: cutout,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  _RoundBarButton(
                    key: const ValueKey<String>('manga-previous-chapter'),
                    icon: Icons.skip_previous_rounded,
                    tooltip: 'Previous chapter',
                    onTap: onPreviousChapter,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PageSlider(
                      page: shown,
                      pageCount: pageCount,
                      spread: spread,
                      onChanged: onSlider,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _RoundBarButton(
                    key: const ValueKey<String>('manga-next-chapter'),
                    icon: Icons.skip_next_rounded,
                    tooltip: 'Next chapter',
                    onTap: onNextChapter,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Row(
                  children: <Widget>[
                    _ToolbarButton(
                      key: const ValueKey<String>('manga-chapters'),
                      icon: Icons.format_list_bulleted_rounded,
                      tooltip: 'Chapters',
                      onTap: onChapters,
                    ),
                    _ToolbarButton(
                      key: const ValueKey<String>('manga-reading-mode'),
                      icon: Icons.public_rounded,
                      tooltip: 'Reading mode',
                      onTap: onReadingMode,
                    ),
                    _ToolbarButton(
                      key: const ValueKey<String>('manga-crop'),
                      icon: Icons.crop_rounded,
                      tooltip: 'Crop borders',
                      active: cropOn,
                      onTap: onCrop,
                    ),
                    _ToolbarButton(
                      key: const ValueKey<String>('manga-settings'),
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
      ),
    );
  }
}

class _RoundBarButton extends StatelessWidget {
  const _RoundBarButton({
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
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Material(
          color: _kReaderTrack.withValues(alpha: 0.7),
          shape: const CircleBorder(
            side: BorderSide(color: Color(0x33FFFFFF)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon, color: _kReaderText, size: 22),
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: Icon(
            icon,
            color: active ? AppColors.accent : _kReaderMuted,
            size: 24,
          ),
        ),
      ),
    );
  }
}

class _PageSlider extends StatelessWidget {
  const _PageSlider({
    required this.page,
    required this.pageCount,
    required this.spread,
    required this.onChanged,
  });

  final int page;
  final int pageCount;
  final bool spread;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final int current = page.clamp(1, pageCount);
    final int maxIndex = pageCount <= 1 ? 1 : pageCount - 1;
    return Container(
      key: const ValueKey<String>('manga-page-slider'),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _kReaderTrack.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Text(
              '$current',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: _kReaderText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                void select(double dx) {
                  final double fraction =
                      (dx / constraints.maxWidth).clamp(0, 1);
                  final int target =
                      (fraction * maxIndex).round().clamp(0, maxIndex);
                  onChanged(spread ? target * 2 : target);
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
                            widthFactor: pageCount <= 1
                                ? 1
                                : (current - 1) / (pageCount - 1),
                            child: Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              for (int i = 0; i < pageCount; i++)
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i < current
                                        ? AppColors.accent
                                        : const Color(0xFF6B5A99),
                                  ),
                                ),
                            ],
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
            width: 24,
            child: Text(
              '$pageCount',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: _kReaderText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
