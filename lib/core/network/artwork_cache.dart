import 'dart:async';

import 'package:flutter/widgets.dart';

import 'network_allowlist.dart';
import 'network_images.dart';

/// CR-63(c): one place for display-size artwork requests and prefetching.
///
/// Every network image is decoded at the size it is painted (`cacheWidth`,
/// optional `cacheHeight`) instead of the full provider size. Prefetching only
/// starts while the decoded cache is below [prefetchBudgetBytes]; the user's
/// Cache limit still governs Flutter's own image cache budget.
class ArtworkCache {
  const ArtworkCache._();

  /// A cold feed must never double the resident image set just by prefetching.
  static const int prefetchBudgetBytes = 128 * 1024 * 1024;

  static final Set<String> _pending = <String>{};

  /// Test hook: records prefetch requests without touching the network.
  @visibleForTesting
  static Future<void> Function(
    BuildContext context,
    String? url, {
    required int width,
    int? height,
  })? debugPrecache;

  static bool allows(String? url) {
    if (url == null || url.isEmpty) return false;
    if (!NetworkImageGate.isAllowed()) return false;
    final Uri? uri = Uri.tryParse(url);
    return uri != null && NetworkAllowlist.isAllowed(uri);
  }

  /// The same provider key [Image.network] creates, so a prefetched decode is
  /// reused by the visible widget instead of fetched twice.
  static ImageProvider<Object>? providerFor(
    String? url, {
    required int width,
    int? height,
    ResizeImagePolicy policy = ResizeImagePolicy.exact,
  }) {
    if (!allows(url)) return null;
    return ResizeImage(
      NetworkImage(url!),
      width: width,
      height: height,
      policy: policy,
    );
  }

  static bool get hasPrefetchBudget =>
      PaintingBinding.instance.imageCache.currentSizeBytes <
      prefetchBudgetBytes;

  /// Logical pixels to physical decode pixels, clamped so a tablet does not
  /// request a 4K decode for a 112 dp card.
  static int decodeWidth(
    BuildContext context,
    double logicalWidth, {
    int max = 1440,
  }) {
    final double devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    return (logicalWidth * devicePixelRatio).round().clamp(1, max);
  }

  static Future<void> precache(
    BuildContext context,
    String? url, {
    required int width,
    int? height,
    ResizeImagePolicy policy = ResizeImagePolicy.exact,
  }) async {
    if (debugPrecache != null) {
      await debugPrecache!(context, url, width: width, height: height);
      return;
    }
    if (!hasPrefetchBudget) return;
    final ImageProvider<Object>? provider =
        providerFor(url, width: width, height: height, policy: policy);
    if (provider == null) return;
    if (PaintingBinding.instance.imageCache.containsKey(provider)) return;
    if (!_pending.add(url!)) return;
    try {
      await precacheImage(
        provider,
        context,
        onError: (Object error, StackTrace? stackTrace) {},
      );
    } finally {
      _pending.remove(url);
    }
  }

  static void precacheAll(
    BuildContext context,
    Iterable<String?> urls, {
    required int width,
    int? height,
    ResizeImagePolicy policy = ResizeImagePolicy.exact,
  }) {
    for (final String? url in urls) {
      if (!hasPrefetchBudget) break;
      if (url == null || url.isEmpty) continue;
      unawaited(
        precache(
          context,
          url,
          width: width,
          height: height,
          policy: policy,
        ),
      );
    }
  }

  /// True once the surface is about 70 % through its scrollable extent.
  static bool atPrefetchPoint(
    ScrollMetrics metrics, {
    double threshold = 0.7,
  }) {
    if (!metrics.hasContentDimensions || metrics.maxScrollExtent <= 0) {
      return false;
    }
    return metrics.pixels >= metrics.maxScrollExtent * threshold;
  }

  /// First item index of the next page for a surface at [progress].
  static int nextPrefetchIndex(int itemCount, double progress) {
    if (itemCount <= 0) return 0;
    return (itemCount * progress.clamp(0.0, 1.0)).floor().clamp(0, itemCount);
  }
}
