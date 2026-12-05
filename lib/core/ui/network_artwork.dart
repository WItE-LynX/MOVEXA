import 'package:flutter/material.dart';

import '../network/artwork_cache.dart';

/// Remote artwork with the allowlist and the user's image policy applied.
/// Returns [fallback] (usually a gradient) when loading is disabled or fails.
///
/// CR-63(c): the decode is requested at the painted size, and the provider key
/// matches [ArtworkCache] prefetches so a warm rail paints without decoding
/// the full-size provider image again.
class NetworkArtwork extends StatelessWidget {
  const NetworkArtwork({
    super.key,
    required this.url,
    this.cacheWidth = 360,
    this.cacheHeight,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String? url;
  final int cacheWidth;
  final int? cacheHeight;
  final BoxFit fit;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final Widget placeholder = fallback ?? const SizedBox.shrink();
    final ImageProvider<Object>? provider = ArtworkCache.providerFor(
      url,
      width: cacheWidth,
      height: cacheHeight,
    );
    if (provider == null) return placeholder;
    return Image(
      image: provider,
      fit: fit,
      filterQuality: FilterQuality.low,
      gaplessPlayback: true,
      errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
          placeholder,
      loadingBuilder: (
        BuildContext context,
        Widget child,
        ImageChunkEvent? progress,
      ) =>
          progress == null ? child : placeholder,
    );
  }
}
