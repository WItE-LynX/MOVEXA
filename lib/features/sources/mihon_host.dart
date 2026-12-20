import 'dart:io';

import 'package:flutter/services.dart';

import 'extension_host.dart';

/// Dart bridge to the in-process Mihon/Tachiyomi extension host.
///
/// Android loads the downloaded `.apk` with a `DexClassLoader` on top of the
/// app class loader and exposes one provider per extension package. All calls
/// are rejected on non-Android platforms.
class MihonHost {
  const MihonHost();

  static const MethodChannel _channel = MethodChannel(
    'com.lynxd.movexa/mihon',
  );

  static bool get supported => Platform.isAndroid;

  /// Downloads and loads an extension APK.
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

  /// Loads an extension APK already stored on disk.
  static Future<List<ExtensionProvider>> load(String path) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('load', {
      'path': path,
    });
    return _providers(reply);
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

  static Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('loadMedia', {
      'provider': provider,
      'url': url,
      'name': name,
      'silent': silent,
    });
    final Map<String, Object?>? map = _map(reply);
    return map == null ? null : ExtensionMedia.fromMap(map);
  }

  /// Fetches the reader page URLs for a source chapter.
  static Future<List<SourcePage>> pages({
    required String provider,
    required String data,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>('pages', {
      'provider': provider,
      'data': data,
    });
    return _rows(reply)
        .map(SourcePage.fromMap)
        .whereType<SourcePage>()
        .toList(growable: false);
  }

  static Future<bool> hasSettings({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'hasSettings',
      <String, Object?>{'provider': provider},
    );
    return reply == true;
  }

  /// Opens the extension's `androidx.preference` screen in a native activity.
  static Future<bool> openSettings({
    required String provider,
    String? title,
  }) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'openSettings',
      <String, Object?>{'provider': provider, 'title': title},
    );
    return reply == true;
  }

  /// The source's current base URL, used by the Cloudflare/login WebView.
  static Future<String?> sourceUrl({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'sourceUrl',
      <String, Object?>{'provider': provider},
    );
    return _text(reply);
  }

  static Future<String?> sourceName({required String provider}) async {
    _ensureSupported();
    final Object? reply = await _channel.invokeMethod<Object?>(
      'sourceName',
      <String, Object?>{'provider': provider},
    );
    return _text(reply);
  }

  static Future<void> uninstall(String path) async {
    _ensureSupported();
    await _channel.invokeMethod<Object?>('uninstall', {'path': path});
  }

  static void _ensureSupported() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Mihon sources run on Android only.');
    }
  }

  static List<ExtensionProvider> _providers(Object? reply) {
    return _rows(reply)
        .map(ExtensionProvider.fromMap)
        .whereType<ExtensionProvider>()
        .toList(growable: false);
  }
}

/// One image page returned by a Mihon source.
class SourcePage {
  const SourcePage({
    required this.index,
    required this.url,
    this.headers = const <String, String>{},
  });

  final int index;
  final String url;
  final Map<String, String> headers;

  static SourcePage? fromMap(Map<String, Object?> map) {
    final String? url = _text(map['url']);
    if (url == null) return null;
    final Object? raw = map['index'];
    return SourcePage(
      index: raw is num ? raw.toInt() : 0,
      url: url,
      headers: _stringMap(map['headers']),
    );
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
    final String text = '$item';
    if (text.isEmpty) return;
    result[key] = text;
  });
  return result;
}

String? _text(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}
