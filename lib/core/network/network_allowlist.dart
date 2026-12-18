/// The single network allowlist for MOVEXA (Batch A3 CR-48, Batch A6 CR-73).
///
/// Nothing else in the app may construct a metadata, artwork or playback URL.
/// The list is deliberately small: AniList metadata, TMDB metadata/images,
/// their image hosts, the official YouTube embed hosts and the OpenSubtitles
/// subtitle API/download domains. HTTPS only, default port only.
///
/// Source-repository manifests are a separate, user-supplied surface handled by
/// `SourceLibrary`. [repositoryHosts] only records the hosts of the suggested
/// defaults; they are not accepted by [isAllowed].
class NetworkAllowlist {
  const NetworkAllowlist._();

  static const String anilistGraphQl = 'graphql.anilist.co';
  static const String tmdbApiHost = 'api.themoviedb.org';
  static const String tmdbImageHost = 'image.tmdb.org';
  static const String openSubtitlesApiHost = 'api.opensubtitles.com';
  static const List<String> youtubeEmbedHosts = <String>[
    'www.youtube-nocookie.com',
    'www.youtube.com',
  ];
  static const String youtubeImageHost = 'i.ytimg.com';

  /// Public repository, release and update hosts used by the suggested
  /// repository defaults, repository labels, the About source link and the
  /// in-app updater. The user can edit or replace repository URLs; none of
  /// these hosts are accepted by [isAllowed], which only covers metadata,
  /// artwork and playback URLs.
  static const Set<String> repositoryHosts = <String>{
    'raw.githubusercontent.com',
    'github.com',
    'api.github.com',
    'codeberg.org',
  };

  /// AniList serves images from several subdomains; accepting the parent
  /// domain keeps the list stable while still rejecting lookalike hosts.
  static const String anilistImageDomain = 'anilist.co';

  /// TMDB image widths used by MOVEXA. `original` is reserved for heroes.
  static const List<String> tmdbImageSizes = <String>[
    'w185',
    'w342',
    'w500',
    'w780',
    'original',
  ];

  static const Set<String> exactHosts = <String>{
    anilistGraphQl,
    tmdbApiHost,
    tmdbImageHost,
    openSubtitlesApiHost,
    'www.youtube-nocookie.com',
    'www.youtube.com',
    youtubeImageHost,
  };

  static bool isAllowed(Uri uri) {
    if (uri.scheme != 'https') return false;
    if (uri.hasPort && uri.port != 443) return false;
    if (uri.userInfo.isNotEmpty) return false;
    final String host = uri.host.toLowerCase();
    if (exactHosts.contains(host)) return true;
    if (host == anilistImageDomain) return true;
    if (host.endsWith('.$anilistImageDomain')) return true;
    return isOpenSubtitlesDownload(uri);
  }

  /// The only host used for the GraphQL POST.
  static bool isAniListGraphQl(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == anilistGraphQl &&
      (!uri.hasPort || uri.port == 443);

  /// The only host used for TMDB metadata GETs.
  static bool isTmdbApi(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == tmdbApiHost &&
      (!uri.hasPort || uri.port == 443) &&
      uri.userInfo.isEmpty;

  /// The only host used for TMDB images.
  static bool isTmdbImage(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == tmdbImageHost &&
      (!uri.hasPort || uri.port == 443) &&
      uri.userInfo.isEmpty;

  /// OpenSubtitles REST API. Search, login and download metadata all live on
  /// this one host.
  static bool isOpenSubtitlesApi(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == openSubtitlesApiHost &&
      (!uri.hasPort || uri.port == 443) &&
      uri.userInfo.isEmpty;

  /// Download links are temporary CDN addresses. Only the official
  /// OpenSubtitles domains are accepted; lookalikes such as
  /// `opensubtitles.org.evil.test` stay rejected.
  static bool isOpenSubtitlesDownload(Uri uri) {
    if (uri.scheme != 'https') return false;
    if (uri.hasPort && uri.port != 443) return false;
    if (uri.userInfo.isNotEmpty) return false;
    final String host = uri.host.toLowerCase();
    return host == 'opensubtitles.org' ||
        host.endsWith('.opensubtitles.org') ||
        host == 'opensubtitles.com' ||
        host.endsWith('.opensubtitles.com');
  }

  /// Builds the only legal OpenSubtitles REST URL.
  static Uri openSubtitlesApi(
    String path, [
    Map<String, String> query = const <String, String>{},
  ]) {
    final String clean = path.startsWith('/') ? path.substring(1) : path;
    if (clean.isEmpty || clean.startsWith('http')) {
      throw ArgumentError.value(path, 'path');
    }
    final String fullPath = '/api/v1/$clean';
    if (query.isEmpty) {
      return Uri.https(openSubtitlesApiHost, fullPath);
    }
    return Uri.https(openSubtitlesApiHost, fullPath, query);
  }

  /// Builds the only legal TMDB API URL. Path may omit the leading slash.
  static Uri tmdbApi(
    String path, [
    Map<String, String> query = const <String, String>{},
  ]) {
    final String clean = path.startsWith('/') ? path.substring(1) : path;
    if (clean.isEmpty || clean.startsWith('http')) {
      throw ArgumentError.value(path, 'path');
    }
    final String fullPath = '/3/$clean';
    if (query.isEmpty) {
      return Uri.https(tmdbApiHost, fullPath);
    }
    return Uri.https(tmdbApiHost, fullPath, query);
  }

  /// Builds a TMDB image URL. A missing path returns null so callers can hide
  /// artwork instead of inventing a placeholder network request.
  static Uri? tmdbImage(
    String? path, {
    String size = 'w500',
  }) {
    final String? value = path?.trim();
    if (value == null || value.isEmpty) return null;
    if (!value.startsWith('/')) {
      throw ArgumentError.value(path, 'path');
    }
    if (!tmdbImageSizes.contains(size)) {
      throw ArgumentError.value(size, 'size');
    }
    return Uri.https(tmdbImageHost, '/t/p/$size$value');
  }

  /// TMDB ids are prefixed so a title can be routed without a second lookup.
  static bool isTmdbId(String id) =>
      RegExp(r'^tmdb-(movie|tv)-\d+$').hasMatch(id);

  /// Official trailer embed URL for a YouTube id.
  static Uri youtubeEmbed(
    String videoId, {
    bool autoplay = true,
    bool muted = true,
    bool controls = true,
    bool enableJsApi = false,
  }) {
    final String id = videoId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(videoId, 'videoId');
    }
    return Uri.https('www.youtube-nocookie.com', '/embed/$id', <String, String>{
      'autoplay': autoplay ? '1' : '0',
      'mute': muted ? '1' : '0',
      'controls': controls ? '1' : '0',
      'rel': '0',
      'playsinline': '1',
      'modestbranding': '1',
      if (enableJsApi) 'enablejsapi': '1',
    });
  }

  /// CR-50: the WebView may only navigate to the official embed hosts. The
  /// player's own subresources (video segments) are handled inside the embed.
  static bool isYoutubeEmbedHost(String host) {
    final String value = host.toLowerCase();
    return youtubeEmbedHosts.contains(value) ||
        value == youtubeImageHost ||
        value.endsWith('.youtube.com') ||
        value.endsWith('.youtube-nocookie.com') ||
        value.endsWith('.ytimg.com');
  }

  /// AniList ids are numeric strings after the `anilist-` prefix.
  static bool isAniListId(String id) => RegExp(r'^anilist-\d+$').hasMatch(id);

  static Uri youtubeThumbnail(String videoId) =>
      Uri.https('i.ytimg.com', '/vi/$videoId/hqdefault.jpg');
}
