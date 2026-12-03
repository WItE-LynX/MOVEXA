/// The single network allowlist for MOVEXA (Batch A3, CR-48).
///
/// Nothing else in the app may construct a URL or an HTTP client. The list is
/// deliberately small: AniList metadata, its image hosts and the official
/// YouTube embed hosts. HTTPS only, default port only.
class NetworkAllowlist {
  const NetworkAllowlist._();

  static const String anilistGraphQl = 'graphql.anilist.co';
  static const List<String> youtubeEmbedHosts = <String>[
    'www.youtube-nocookie.com',
    'www.youtube.com',
  ];
  static const String youtubeImageHost = 'i.ytimg.com';

  /// AniList serves images from several subdomains; accepting the parent
  /// domain keeps the list stable while still rejecting lookalike hosts.
  static const String anilistImageDomain = 'anilist.co';

  static const Set<String> exactHosts = <String>{
    anilistGraphQl,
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
    return host.endsWith('.$anilistImageDomain');
  }

  /// The only host used for the GraphQL POST.
  static bool isAniListGraphQl(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == anilistGraphQl &&
      (!uri.hasPort || uri.port == 443);

  /// Official trailer embed URL for a YouTube id.
  static Uri youtubeEmbed(String videoId) {
    final String id = videoId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(videoId, 'videoId');
    }
    return Uri.https('www.youtube-nocookie.com', '/embed/$id', <String, String>{
      'autoplay': '1',
      'mute': '1',
      'controls': '1',
      'rel': '0',
      'playsinline': '1',
      'modestbranding': '1',
    });
  }

  static Uri youtubeThumbnail(String videoId) =>
      Uri.https('i.ytimg.com', '/vi/$videoId/hqdefault.jpg');
}
