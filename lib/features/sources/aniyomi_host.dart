import 'dart:io';

import 'package:flutter/services.dart';

import 'extension_host.dart';

/// Dart bridge to the in-process Aniyomi extension host.
///
/// Android loads the downloaded `.apk` with a `DexClassLoader` on top of a
/// small compatibility parent and exposes one `aniyomi:<package>` provider per
/// extension. Aniyomi is a video ecosystem: search, details, episodes and
/// playable links are all resolved through this channel.
class AniyomiHost {
  const AniyomiHost();

  static const MethodChannel _channel = MethodChannel(
    'com.lynxd.movexa/aniyomi',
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

  /// Resolves every playable mirror for an episode.
  ///
  /// Aniyomi returns the finished list in one call, so `done` is always true
  /// and the UI never needs to poll.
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

  /// Symmetry with the CloudStream bridge; Aniyomi resolve is synchronous.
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
      throw UnsupportedError('Aniyomi sources run on Android only.');
    }
  }

  static List<ExtensionProvider> _providers(Object? reply) {
    return _rows(reply)
        .map(ExtensionProvider.fromMap)
        .whereType<ExtensionProvider>()
        .toList(growable: false);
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

String? _text(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}
