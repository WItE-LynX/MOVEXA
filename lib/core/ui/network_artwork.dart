import 'package:flutter/material.dart';

import '../network/network_allowlist.dart';
import '../network/network_images.dart';

/// Remote artwork with the allowlist and the user's image policy applied.
/// Returns [child] (usually a gradient) when loading is disabled or fails.
class NetworkArtwork extends StatelessWidget {
  const NetworkArtwork({
    super.key,
    required this.url,
    this.cacheWidth = 360,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String? url;
  final int cacheWidth;
  final BoxFit fit;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final Widget? placeholder = fallback;
    final Uri? uri = url == null ? null : Uri.tryParse(url!);
    if (uri == null ||
        !NetworkImageGate.isAllowed() ||
        !NetworkAllowlist.isAllowed(uri)) {
      return placeholder ?? const SizedBox.shrink();
    }
    return Image.network(
      url!,
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
          placeholder ?? const SizedBox.shrink(),
      loadingBuilder: (
        BuildContext context,
        Widget child,
        ImageChunkEvent? progress,
      ) =>
          progress == null ? child : (placeholder ?? const SizedBox.shrink()),
    );
  }
}
