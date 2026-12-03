import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class CacheEntry {
  const CacheEntry({
    required this.savedAt,
    required this.ttl,
    required this.payload,
  });

  final DateTime savedAt;
  final Duration ttl;
  final Map<String, dynamic> payload;

  bool get isFresh => DateTime.now().difference(savedAt) < ttl;

  bool get isExpired => !isFresh;
}

abstract class MetadataCacheStore {
  Future<CacheEntry?> read(String key);
  Future<void> write(String key, CacheEntry entry);
  Future<void> clear();
  Future<int> sizeBytes();
}

class FileMetadataCache implements MetadataCacheStore {
  FileMetadataCache({this.maxBytes = 64 * 1024 * 1024});

  final int maxBytes;
  Directory? _directory;

  Future<Directory> _dir() async {
    if (_directory != null) return _directory!;
    final Directory base = await getApplicationCacheDirectory();
    final Directory dir = Directory('${base.path}/metadata');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    _directory = dir;
    return dir;
  }

  String _name(String key) {
    final String encoded = base64Url.encode(utf8.encode(key));
    return encoded.length <= 120 ? encoded : encoded.substring(0, 120);
  }

  @override
  Future<CacheEntry?> read(String key) async {
    final File file = File('${(await _dir()).path}/${_name(key)}.json');
    if (!await file.exists()) return null;
    try {
      final Map<String, dynamic> json =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return CacheEntry(
        savedAt: DateTime.parse(json['savedAt'] as String),
        ttl: Duration(seconds: json['ttl'] as int),
        payload: json['payload'] as Map<String, dynamic>,
      );
    } on Object {
      await file.delete().catchError((Object _) => file);
      return null;
    }
  }

  @override
  Future<void> write(String key, CacheEntry entry) async {
    final Directory dir = await _dir();
    final File file = File('${dir.path}/${_name(key)}.json');
    await file.writeAsString(
      jsonEncode(<String, Object>{
        'savedAt': entry.savedAt.toIso8601String(),
        'ttl': entry.ttl.inSeconds,
        'payload': entry.payload,
      }),
      flush: true,
    );
    await _evictIfNeeded(dir);
  }

  Future<void> _evictIfNeeded(Directory dir) async {
    final List<File> files = await dir
        .list()
        .where((FileSystemEntity entity) => entity is File)
        .cast<File>()
        .toList();
    int total = 0;
    final List<MapEntry<File, DateTime>> dated = <MapEntry<File, DateTime>>[];
    for (final File file in files) {
      final FileStat stat = await file.stat();
      total += stat.size;
      dated.add(MapEntry<File, DateTime>(file, stat.modified));
    }
    if (total <= maxBytes) return;
    dated.sort(
      (MapEntry<File, DateTime> a, MapEntry<File, DateTime> b) =>
          a.value.compareTo(b.value),
    );
    for (final MapEntry<File, DateTime> entry in dated) {
      if (total <= maxBytes) break;
      final int size = await entry.key.length();
      await entry.key.delete().catchError((Object _) => entry.key);
      total -= size;
    }
  }

  @override
  Future<void> clear() async {
    final Directory dir = await _dir();
    if (!await dir.exists()) return;
    await for (final FileSystemEntity entity in dir.list()) {
      await entity.delete(recursive: true).catchError((Object _) => entity);
    }
  }

  @override
  Future<int> sizeBytes() async {
    final Directory dir = await _dir();
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }
}

/// Test/dev cache. Never used by production screens.
class MemoryMetadataCache implements MetadataCacheStore {
  MemoryMetadataCache({this.now});

  final Map<String, CacheEntry> entries = <String, CacheEntry>{};
  DateTime Function()? now;

  @override
  Future<CacheEntry?> read(String key) async => entries[key];

  @override
  Future<void> write(String key, CacheEntry entry) async => entries[key] = entry;

  @override
  Future<void> clear() async => entries.clear();

  @override
  Future<int> sizeBytes() async => entries.length * 1024;
}
