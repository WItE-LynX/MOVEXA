import 'dart:io';

import 'package:flutter/services.dart';

/// Dart bridge to the in-process CloudStream extension host.
///
/// Android downloads the `.cs3` file, loads it with a `PathClassLoader`, and
/// registers the provider with the CloudStream API. All calls are rejected on
/// non-Android platforms so widget tests and desktop builds stay offline.
class ExtensionHost {
  const ExtensionHost();

  static const MethodChannel _channel = MethodChannel(
    'com.lynxd.movexa/extensions',
  );

  static bool get supported => Platform.isAndroid;

  /// Downloads and loads an extension, returning the providers it registered.
  static Future<List<ExtensionProvider>> install({
    required String url,
    String? sha256,
    String? name,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('install', {
      'url': url,
      'sha256': sha256,
      'name': name,
    });
    return _providers(reply);
  }

  /// Loads an extension already stored on disk.
  static Future<List<ExtensionProvider>> load(String path) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('load', {
      'path': path,
    });
    return _providers(reply);
  }

  static Future<List<ExtensionProvider>> providers() async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('providers');
    return _providers(reply);
  }

  static Future<void> uninstall(String path) async {
    _ensureSupported();
    await _channel.invokeMethod<Object?>('uninstall', {'path': path});
  }

  static Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('search', {
      'provider': provider,
      'query': query,
    });
    return _rows(reply)
        .map(ExtensionSearchResult.fromMap)
        .whereType<ExtensionSearchResult>()
        .toList(growable: false);
  }

  /// Reads one page of a provider's home/list feed. Used by the MovieBox Hindi
  /// index harvest; it never loads a title or opens a WebView.
  static Future<ExtensionHomePage?> homePage({
    required String provider,
    required String data,
    int page = 1,
    bool silent = true,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('homePage', {
      'provider': provider,
      'data': data,
      'page': page,
      'silent': silent,
    });
    final Map<String, Object?>? map = _map(reply);
    return map == null ? null : ExtensionHomePage.fromMap(map);
  }

  static Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    bool silent = false,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('loadMedia', {
      'provider': provider,
      'url': url,
      'silent': silent,
    });
    final Map<String, Object?>? map = _map(reply);
    return map == null ? null : ExtensionMedia.fromMap(map);
  }

  static Future<ExtensionLinks> links({
    required String provider,
    required String data,
    bool fast = false,
    bool silent = false,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('links', {
      'provider': provider,
      'data': data,
      'fast': fast,
      'silent': silent,
    });
    return ExtensionLinks.fromMap(_map(reply) ?? const <String, Object?>{});
  }

  /// Links resolved so far for an episode, plus whether more may still arrive.
  /// Purely a read; it never starts a resolve.
  static Future<ExtensionLinks> pollLinks({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('pollLinks', {
      'provider': provider,
      'data': data,
    });
    return ExtensionLinks.fromMap(_map(reply) ?? const <String, Object?>{});
  }

  /// Tells the native side to stop a link resolve the viewer walked away from.
  static Future<void> cancelLinks({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    await _channel.invokeMethod<Object?>('cancelLinks', {
      'provider': provider,
      'data': data,
    });
  }

  /// Whether the installed plugin exposes its own settings/setup UI (for
  /// example AnimePahe's Cloudflare screen or AniVortex's registration).
  static Future<bool> hasSettings({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'hasPluginSettings',
      <String, Object?>{'provider': provider},
    );
    return reply == true;
  }

  /// Opens the plugin's own settings UI in a native AppCompat activity.
  static Future<bool> openSettings({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'openPluginSettings',
      <String, Object?>{'provider': provider},
    );
    return reply == true;
  }

  /// Opens a source site in the host WebView so the user can solve a Cloudflare
  /// challenge or sign in. Completes when the WebView activity closes; the
  /// native side shares `CookieManager` cookies with the extension clients.
  static Future<bool> openWebView({
    required String url,
    required String title,
    String? provider,
    bool stayOpen = false,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'openWebView',
      <String, Object?>{
        'url': url,
        'title': title,
        'provider': provider,
        'stayOpen': stayOpen,
      },
    );
    return reply == true;
  }

  /// The provider's current `mainUrl`, which plugins may rewrite at runtime.
  static Future<String?> liveMainUrl({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'liveMainUrl',
      <String, Object?>{'provider': provider},
    );
    return _text(reply);
  }

  /// Clears this plugin's stored settings and its site's cookies.
  static Future<bool> resetData({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'resetPluginData',
      <String, Object?>{'provider': provider},
    );
    return reply == true;
  }

  static void _ensureSupported() {
    if (!Platform.isAndroid) {
      throw UnsupportedError(
        'Source extensions run on Android only.',
      );
    }
  }

  static List<ExtensionProvider> _providers(Object? reply) {
    final List<Map<String, Object?>> rows = _rows(reply);
    return rows
        .map(ExtensionProvider.fromMap)
        .whereType<ExtensionProvider>()
        .toList(growable: false);
  }
}

class ExtensionProvider {
  const ExtensionProvider({
    required this.name,
    required this.pluginPath,
    this.mainUrl,
    this.lang,
    this.types = const <String>[],
  });

  final String name;
  final String pluginPath;
  final String? mainUrl;
  final String? lang;
  final List<String> types;

  static ExtensionProvider? fromMap(Map<String, Object?> map) {
    final String? name = _text(map['name']);
    if (name == null) return null;
    return ExtensionProvider(
      name: name,
      pluginPath: _text(map['plugin']) ?? '',
      mainUrl: _text(map['mainUrl']),
      lang: _text(map['lang']),
      types: _strings(map['types']),
    );
  }
}

class ExtensionSearchResult {
  const ExtensionSearchResult({
    required this.name,
    required this.url,
    required this.apiName,
    this.type,
    this.posterUrl,
    this.quality,
    this.score,
  });

  final String name;
  final String url;
  final String apiName;
  final String? type;
  final String? posterUrl;
  final String? quality;
  final String? score;

  static ExtensionSearchResult? fromMap(Map<String, Object?> map) {
    final String? name = _text(map['name']);
    final String? url = _text(map['url']);
    final String? apiName = _text(map['apiName']);
    if (name == null || url == null || apiName == null) return null;
    return ExtensionSearchResult(
      name: name,
      url: url,
      apiName: apiName,
      type: _text(map['type']),
      posterUrl: _text(map['posterUrl']),
      quality: _text(map['quality']),
      score: _text(map['score']),
    );
  }
}

/// One page of a provider's home/list feed, grouped by the list name the
/// provider returned.
class ExtensionHomePage {
  const ExtensionHomePage({
    this.lists = const <ExtensionHomeList>[],
    this.hasNext = false,
  });

  final List<ExtensionHomeList> lists;
  final bool hasNext;

  static ExtensionHomePage fromMap(Map<String, Object?> map) {
    return ExtensionHomePage(
      lists: _rows(map['lists'])
          .map(ExtensionHomeList.fromMap)
          .whereType<ExtensionHomeList>()
          .toList(growable: false),
      hasNext: map['hasNext'] == true,
    );
  }
}

class ExtensionHomeList {
  const ExtensionHomeList({required this.name, required this.items});

  final String name;
  final List<ExtensionSearchResult> items;

  static ExtensionHomeList? fromMap(Map<String, Object?> map) {
    return ExtensionHomeList(
      name: _text(map['name']) ?? '',
      items: _rows(map['items'])
          .map(ExtensionSearchResult.fromMap)
          .whereType<ExtensionSearchResult>()
          .toList(growable: false),
    );
  }
}

class ExtensionMedia {
  const ExtensionMedia({
    required this.name,
    required this.url,
    required this.apiName,
    required this.episodes,
    this.type,
    this.posterUrl,
    this.plot,
    this.year,
    this.subCount,
    this.dubCount,
  });

  final String name;
  final String url;
  final String apiName;
  final String? type;
  final String? posterUrl;
  final String? plot;
  final int? year;
  final List<ExtensionEpisode> episodes;

  /// Episode counts per audio category, when the provider reports them.
  /// CloudStream groups anime episodes under Subbed/Dubbed; movies leave both
  /// null.
  final int? subCount;
  final int? dubCount;

  static ExtensionMedia fromMap(Map<String, Object?> map) {
    final Object? rawYear = map['year'];
    return ExtensionMedia(
      name: _text(map['name']) ?? 'Untitled',
      url: _text(map['url']) ?? '',
      apiName: _text(map['apiName']) ?? '',
      type: _text(map['type']),
      posterUrl: _text(map['posterUrl']),
      plot: _text(map['plot']),
      year: rawYear is num ? rawYear.toInt() : null,
      subCount: _int(map['subCount']),
      dubCount: _int(map['dubCount']),
      episodes: _rows(map['episodes'])
          .map(ExtensionEpisode.fromMap)
          .whereType<ExtensionEpisode>()
          .toList(growable: false),
    );
  }
}

class ExtensionEpisode {
  const ExtensionEpisode({
    required this.name,
    required this.data,
    this.season,
    this.episode,
    this.dub,
    this.description,
    this.posterUrl,
  });

  final String name;
  final String data;
  final int? season;
  final int? episode;
  final String? dub;
  final String? description;
  final String? posterUrl;

  static ExtensionEpisode? fromMap(Map<String, Object?> map) {
    final String? data = _text(map['data']);
    if (data == null || data.isEmpty) return null;
    return ExtensionEpisode(
      name: _text(map['name']) ?? data,
      data: data,
      season: _int(map['season']),
      episode: _int(map['episode']),
      dub: _text(map['dub']),
      description: _text(map['description']),
      posterUrl: _text(map['posterUrl']),
    );
  }
}

class ExtensionLinks {
  const ExtensionLinks({
    required this.links,
    required this.subtitles,
    this.completed = false,
    this.done = true,
  });

  final List<ExtensionLink> links;
  final List<ExtensionSubtitle> subtitles;

  /// Legacy "the provider call returned" flag.
  final bool completed;

  /// False while the native resolve is still gathering more mirrors.
  final bool done;

  static ExtensionLinks fromMap(Map<String, Object?> map) {
    return ExtensionLinks(
      links: _rows(map['links'])
          .map(ExtensionLink.fromMap)
          .whereType<ExtensionLink>()
          .toList(growable: false),
      subtitles: _rows(map['subtitles'])
          .map(ExtensionSubtitle.fromMap)
          .whereType<ExtensionSubtitle>()
          .toList(growable: false),
      completed: map['completed'] == true,
      // Older native builds omit the flag; treat absent as finished so the UI
      // stops polling instead of looping forever.
      done: map['done'] != false,
    );
  }
}

class ExtensionLink {
  const ExtensionLink({
    required this.url,
    required this.name,
    required this.isM3u8,
    this.source,
    this.referer,
    this.quality,
    this.type,
    this.isDash = false,
    this.drmKid,
    this.drmKey,
    this.headers = const <String, String>{},
  });

  final String url;
  final String name;
  final bool isM3u8;
  final String? source;
  final String? referer;
  final String? quality;
  final String? type;
  final bool isDash;
  final String? drmKid;
  final String? drmKey;
  final Map<String, String> headers;

  /// Copy with a corrected quality label. Used after a manifest probe proves
  /// that the extension's shared label does not match the stream it points at.
  ExtensionLink copyWith({String? quality}) {
    return ExtensionLink(
      url: url,
      name: name,
      isM3u8: isM3u8,
      source: source,
      referer: referer,
      quality: quality ?? this.quality,
      type: type,
      isDash: isDash,
      drmKid: drmKid,
      drmKey: drmKey,
      headers: headers,
    );
  }

  /// True for addresses the built-in player can open. Extensions sometimes
  /// answer with a junk body ("Ok") or a torrent/magnet link; those must not
  /// reach the player.
  bool get isPlayable {
    final String lower = url.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('file:') ||
        lower.startsWith('content:');
  }

  static ExtensionLink? fromMap(Map<String, Object?> map) {
    final String? url = _text(map['url']);
    if (url == null) return null;
    return ExtensionLink(
      url: url,
      name: _text(map['name']) ?? 'Video',
      isM3u8: map['isM3u8'] == true,
      source: _text(map['source']),
      referer: _text(map['referer']),
      quality: _text(map['quality']) ?? _numberText(map['quality']),
      type: _text(map['type']),
      isDash: map['isDash'] == true,
      drmKid: _text(map['drmKid']),
      drmKey: _text(map['drmKey']),
      headers: _stringMap(map['headers']),
    );
  }
}

class ExtensionSubtitle {
  const ExtensionSubtitle({
    required this.url,
    this.lang,
  });

  final String url;
  final String? lang;

  static ExtensionSubtitle? fromMap(Map<String, Object?> map) {
    final String? url = _text(map['url']);
    if (url == null) return null;
    return ExtensionSubtitle(url: url, lang: _text(map['lang']));
  }
}

List<Map<String, Object?>> _rows(Object? value) {
  if (value is! List) return const <Map<String, Object?>>[];
  return value
      .whereType<Map>()
      .map(_map)
      .whereType<Map<String, Object?>>()
      .toList();
}

Map<String, Object?>? _map(Object? value) {
  if (value is! Map) return null;
  return value.map((Object? key, Object? item) => MapEntry('$key', item));
}

Map<String, String> _stringMap(Object? value) {
  final Map<String, Object?>? map = _map(value);
  if (map == null) return const <String, String>{};
  final Map<String, String> result = <String, String>{};
  map.forEach((String key, Object? item) {
    if (item == null) return;
    result[key] = '$item';
  });
  return result;
}

String? _text(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

String? _numberText(Object? value) {
  if (value is num && value > 0) return '${value.toInt()}p';
  return null;
}

int? _int(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}');
}

List<String> _strings(Object? value) {
  if (value is! List) return const <String>[];
  return value.map(_text).whereType<String>().toList(growable: false);
}
