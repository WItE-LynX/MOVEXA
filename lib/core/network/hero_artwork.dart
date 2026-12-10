import 'package:flutter/widgets.dart';

/// Zangetsu-style hero artwork rules, ported onto MOVEXA's image pipeline.
///
/// The Home hero is full-bleed and tall, so a list-sized TMDB file (`w780`)
/// looks soft and "zoomed in" once it is scaled to the phone's physical
/// pixels. The same file is requested at `original` instead, and decoded to a
/// box that bounds both edges so a wide backdrop stays sharp without turning
/// into a 4K bitmap.
class HeroArtwork {
  const HeroArtwork._();

  /// The widest a full-bleed hero bitmap is decoded. A wide backdrop needs
  /// roughly this many pixels to fill a tall phone frame without stretching.
  static const int decodeMaxWidth = 2400;

  /// Rewrites a TMDB image URL to the `original` file. Other hosts (AniList,
  /// callers' own servers) keep the URL they were given.
  static String? original(String? url) {
    final String? value = url?.trim();
    if (value == null || value.isEmpty) return null;
    if (!value.contains('image.tmdb.org/t/p/')) return value;
    return value.replaceFirst(RegExp(r'/t/p/[^/]+/'), '/t/p/original/');
  }

  /// The wide backdrop is the hero's first choice — the title is drawn on top
  /// as its own logo — and the portrait poster is the fallback when no
  /// backdrop exists.
  static String? resolved({String? banner, String? poster}) {
    return original(banner) ?? original(poster);
  }

  /// Physical width used for the hero decode. Never below [decodeMaxWidth], so
  /// a wide backdrop is not enlarged after the fact.
  static int decodeWidth(BuildContext context) {
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    final int physical = (MediaQuery.sizeOf(context).width * dpr).round();
    return physical > decodeMaxWidth ? physical : decodeMaxWidth;
  }

  /// Height bound for the same decode, with Zangetsu's 15 % headroom so the
  /// crop never runs out of pixels. Both bounds are applied with
  /// [ResizeImagePolicy.fit], so the aspect ratio is preserved.
  static int decodeHeight(BuildContext context, double logicalHeight) {
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    return (logicalHeight * dpr * 1.15).round();
  }
}
