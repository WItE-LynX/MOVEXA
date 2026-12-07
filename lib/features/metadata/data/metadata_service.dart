import '../../../core/content/content_filters.dart';
import '../../../core/content/content_type.dart';
import '../../../core/diagnostics/tmdb_diagnostics.dart';
import '../../../core/network/connectivity_probe.dart';
import '../../../core/network/network_allowlist.dart';
import '../../../core/network/network_images.dart';
import '../../../core/settings/app_settings.dart';
import '../../home/models/home_models.dart';
import 'anilist_models.dart';
import 'metadata_cache.dart';
import 'metadata_provider.dart';
import 'tmdb_models.dart';

/// App-wide metadata entry point. It is deliberately unconfigured in tests:
/// only `main()` wires a real network provider, so widget tests never open a
/// socket and never need a fake unless they inject one.
class MetadataService {
  MetadataService._();

  static final MetadataService instance = MetadataService._();

  MetadataProvider? provider;
  /// AniList serves anime, manga and novels while [provider] serves Movies &
  /// Series. Keeping both lets the app use TMDB and AniList at the same time
  /// without mixing their results.
  MetadataProvider? animeProvider;
  MetadataCacheStore? cache;
  AppSettingsController? settings;
  ConnectivityProbe connectivity = const ConnectivityProbe();
  bool _lastWifi = true;

  bool get isConfigured => provider != null || animeProvider != null;

  bool get online => isConfigured && (settings?.onlineMetadata ?? true);

  /// True when the configured provider can serve Movies & Series. Used by
  /// Search, Genres and See All to choose live TMDB results over SAMPLE.
  bool get moviesOnline => online && (provider?.supportsMoviesAndSeries ?? false);

  /// Images load only through the metadata layer and only when the user allows
  /// them. `Wi-Fi only` is checked against the local interface names.
  bool get imagesAllowed {
    if (!online) return false;
    final ImageLoadPolicy policy =
        settings?.loadImages ?? ImageLoadPolicy.always;
    if (policy == ImageLoadPolicy.always) return true;
    return _lastWifi;
  }

  bool get trailersAllowed {
    final TrailerAutoplayPolicy policy =
        settings?.autoplayTrailers ?? TrailerAutoplayPolicy.wifiOnly;
    switch (policy) {
      case TrailerAutoplayPolicy.always:
        return true;
      case TrailerAutoplayPolicy.wifiOnly:
        return _lastWifi;
      case TrailerAutoplayPolicy.off:
        return false;
    }
  }

  void configure({
    MetadataProvider? provider,
    MetadataProvider? animeProvider,
    required MetadataCacheStore cache,
    required AppSettingsController settings,
  }) {
    assert(
      provider != null || animeProvider != null,
      'At least one metadata provider must be configured',
    );
    this.provider = provider;
    this.animeProvider = animeProvider;
    this.cache = cache;
    this.settings = settings;
    NetworkImageGate.isAllowed = () => imagesAllowed;
    refreshConnectivity();
  }

  /// CR-76: Settings changes the TMDB locale without rebuilding the app.
  void updateMetadataLocale({
    required String language,
    required String region,
  }) {
    provider?.updateLocale(language: language, region: region);
  }

  Future<void> refreshConnectivity() async {
    _lastWifi = await connectivity.isWifi();
  }

  /// True when the configured provider can actually answer [type]. TMDB only
  /// serves Movies & Series; AniList only the other types. Home uses this to
  /// distinguish "no live provider" (SAMPLE is fine) from "live provider
  /// failed" (show a retry state, never SAMPLE).
  MetadataProvider? _providerFor(ContentType type) {
    if (type == ContentType.movieTv) {
      final MetadataProvider? source = provider;
      return source != null && source.supportsMoviesAndSeries ? source : null;
    }
    final MetadataProvider? anime = animeProvider;
    if (anime != null) return anime;
    final MetadataProvider? fallback = provider;
    if (fallback != null && !fallback.supportsMoviesAndSeries) return fallback;
    return null;
  }

  bool canServe(ContentType type) {
    if (!online) return false;
    return _providerFor(type) != null;
  }

  Future<HomeFeed?> home(ContentType type, {bool kidsMode = false}) async {
    final MetadataProvider? source = _providerFor(type);
    if (source == null || !online) return null;
    try {
      final HomeFeed feed = await source.home(type, kidsMode: kidsMode);
      if (feed.isEmpty) {
        TmdbDiagnostics.rail(
          railId: 'home',
          chipId: 'all',
          state: 'empty',
          reason: 'empty-feed',
        );
        return null;
      }
      return feed;
    } on Object catch (error) {
      TmdbDiagnostics.rail(
        railId: 'home',
        chipId: 'all',
        state: 'error',
        reason: error.runtimeType.toString(),
      );
      return null;
    }
  }

  Future<List<MediaTitle>> search(
    String query, {
    required ContentType type,
    bool kidsMode = false,
  }) async {
    final MetadataProvider? source = _providerFor(type);
    if (source == null || !online || query.trim().isEmpty) {
      return const <MediaTitle>[];
    }
    try {
      return await source.search(query, type: type, kidsMode: kidsMode);
    } on Object {
      return const <MediaTitle>[];
    }
  }

  /// Batch A6 CR-74: one entry point for See All and genre browsing. The
  /// provider decides which endpoint/filter shape applies.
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
    List<String> formats = const <String>[],
    List<String> countries = const <String>[],
    List<String> originalLanguages = const <String>[],
    List<String> statuses = const <String>[],
    List<String> excludedGenres = const <String>[],
    int? yearFrom,
    int? yearTo,
    int? runtimeMin,
    int? runtimeMax,
  }) async {
    final MetadataProvider? source = _providerFor(type);
    if (source == null || !online) return const <MediaTitle>[];
    if (type == ContentType.movieTv && !source.supportsMoviesAndSeries) {
      return const <MediaTitle>[];
    }
    try {
      return await source.browse(
        type: type,
        genres: genres,
        tags: tags,
        format: format,
        status: status,
        season: season,
        seasonYear: seasonYear,
        minScore: minScore,
        country: country,
        sort: sort,
        page: page,
        kidsMode: kidsMode,
        formats: formats,
        countries: countries,
        originalLanguages: originalLanguages,
        statuses: statuses,
        excludedGenres: excludedGenres,
        yearFrom: yearFrom,
        yearTo: yearTo,
        runtimeMin: runtimeMin,
        runtimeMax: runtimeMax,
      );
    } on Object {
      return const <MediaTitle>[];
    }
  }

  /// CR-74: Home rail chips use their own provider query. TMDB serves Movies
  /// & Series; AniList serves the other three types, so [type] selects the
  /// provider as well as the media vocabulary.
  Future<List<MediaTitle>> rail(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async {
    final ({List<MediaTitle> items, bool ok}) result = await railResult(
      railId,
      chipId: chipId,
      type: type,
      page: page,
      kidsMode: kidsMode,
      filters: filters,
    );
    return result.items;
  }

  /// Batch A6 follow-up: the same rail load, but a failed request is not
  /// flattened into an empty list. Home shows a retry state for `ok == false`
  /// and keeps a genuinely empty chip distinguishable.
  Future<({List<MediaTitle> items, bool ok})> railResult(
    String railId, {
    String chipId = 'all',
    ContentType type = ContentType.movieTv,
    int page = 1,
    bool kidsMode = false,
    ContentFilters filters = const ContentFilters(),
  }) async {
    final MetadataProvider? source = _providerFor(type);
    if (source == null || !online) {
      return (items: const <MediaTitle>[], ok: false);
    }
    try {
      final List<MediaTitle> items = await source.rail(
        railId,
        chipId: chipId,
        type: type,
        page: page,
        kidsMode: kidsMode,
        filters: filters,
      );
      return (items: items, ok: true);
    } on Object catch (error) {
      TmdbDiagnostics.rail(
        railId: railId,
        chipId: chipId,
        state: 'error',
        reason: error.runtimeType.toString(),
      );
      return (items: const <MediaTitle>[], ok: false);
    }
  }

  Future<TitleMetadataBundle?> details(
    String id, {
    bool kidsMode = false,
  }) async {
    if (!online) return null;
    final MetadataProvider? source;
    if (NetworkAllowlist.isAniListId(id)) {
      final MetadataProvider? anime = animeProvider;
      source = anime ??
          (provider != null && !provider!.supportsMoviesAndSeries
              ? provider
              : null);
    } else if (NetworkAllowlist.isTmdbId(id)) {
      final MetadataProvider? movies = provider;
      source = movies != null && movies.supportsMoviesAndSeries
          ? movies
          : null;
    } else {
      return null;
    }
    if (source == null) return null;
    try {
      return await source.details(id, kidsMode: kidsMode);
    } on Object {
      return null;
    }
  }

  Future<List<String>> genres({ContentType? type}) async {
    final MetadataProvider? source =
        type == null ? (provider ?? animeProvider) : _providerFor(type);
    if (source == null || !online) return const <String>[];
    try {
      return await source.genres();
    } on Object {
      return const <String>[];
    }
  }

  /// CR-75: one season of episodes for the TMDB details page. Null keeps the
  /// existing "no episode data" state; nothing is invented.
  Future<TmdbSeasonDetails?> tmdbSeason(String id, int seasonNumber) async {
    final MetadataProvider? source = provider;
    if (source == null || !online || !source.supportsMoviesAndSeries) {
      return null;
    }
    try {
      return await source.tmdbSeason(id, seasonNumber);
    } on Object {
      return null;
    }
  }

  Future<int> cacheSizeBytes() async => await cache?.sizeBytes() ?? 0;

  Future<void> clearCache() async => cache?.clear();
}
