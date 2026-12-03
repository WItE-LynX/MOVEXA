import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/player_platform.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';

/// S34 - Manga reader.
///
/// Paged, zoomable, local sample pages. No network image, no automatic
/// translation fetch and no source switch on a failed page. CR-43 wires every
/// manga preference exposed in Settings to this screen.
class MangaReaderScreen extends StatefulWidget {
  const MangaReaderScreen({
    super.key,
    required this.entry,
    this.chapter = 1,
    this.initialPage = 0,
  });

  final CatalogueEntry entry;
  final int chapter;
  final int initialPage;

  @override
  State<MangaReaderScreen> createState() => _MangaReaderScreenState();
}

class _MangaReaderScreenState extends State<MangaReaderScreen> {
  late final PageController _controller;
  late int _chapter = widget.chapter;
  late int _page =
      widget.initialPage.clamp(0, MockReader.mangaPageCount).toInt();
  bool _chrome = true;
  bool _translation = false;
  bool _platformApplied = false;
  AppSettingsController? _settings;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: _page);
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveProgress());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = AppSettingsScope.of(context);
    if (_platformApplied) return;
    _platformApplied = true;
    final AppSettingsController settings = _settings!;
    unawaited(PlayerPlatform.setKeepScreenOn(
      settings.getPref<bool>('reader.manga.keepScreenOn', true),
    ));
    final double brightness =
        settings.getPref<double>('reader.manga.brightness', 0);
    if (brightness > 0) {
      unawaited(PlayerPlatform.setBrightness(brightness));
    }
    if (settings.getPref<bool>('reader.manga.volumeKeys', false)) {
      unawaited(PlayerPlatform.setVolumeKeysEnabled(true));
      PlayerPlatform.onVolumeKey((bool up) {
        if (!mounted) return;
        _goToPage(up ? _page + 1 : _page - 1);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    PlayerPlatform.clearVolumeKeyHandler();
    unawaited(PlayerPlatform.setVolumeKeysEnabled(false));
    unawaited(PlayerPlatform.setBrightness(-1));
    unawaited(PlayerPlatform.setKeepScreenOn(false));
    super.dispose();
  }

  void _saveProgress() {
    if (!mounted) return;
    final int totalChapters =
        widget.entry.title.episodes <= 0 ? 1 : widget.entry.title.episodes;
    final double within = (_page + 1) / MockReader.mangaPageCount;
    final double percent =
        (((_chapter - 1) + within) / totalChapters).clamp(0, 1).toDouble();
    AppSettingsScope.of(context).recordProgress(
      titleId: widget.entry.id,
      contentType: widget.entry.contentType,
      unit: 'Chapter $_chapter · page ${_page + 1}',
      percent: percent,
      chapter: _chapter,
      page: _page,
    );
  }

  void _goToPage(int page) {
    const int max = MockReader.mangaPageCount;
    final int target = page.clamp(0, max).toInt();
    _controller.animateToPage(
      target,
      duration: AppDurations.normal,
      curve: AppCurves.standard,
    );
  }

  void _handleTap(TapAction action) {
    switch (action) {
      case TapAction.previousPage:
        _goToPage(_page - 1);
        break;
      case TapAction.nextPage:
        _goToPage(_page + 1);
        break;
      case TapAction.toggleControls:
        setState(() => _chrome = !_chrome);
        break;
    }
  }

  void _handleZoneTap(double x, double width) {
    final AppSettingsController settings = _settings!;
    final bool invert =
        settings.getPref<bool>('reader.manga.invertTapZones', false);
    if (x < width * 0.3) {
      _handleTap(invert ? settings.tapRight : settings.tapLeft);
    } else if (x > width * 0.7) {
      _handleTap(invert ? settings.tapLeft : settings.tapRight);
    } else {
      _handleTap(settings.tapCenter);
    }
  }

  Color _pageBackground(AppSettingsController settings, Color themed) {
    return switch (settings.getPref<String>('reader.manga.background', 'Black')) {
      'White' => const Color(0xFFF4F1EA),
      'Grey' => const Color(0xFF3A3A40),
      'Black' => Colors.black,
      _ => themed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final ReaderTheme theme = settings.mangaTheme;
    final Color themedSurface = switch (theme) {
      ReaderTheme.dark => AppColors.readerDarkBg,
      ReaderTheme.sepia => AppColors.readerSepiaBg,
      ReaderTheme.light => AppColors.readerLightBg,
    };
    final Color surface = _pageBackground(settings, themedSurface);
    final Color ink = switch (theme) {
      ReaderTheme.dark => AppColors.textPrimary,
      ReaderTheme.sepia => AppColors.readerSepiaText,
      ReaderTheme.light => AppColors.readerLightText,
    };
    final bool vertical = settings.mangaDirection == MangaDirection.vertical;
    final bool reverse = settings.mangaDirection == MangaDirection.rightToLeft;
    final String orientation =
        settings.getPref<String>('reader.manga.orientation', 'Landscape');
    final double webtoonPadding =
        settings.getPref<double>('reader.manga.webtoonPadding', 0);
    final bool overlay =
        settings.getPref<bool>('reader.manga.pageNumberOverlay', true);
    final bool grayscale =
        settings.getPref<bool>('reader.manga.grayscale', false);
    final bool invertColours =
        settings.getPref<bool>('reader.manga.invert', false);
    final bool doubleTapZoom =
        settings.getPref<bool>('reader.manga.doubleTapZoom', true);
    final String scale =
        settings.getPref<String>('reader.manga.imageScale', 'Fit width');

    return FullscreenLandscape(
      mode: orientation,
      child: Scaffold(
        key: const ValueKey<String>('manga-reader'),
        backgroundColor: surface,
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSizes.readerTopBarHeight,
                  ),
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTapUp: (TapUpDetails details) => _handleZoneTap(
                          details.localPosition.dx,
                          constraints.maxWidth,
                        ),
                        child: PageView.builder(
                          key: const ValueKey<String>('manga-pages'),
                          controller: _controller,
                          reverse: reverse,
                          scrollDirection:
                              vertical ? Axis.vertical : Axis.horizontal,
                          itemCount: MockReader.mangaPageCount + 1,
                          onPageChanged: (int page) {
                            setState(() => _page = page);
                            if (page < MockReader.mangaPageCount) {
                              _saveProgress();
                            }
                          },
                          itemBuilder: (BuildContext context, int index) {
                            if (index == MockReader.mangaPageCount) {
                              return _EndCard(
                                chapter: _chapter,
                                ink: ink,
                                onNext: () {
                                  setState(() {
                                    _chapter += 1;
                                    _page = 0;
                                  });
                                  _controller.jumpToPage(0);
                                  _saveProgress();
                                },
                              );
                            }
                            Widget illustration = SizedBox(
                              width: 400,
                              height: 600,
                              child: _MangaPage(
                                page: index,
                                chapter: _chapter,
                                ink: ink,
                                palette: palette,
                              ),
                            );
                            if (grayscale) {
                              illustration = ColorFiltered(
                                colorFilter: const ColorFilter.matrix(
                                  <double>[
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0.2126, 0.7152, 0.0722, 0, 0,
                                    0, 0, 0, 1, 0,
                                  ],
                                ),
                                child: illustration,
                              );
                            }
                            if (invertColours) {
                              illustration = ColorFiltered(
                                colorFilter: const ColorFilter.matrix(
                                  <double>[
                                    -1, 0, 0, 0, 255,
                                    0, -1, 0, 0, 255,
                                    0, 0, -1, 0, 255,
                                    0, 0, 0, 1, 0,
                                  ],
                                ),
                                child: illustration,
                              );
                            }
                            final BoxFit fit = switch (scale) {
                              'Fit screen' => BoxFit.contain,
                              'Fit height' => BoxFit.fitHeight,
                              'Original' => BoxFit.none,
                              'Smart fit' => BoxFit.cover,
                              _ => BoxFit.fitWidth,
                            };
                            return Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: vertical
                                    ? webtoonPadding
                                    : AppSpacing.x3,
                                vertical: AppSpacing.x3,
                              ),
                              child: _ZoomablePage(
                                enabled: doubleTapZoom,
                                child: FittedBox(
                                  fit: fit,
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.hardEdge,
                                  child: illustration,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (overlay && _page < MockReader.mangaPageCount)
                Positioned(
                  right: AppSpacing.x4,
                  bottom: _chrome
                      ? AppSizes.readerBottomBarHeight + AppSpacing.x2
                      : AppSpacing.x4,
                  child: IgnorePointer(
                    child: Container(
                      key: const ValueKey<String>('manga-page-overlay'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x2,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '${_page + 1} / ${MockReader.mangaPageCount}',
                        style: AppText.caption,
                      ),
                    ),
                  ),
                ),
              _Chrome(
                visible: _chrome,
                top: _TopChrome(
                  title: widget.entry.title.title,
                  chapter: _chapter,
                  onBack: () => Navigator.of(context).maybePop(),
                  onTranslation: () {
                    setState(() => _translation = !_translation);
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          _translation
                              ? 'Translation overlay is on. A user-supplied key '
                                  'is required before any fetch.'
                              : 'Translation overlay is off. No automatic fetch '
                                  'is performed.',
                        ),
                      ),
                    );
                  },
                  translationOn: _translation,
                ),
                bottom: _BottomChrome(
                  page: _page,
                  pageCount: MockReader.mangaPageCount,
                  onPrevious: () => _goToPage(_page - 1),
                  onNext: () => _goToPage(_page + 1),
                  onSlider: (double value) => _goToPage(value.round()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// InteractiveViewer with a double-tap zoom toggle. Pinch and pan always work;
/// [enabled] controls only the double-tap shortcut.
class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({required this.enabled, required this.child});

  final bool enabled;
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
        minScale: 1,
        maxScale: 4,
        child: widget.child,
      ),
    );
  }
}

class _MangaPage extends StatelessWidget {
  const _MangaPage({
    required this.page,
    required this.chapter,
    required this.ink,
    required this.palette,
  });

  final int page;
  final int chapter;
  final Color ink;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradient =
        AppColors.posterGradients[page % AppColors.posterGradients.length];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
            ),
            child: Row(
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
          ),
          const SizedBox(height: AppSpacing.x3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x3,
              ),
              child: Column(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: gradient,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.poster),
                      ),
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.x4),
                          child: Container(
                            width: 120,
                            height: 6,
                            color: ink.withValues(alpha: 0.22),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: Container(
                            decoration: BoxDecoration(
                              color: palette.surface2,
                              borderRadius: BorderRadius.circular(
                                AppRadius.poster,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        Expanded(
                          flex: 3,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: gradient.reversed.toList(),
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.poster,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _EndCard extends StatelessWidget {
  const _EndCard({
    required this.chapter,
    required this.ink,
    required this.onNext,
  });

  final int chapter;
  final Color ink;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Center(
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
              'Progress is saved locally. The next chapter is a local sample.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(
                color: ink.withValues(alpha: 0.70),
              ),
            ),
            const SizedBox(height: AppSpacing.x5),
            FilledButton.icon(
              key: const ValueKey<String>('manga-next-chapter'),
              onPressed: onNext,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Next chapter'),
            ),
          ],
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

class _TopChrome extends StatelessWidget {
  const _TopChrome({
    required this.title,
    required this.chapter,
    required this.onBack,
    required this.onTranslation,
    required this.translationOn,
  });

  final String title;
  final int chapter;
  final VoidCallback onBack;
  final VoidCallback onTranslation;
  final bool translationOn;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.readerTopBarHeight,
      child: Container(
        key: const ValueKey<String>('manga-top-chrome'),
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
          AppSpacing.x2,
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
                    'Chapter $chapter · Manga',
                    style: AppText.listSubtitle,
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey<String>('manga-translation'),
              tooltip: 'Translation overlay',
              onPressed: onTranslation,
              icon: Icon(
                translationOn
                    ? Icons.translate_rounded
                    : Icons.translate_outlined,
                color: translationOn ? AppColors.accent : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomChrome extends StatelessWidget {
  const _BottomChrome({
    required this.page,
    required this.pageCount,
    required this.onPrevious,
    required this.onNext,
    required this.onSlider,
  });

  final int page;
  final int pageCount;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<double> onSlider;

  @override
  Widget build(BuildContext context) {
    final int shown = page.clamp(0, pageCount - 1).toInt() + 1;
    return Container(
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
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: 'Previous page',
            onPressed: page <= 0 ? null : onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$shown / $pageCount',
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Slider(
                  value: page.clamp(0, pageCount - 1).toDouble(),
                  min: 0,
                  max: (pageCount - 1).toDouble(),
                  divisions: pageCount - 1,
                  onChanged: onSlider,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: page >= pageCount ? null : onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
