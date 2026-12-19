import '../../../core/content/content_filters.dart';
import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'tmdb_models.dart';

/// One seam for catalogue metadata. The real implementation is AniList; the
/// local sample catalogue implements the same interface so Movies & Series and
/// offline mode keep working without a second code path.
abstract class MetadataProvider {
  Future<HomeFeed> home(
    ContentType type, {
    bool kidsMode = false,
    bool adultMode = false,
  });

  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    int page = 1,
    bool kidsMode = false,
    bool adultMode = false,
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
    bool adultMode = false,
    List<String> formats = const <String>[],
    List<String> countries = const <String>[],
    List<String> originalLanguages = const <String>[],
    List<String> statuses = const <String>[],
    List<String> excludedGenres = const <String>[],
    int? yearFrom,
    int? yearTo,
    int? runtimeMin,
    int? runtimeMax,
  });

  /// CR-74: a Home rail chip backed by its own endpoint/query. Providers that
  /// cannot back the rail return an empty list and the chip is hidden.
  ///
  /// [filters] is only used by See All: the sheet's choices are merged into the
  /// chip's own query so a chip never silently drops a filter.
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false,
    bool adultMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async =>
      const <MediaTitle>[];

  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false,
    bool adultMode = false,
  });

  /// CR-75: TV season episodes for the details page. Only TMDB can back this;
  /// every other provider returns null and the UI keeps its normal empty state.
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async =>
      null;

  /// CR-76: apply Settings > Metadata language/region without a rebuild. A
  /// provider that has no locale keeps the default no-op.
  void updateLocale({required String language, required String region}) {}

  Future<List<String>> genres();

  /// The fictional Movies & Series group never leaves the local catalogue.
  bool get supportsMoviesAndSeries;
}

/// Optional provider capability for Schedule. Providers that cannot answer
/// simply do not implement it, so no fake method is needed on TMDB or test
/// doubles.
abstract class AiringScheduleProvider {
  Future<List<AiringScheduleSlot>> airingSchedule({
    DateTime? since,
    DateTime? until,
    int page = 1,
    int perPage = 50,
    bool kidsMode = false,
    bool adultMode = false,
  });
}
