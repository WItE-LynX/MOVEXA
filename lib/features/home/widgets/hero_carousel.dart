import 'package:flutter/material.dart';

import '../../../core/network/artwork_cache.dart';
import '../../../core/network/hero_artwork.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/artwork.dart';
import '../../../core/ui/press_scale.dart';
import '../../metadata/data/metadata_service.dart';
import '../../metadata/data/title_artwork.dart';
import '../models/home_models.dart';

/// Full-bleed cinematic hero from the Phase 2.2 reference.
///
/// The artwork runs behind the status bar and the Home top bar. Title/logo,
/// tracked metadata and the white View Details pill are centred near the
/// bottom, with the page dots on the black band underneath.
class HeroCarousel extends StatelessWidget {
  const HeroCarousel({
    super.key,
    required this.items,
    required this.controller,
    required this.index,
    required this.onPageChanged,
    required this.onOpen,
    required this.onInfo,
    this.reduceMotion = false,
    this.artworkMotion,
    this.bottomInset = 0,
  });

  final List<MediaTitle> items;
  final PageController controller;
  final int index;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<MediaTitle> onOpen;
  final ValueChanged<MediaTitle> onInfo;
  final bool reduceMotion;

  /// Controls only the slow artwork drift. Defaults to the opposite of
  /// [reduceMotion]. Home keeps the drift running under automatic Performance
  /// mode, and freezes it only for an explicit Reduce motion / Animation off
  /// choice, just like the Who's watching background.
  final bool? artworkMotion;

  /// Extra space kept clear at the bottom for the quick-action overlay. The
  /// page dots and the title block move up by the same amount so the hero can
  /// extend behind the Schedule & lists / Genres row without covering it.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final double height =
        MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          PageView.builder(
            controller: controller,
            itemCount: items.length,
            onPageChanged: onPageChanged,
            itemBuilder: (BuildContext context, int pageIndex) {
              final MediaTitle title = items[pageIndex];
              return _HeroPage(
                key: ValueKey<String>('hero-page-$pageIndex'),
                title: title,
                controller: controller,
                pageIndex: pageIndex,
                parallaxAmount: reduceMotion ? 0 : AppSizes.heroParallax,
                heroTag: reduceMotion ? null : 'home-hero-${title.id}',
                reduceMotion:
                    artworkMotion == null ? reduceMotion : !artworkMotion!,
                bottomInset: bottomInset,
                onOpen: () => onOpen(title),
                onInfo: () => onInfo(title),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 12 + bottomInset,
            child: Center(
              child: _PageDots(
                controller: controller,
                initialIndex: index,
                count: items.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.controller,
    required this.initialIndex,
    required this.count,
  });

  final PageController controller;
  final int initialIndex;
  final int count;

  @override
  Widget build(BuildContext context) {
    // Repaint only the dots when the hero page changes. Previously the parent
    // HomeScreen rebuilt nine rails on every auto-rotation or swipe.
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        int current = initialIndex;
        if (controller.hasClients && controller.position.hasContentDimensions) {
          final double? page = controller.page;
          if (page != null) {
            current = page.round().clamp(0, count - 1);
          }
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int page = 0; page < count; page++)
              AnimatedContainer(
                duration: AppDurations.fast,
                curve: Curves.easeOut,
                width: page == current ? 13 : 4,
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: page == current
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HeroPage extends StatefulWidget {
  const _HeroPage({
    super.key,
    required this.title,
    required this.onOpen,
    required this.onInfo,
    this.controller,
    this.pageIndex = 0,
    this.parallaxAmount = 0,
    this.heroTag,
    this.reduceMotion = false,
    this.bottomInset = 0,
  });

  final MediaTitle title;
  final VoidCallback onOpen;
  final VoidCallback onInfo;
  final PageController? controller;
  final int pageIndex;
  final double parallaxAmount;
  final String? heroTag;
  final bool reduceMotion;
  final double bottomInset;

  @override
  State<_HeroPage> createState() => _HeroPageState();
}

class _HeroPageState extends State<_HeroPage>
    with SingleTickerProviderStateMixin {
  /// Title logo + text-free backdrop, resolved once per title.
  TitleArtwork? _artwork;

  /// Artwork-only drift. The text/logo layers stay outside this controller so
  /// their position and size never move.
  late final AnimationController _artworkZoom;
  bool _isCurrent = false;

  @override
  void initState() {
    super.initState();
    _artworkZoom = AnimationController(
      vsync: this,
      duration: AppDurations.heroArtworkZoom,
    );
    widget.controller?.addListener(_syncArtworkZoom);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncArtworkZoom());
    _loadArtwork();
  }

  @override
  void didUpdateWidget(_HeroPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_syncArtworkZoom);
      widget.controller?.addListener(_syncArtworkZoom);
      _syncArtworkZoom();
    }
    if (oldWidget.reduceMotion != widget.reduceMotion) {
      if (widget.reduceMotion) {
        _artworkZoom
          ..stop()
          ..value = 0;
      } else {
        _syncArtworkZoom();
      }
    }
    if (oldWidget.title.id != widget.title.id) {
      _artwork = null;
      _isCurrent = false;
      _artworkZoom
        ..stop()
        ..value = 0;
      _syncArtworkZoom();
      _loadArtwork();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_syncArtworkZoom);
    _artworkZoom.dispose();
    super.dispose();
  }

  /// Starts the slow drift only while this page is the one on screen. A page
  /// therefore always starts at natural scale and never reaches full zoom
  /// before the 5 s rotation moves on.
  void _syncArtworkZoom() {
    if (!mounted || widget.reduceMotion) return;
    final PageController? pages = widget.controller;
    if (pages == null || !pages.hasClients) {
      if (!_isCurrent) {
        _isCurrent = true;
        _artworkZoom.forward(from: 0);
      }
      return;
    }
    if (!pages.position.hasContentDimensions) return;
    final double? page = pages.page;
    if (page == null) return;
    final bool current = page.round() == widget.pageIndex;
    if (current == _isCurrent) return;
    _isCurrent = current;
    if (current) {
      _artworkZoom.forward(from: 0);
    } else {
      _artworkZoom.stop();
    }
  }

  Future<void> _loadArtwork() async {
    final String id = widget.title.id;
    final TitleArtwork? artwork =
        await MetadataService.instance.titleArtwork(widget.title);
    if (!mounted || artwork == null || widget.title.id != id) return;
    setState(() => _artwork = artwork);
  }

  @override
  Widget build(BuildContext context) {
    final MediaTitle title = widget.title;
    final AppPalette palette = AppPalette.of(context);
    final String genres = title.genres.take(2).join(' · ').toUpperCase();
    final List<String> metaParts = <String>[
      if (genres.isNotEmpty) genres,
      if (title.episodeLabel.isNotEmpty) title.episodeLabel.toUpperCase(),
    ];
    final String meta = metaParts.join(' · ');
    final double heroHeight =
        MediaQuery.sizeOf(context).height * AppSizes.heroHeightFraction;
    // Hero decode: request the original file for TMDB artwork and
    // bound the decode by both edges, so a wide backdrop stays sharp in a
    // tall frame instead of being enlarged and looking "zoomed".
    final int imageCacheWidth = HeroArtwork.decodeWidth(context);
    final int imageCacheHeight = HeroArtwork.decodeHeight(context, heroHeight);
    final String? artUrl = _artwork?.backdropUrl ??
        HeroArtwork.resolved(banner: title.bannerUrl, poster: title.posterUrl);
    // CR-19: cover fit fills the frame at the natural artwork scale. The
    // artwork is not oversized any more, so the parallax offset is zero and
    // the clip can never expose the page edge.
    //
    // CR-22: only this artwork listens to the page controller. The PageView
    // and the text/gradient layers are no longer rebuilt on every scroll tick.
    Widget artwork = AnimatedBuilder(
      animation: widget.controller ?? const AlwaysStoppedAnimation<double>(0),
      builder: (BuildContext context, Widget? child) {
        double page = widget.pageIndex.toDouble();
        final PageController? pages = widget.controller;
        if (pages != null &&
            pages.hasClients &&
            pages.position.hasContentDimensions) {
          page = pages.page ?? page;
        }
        final double delta =
            (page - widget.pageIndex).clamp(-1.0, 1.0).toDouble();
        return ClipRect(
          child: Transform.translate(
            offset: Offset(delta * widget.parallaxAmount, 0),
            child: child,
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _artworkZoom,
        builder: (BuildContext context, Widget? child) {
          final double t = Curves.easeInOut.transform(_artworkZoom.value);
          return Transform.scale(
            // Artwork only: the gradient, logo and text layers sit outside.
            scale: AppSizes.heroArtworkZoom +
                t * AppSizes.heroArtworkZoomAmount,
            alignment: Alignment.center,
            child: child,
          );
        },
        child: RepaintBoundary(
          child: Artwork(
            artIndex: title.artIndex,
            asset: title.artAsset,
            seed: title.title,
            glyphSize: 220,
            glyphOpacity: 0.09,
            glyphAlignment: Alignment.topCenter,
            imageUrl: artUrl,
            imageCacheWidth: imageCacheWidth,
            imageCacheHeight: imageCacheHeight,
            imageResizePolicy: ResizeImagePolicy.fit,
            imageAlignment: Alignment.topCenter,
          ),
        ),
      ),
    );
    // The slow drift and parallax repaint only this layer; the gradient,
    // logo, metadata and buttons sit outside the boundary.
    artwork = RepaintBoundary(child: artwork);
    if (widget.heroTag != null) {
      artwork = Hero(tag: widget.heroTag!, child: artwork);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onOpen,
      onLongPress: widget.onInfo,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          artwork,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.black.withValues(alpha: 0.58),
                  Colors.black.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
                stops: const <double>[0, 0.32, 0.58],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.30),
                  palette.bg,
                ],
                stops: const <double>[0.34, 0.64, 1],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                28,
                0,
                28,
                42 + widget.bottomInset,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.heroTitleMaxWidth,
                    ),
                    child: _HeroTitle(title: title, logoUrl: _artwork?.logoUrl),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    // The hero sits on dark artwork, so its copy stays light in
                    // both themes; the light-theme text mapping must not apply.
                    style: AppText.heroMeta.copyWith(
                      color: const Color(0xFFC9C9C9),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ViewDetailsButton(onTap: widget.onOpen),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTitle extends StatelessWidget {
  const _HeroTitle({required this.title, this.logoUrl});

  final MediaTitle title;

  /// TMDB's stylised title logo. Text stays the fallback when
  /// there is no logo, images are disabled, or the file fails to load.
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    if (title.logoAsset != null) {
      return Image.asset(
        title.logoAsset!,
        height: 58,
        fit: BoxFit.contain,
        errorBuilder: (BuildContext context, Object error, StackTrace? _) {
          return _text();
        },
      );
    }
    final ImageProvider<Object>? logo = ArtworkCache.providerFor(
      logoUrl,
      width: ArtworkCache.decodeWidth(
        context,
        AppSizes.heroTitleMaxWidth,
        max: 720,
      ),
    );
    if (logo != null) {
      return SizedBox(
        key: const ValueKey<String>('hero-title-logo'),
        height: AppSizes.heroLogoHeight,
        child: Image(
          image: logo,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (BuildContext context, Object error, StackTrace? _) {
            return _text();
          },
        ),
      );
    }
    return _text();
  }

  Widget _text() {
    return Text(
      title.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: AppText.heroTitle.copyWith(color: Colors.white),
    );
  }
}

class _ViewDetailsButton extends StatelessWidget {
  const _ViewDetailsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      haptic: true,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey<String>('hero-view-details'),
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: AppSizes.heroButtonHeight,
            constraints: const BoxConstraints(
              minWidth: AppSizes.heroButtonMinWidth,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            // No alignment here: a Container alignment expands to the whole
            // hero column, which made the pill full-width. The Center keeps
            // the pill hugging its label, and the Column centres it.
            child: Center(
              widthFactor: 1,
              child: Text(
                'View Details',
                textAlign: TextAlign.center,
                style: AppText.heroButton,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
