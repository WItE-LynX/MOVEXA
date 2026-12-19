import 'package:flutter/material.dart';

/// Bundled guest avatar shown wherever a profile has no picture yet.
class GuestAvatarImage extends StatelessWidget {
  const GuestAvatarImage({
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  static const String assetPath = 'assets/branding/guest_avatar.png';

  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (
        BuildContext context,
        Object error,
        StackTrace? stackTrace,
      ) =>
          const SizedBox.shrink(),
    );
  }
}
