import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';

/// One seam for catalogue metadata. The real implementation is AniList; the
/// local sample catalogue implements the same interface so Movies & Series and
/// offline mode keep working without a second code path.
abstract class MetadataProvider {
  Future<HomeFeed> home(ContentType type, {bool kidsMode = false});

  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false,
  });

  Future<List<MediaTitle>> browse({
    required ContentType type,
    List<String> genres = const <String>[],
    List<String> tags = const <String>[],
    String? format,
    String? status,
    String? season,
    int? seasonYear,
    int? minScore,
    String? country,
    String sort = 'POPULARITY_DESC',
    int page = 1,
    bool kidsMode = false,
  });

  Future<TitleMetadataBundle?> details(String id, {bool kidsMode = false});

  Future<List<String>> genres();

  /// The fictional Movies & Series group never leaves the local catalogue.
  bool get supportsMoviesAndSeries;
}
