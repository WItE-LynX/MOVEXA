import '../../../core/network/network_allowlist.dart';
import '../../home/models/home_models.dart';
import 'tmdb_models.dart';

/// A provider that can resolve Zangetsu-style hero title art. Kept separate
/// from [MetadataProvider] so every existing provider/fake compiles unchanged.
abstract class TitleArtworkProvider {
  /// The stylised logo and a text-free backdrop for [title], or null when the
  /// provider has no artwork for it.
  Future<TitleArtwork?> titleArtwork(MediaTitle title);
}

/// Zangetsu-style hero title art: the TMDB title logo (the colourful name that
/// belongs to the artwork) plus a clean, text-free backdrop for the full-bleed
/// hero. Both come from the one `/images` response.
class TitleArtwork {
  const TitleArtwork({this.logoUrl, this.backdropUrl});

  /// Stylised title PNG, requested at `w500` (TMDB logo files are already
  /// transparent and wide, so this is enough for a 300 dp title slot).
  final String? logoUrl;

  /// Text-free wide backdrop, requested at `original` for the hero.
  final String? backdropUrl;

  bool get isEmpty => logoUrl == null && backdropUrl == null;

  /// Picks the English logo when TMDB has one, then the first logo; the
  /// backdrop without printed text when one exists, then the best-voted one;
  /// a poster only when TMDB has no backdrop at all.
  static TitleArtwork fromTmdbImages(TmdbImages images) {
    String? logoPath;
    for (final TmdbImage image in images.logos) {
      if (image.language == 'en') {
        logoPath = image.path;
        break;
      }
      logoPath ??= image.path;
    }

    String? backdropPath;
    for (final TmdbImage image in images.backdrops) {
      if (image.language == null) {
        backdropPath = image.path;
        break;
      }
    }
    backdropPath ??=
        images.backdrops.isEmpty ? null : images.backdrops.first.path;
    backdropPath ??= images.posters.isEmpty ? null : images.posters.first.path;

    return TitleArtwork(
      logoUrl: NetworkAllowlist.tmdbImage(logoPath, size: 'w500')?.toString(),
      backdropUrl: NetworkAllowlist.tmdbImage(backdropPath, size: 'original')
          ?.toString(),
    );
  }
}
