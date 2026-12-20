import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// On-device manga page enhancer backed by the bundled XLSR 4x model.
///
/// The model (`assets/models/xlsr.tflite`, ~118 KB, BSD-3-Clause, Qualcomm AI
/// Hub) is copied into app support once and executed by the Android TFLite
/// bridge (`com.lynxd.movexa/manga_ai`). Pages are downloaded with the same
/// headers the reader image loader uses, upscaled locally and cached as JPEG;
/// nothing is sent to a remote service.
class MangaAiEnhancer {
  const MangaAiEnhancer._();

  static const String modelAsset = 'assets/models/xlsr.tflite';
  static const String modelVersion = 'xlsr-v0.68.0-r2';
  static const int _maxSourceBytes = 24 * 1024 * 1024;
  static const int _maxCacheFiles = 160;
  static const int _maxCacheBytes = 140 * 1024 * 1024;

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/manga_ai');

  static Future<String>? _modelFuture;
  static Future<String?> _queue = Future<String?>.value();

  /// Copies the bundled model next to the cache so the native bridge can map
  /// it without reaching into Flutter's asset bundle.
  static Future<String> ensureModel() => _modelFuture ??= _extractModel();

  static Future<String> _extractModel() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(
      '${support.path}${Platform.pathSeparator}models',
    );
    await dir.create(recursive: true);
    // Versioned file name so an app update with a newer model never reuses a
    // stale extraction.
    final File file = File(
      '${dir.path}${Platform.pathSeparator}$modelVersion.tflite',
    );
    if (await file.exists() && await file.length() > 0) return file.path;
    final ByteData data = await rootBundle.load(modelAsset);
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return file.path;
  }

  static Future<Directory> _cacheDirectory() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(
      '${support.path}${Platform.pathSeparator}manga_ai',
    );
    await dir.create(recursive: true);
    return dir;
  }

  /// Stable cache file name for a page URL (FNV-1a 32-bit + URL length).
  static String cacheKeyFor(String url) {
    int hash = 0x811c9dc5;
    final List<int> bytes = utf8.encode('$modelVersion|$url');
    for (final int byte in bytes) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${hash.toRadixString(16).padLeft(8, '0')}-${url.length}';
  }

  /// Returns the path to an enhanced JPEG for [url], or null when the native
  /// bridge, model or page download is unavailable. Calls are serialized so
  /// only one interpreter run touches the CPU at a time.
  static Future<String?> enhancePage({
    required String url,
    Map<String, String> headers = const <String, String>{},
  }) {
    final Completer<String?> completer = Completer<String?>();
    _queue = _queue.then((_) async {
      String? result;
      try {
        result = await _enhanceNow(url: url, headers: headers);
      } catch (error) {
        debugPrint('Manga AI enhance skipped: $error');
        result = null;
      }
      if (!completer.isCompleted) completer.complete(result);
      return result;
    });
    return completer.future;
  }

  static Future<String?> _enhanceNow({
    required String url,
    required Map<String, String> headers,
  }) async {
    final Directory cache = await _cacheDirectory();
    final String key = cacheKeyFor(url);
    final File output = File('${cache.path}${Platform.pathSeparator}$key.jpg');
    if (await output.exists() && await output.length() > 0) {
      try {
        await output.setLastModified(DateTime.now());
      } catch (_) {}
      return output.path;
    }
    final String modelPath = await ensureModel();
    final File? input = await _download(url, headers, cache, key);
    if (input == null) {
      if (await output.exists()) {
        try {
          await output.delete();
        } catch (_) {}
      }
      return null;
    }
    try {
      final Map<Object?, Object?>? reply = await _channel
          .invokeMapMethod<Object?, Object?>('enhance', <String, Object?>{
        'inputPath': input.path,
        'modelPath': modelPath,
        'outputPath': output.path,
      });
      final Object? path = reply?['path'];
      if (path is! String || path.isEmpty) return null;
      final File result = File(path);
      if (!await result.exists() || await result.length() == 0) return null;
      unawaited(_prune(cache));
      return result.path;
    } on PlatformException catch (error) {
      debugPrint('Manga AI native failed: ${error.code} ${error.message}');
      return null;
    } on MissingPluginException {
      return null;
    } finally {
      try {
        if (await input.exists()) await input.delete();
      } catch (_) {}
    }
  }

  static Future<File?> _download(
    String url,
    Map<String, String> headers,
    Directory cache,
    String key,
  ) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    final File temp = File('${cache.path}${Platform.pathSeparator}in_$key.img');
    IOSink? sink;
    bool keep = false;
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      headers.forEach((String name, String value) {
        request.headers.set(name, value);
      });
      request.headers.set(HttpHeaders.acceptHeader, 'image/*,*/*;q=0.8');
      final HttpClientResponse response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>();
        return null;
      }
      if (temp.existsSync()) temp.deleteSync();
      sink = temp.openWrite();
      int total = 0;
      await for (final List<int> chunk in response) {
        total += chunk.length;
        if (total > _maxSourceBytes) return null;
        sink.add(chunk);
      }
      await sink.close();
      sink = null;
      keep = true;
      return temp;
    } catch (_) {
      return null;
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      client.close(force: true);
      if (!keep) {
        try {
          if (temp.existsSync()) temp.deleteSync();
        } catch (_) {}
      }
    }
  }

  /// Keeps the on-disk page cache bounded; oldest enhanced pages go first.
  static Future<void> _prune(Directory cache) async {
    try {
      final List<File> files = <File>[];
      await for (final FileSystemEntity entity in cache.list()) {
        if (entity is File && entity.path.endsWith('.jpg')) files.add(entity);
      }
      int total = 0;
      for (final File file in files) {
        total += await file.length();
      }
      if (files.length <= _maxCacheFiles && total <= _maxCacheBytes) return;
      files.sort((File a, File b) {
        try {
          return a.lastModifiedSync().compareTo(b.lastModifiedSync());
        } catch (_) {
          return 0;
        }
      });
      int count = files.length;
      for (final File file in files) {
        if (count <= _maxCacheFiles && total <= _maxCacheBytes) break;
        try {
          total -= await file.length();
          await file.delete();
          count--;
        } catch (_) {}
      }
    } catch (_) {}
  }

  @visibleForTesting
  static void resetForTest() {
    _modelFuture = null;
    _queue = Future<String?>.value();
  }
}
