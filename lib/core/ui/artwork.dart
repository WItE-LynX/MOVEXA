import 'package:flutter/material.dart';

import '../diagnostics/tmdb_diagnostics.dart';
import '../network/artwork_cache.dart';
import '../network/network_allowlist.dart';
import '../network/network_images.dart';
import '../theme/app_theme.dart';

/// Deterministic local artwork with a drop-in slot for owned assets.
///
/// When [asset] is null (or fails to load) the widget paints a token gradient,
/// soft light orbs and a large initial. No network image is ever loaded.
class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.artIndex,
    this.asset,
    this.seed = '',
    this.child,
    this.glyphSize = 52,
    this.glyphOpacity = 0.14,
    this.glyphAlignment = Alignment.center,
    this.dim = 0,
    this.fit = BoxFit.cover,
    this.colors,
    this.imageUrl,
    this.imageCacheWidth = 360,
    this.imageCacheHeight,
    this.imageResizePolicy = ResizeImagePolicy.exact,
    this.imageAlignment = Alignment.center,
  });

  final int artIndex;
  final String? asset;

  /// CR-48: AniList artwork. Loaded only through [ArtworkCache] and the host
  /// allowlist; the gradient stays underneath as the fallback. CR-63(c) asks
  /// for a display-size decode via [imageCacheWidth]/[imageCacheHeight].
  final String? imageUrl;
  final int imageCacheWidth;
  final int? imageCacheHeight;

  /// `fit` preserves the aspect ratio when both cache bounds are supplied;
  /// `exact` is the poster/card default.
  final ResizeImagePolicy imageResizePolicy;

  /// Crop anchor for a cover-fit image. The hero anchors on the top so a
  /// poster's printed title block stays out of the frame.
  final Alignment imageAlignment;
  final String seed;
  final Widget? child;
  final double glyphSize;
  final double glyphOpacity;
  final Alignment glyphAlignment;
  final double dim;
  final BoxFit fit;

  /// Optional palette override. Genres use a different set per content type;
  /// when null the shared poster palette is used.
  final List<Color>? colors;

  String get _initial {
    if (seed.trim().isEmpty) return '?';
    return seed.trim().substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final List<Color> palette = colors ??
        AppColors.posterGradients[artIndex % AppColors.posterGradients.length];
    final Widget fallback = _GradientArtwork(
      colors: palette,
      initial: _initial,
      glyphSize: glyphSize,
      glyphOpacity: glyphOpacity,
      glyphAlignment: glyphAlignment,
    );

    final ImageProvider<Object>? networkProvider = ArtworkCache.providerFor(
      imageUrl,
      width: imageCacheWidth,
      height: imageCacheHeight,
      policy: imageResizePolicy,
    );
    if (networkProvider == null && imageUrl != null && imageUrl!.isNotEmpty) {
      final Uri? uri = Uri.tryParse(imageUrl!);
      final String reason = !NetworkImageGate.isAllowed()
          ? 'image-gate'
          : uri == null || !NetworkAllowlist.isAllowed(uri)
              ? 'allowlist'
              : 'invalid-url';
      TmdbDiagnostics.imageBlocked(url: imageUrl, reason: reason);
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // The gradient is always the bottom layer. While a network or bundled
        // image has no decoded frame yet (or fails) it stays visible instead of
        // leaving a transparent hole, so a poster never blinks out.
        fallback,
        if (asset != null)
          Image.asset(
            asset!,
            fit: fit,
            alignment: imageAlignment,
            filterQuality: FilterQuality.low,
            errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
                const SizedBox.shrink(),
          )
        else if (networkProvider != null)
          Image(
            image: networkProvider,
            fit: fit,
            alignment: imageAlignment,
            filterQuality: FilterQuality.low,
            gaplessPlayback: true,
            frameBuilder: (
              BuildContext context,
              Widget child,
              int? frame,
              bool wasSynchronouslyLoaded,
            ) {
              if (frame != null) {
                TmdbDiagnostics.image(url: imageUrl, success: true);
              }
              return frame == null ? const SizedBox.shrink() : child;
            },
            errorBuilder: (BuildContext context, Object error, StackTrace? _) {
              TmdbDiagnostics.image(
                url: imageUrl,
                success: false,
                errorClass: error is NetworkImageLoadException
                    ? 'http-${error.statusCode}'
                    : error.runtimeType.toString(),
              );
              return const SizedBox.shrink();
            },
          ),
        if (dim > 0)
          ColoredBox(color: Colors.black.withValues(alpha: dim.clamp(0, 1))),
        if (child != null) child!,
      ],
    );
  }
}

class _GradientArtwork extends StatelessWidget {
  const _GradientArtwork({
    required this.colors,
    required this.initial,
    required this.glyphSize,
    required this.glyphOpacity,
    required this.glyphAlignment,
  });

  final List<Color> colors;
  final String initial;
  final double glyphSize;
  final double glyphOpacity;
  final Alignment glyphAlignment;

  @override
  Widget build(BuildContext context) {
    final Color glow = colors.first;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
        ),
        Positioned(
          left: -70,
          top: -50,
          child: _Orb(color: glow, size: 230, opacity: 0.55),
        ),
        Positioned(
          right: -60,
          bottom: -40,
          child: _Orb(color: Colors.white, size: 180, opacity: 0.07),
        ),
        Positioned(
          left: -40,
          bottom: -90,
          child: _Orb(color: colors.last, size: 260, opacity: 0.55),
        ),
        Align(
          alignment: glyphAlignment,
          child: Text(
            initial,
            style: TextStyle(
              color: Colors.white.withValues(alpha: glyphOpacity),
              fontSize: glyphSize,
              fontWeight: FontWeight.w800,
              height: 1,
              letterSpacing: -2,
            ),
          ),
        ),
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
