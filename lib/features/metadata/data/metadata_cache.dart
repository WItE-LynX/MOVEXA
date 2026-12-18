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

  /// CR-73: an absolute ceiling independent of [ttl]. TMDB entries older than
  /// 30 days are purged even if their own TTL would still allow them.
  bool isOlderThan(Duration maxAge, {DateTime? now}) =>
      (now ?? DateTime.now()).difference(savedAt) > maxAge;
}

abstract class MetadataCacheStore {
  Future<CacheEntry?> read(String key);
  Future<void> write(String key, CacheEntry entry);
  Future<void> clear();
  Future<int> sizeBytes();
}

class FileMetadataCache implements MetadataCacheStore {
  FileMetadataCache({
    this.maxBytes = 64 * 1024 * 1024,
    this.maxAge = const Duration(days: 30),
    DateTime Function()? clock,
    Future<Directory> Function()? directoryProvider,
  })  : _clock = clock ?? DateTime.now,
        _directoryProvider = directoryProvider ?? _defaultDirectory;

  final int maxBytes;

  /// CR-73: absolute age ceiling for every cached metadata entry.
  final Duration maxAge;
  final DateTime Function() _clock;

  /// Test seam. Production caches under `<app cache>/metadata`.
  final Future<Directory> Function() _directoryProvider;
  Directory? _directory;

  static Future<Directory> _defaultDirectory() async {
    final Directory base = await getApplicationCacheDirectory();
    return Directory('${base.path}/metadata');
  }

  Future<Directory> _dir() async {
    if (_directory != null) return _directory!;
    final Directory dir = await _directoryProvider();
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
      final CacheEntry entry = CacheEntry(
        savedAt: DateTime.parse(json['savedAt'] as String),
        ttl: Duration(seconds: json['ttl'] as int),
        payload: json['payload'] as Map<String, dynamic>,
      );
      if (entry.isOlderThan(maxAge, now: _clock())) {
        await file.delete().catchError((Object _) => file);
        return null;
      }
      return entry;
    } on Object {
      await file.delete().catchError((Object _) => file);
      return null;
    }
  }

  @override
  Future<void> write(String key, CacheEntry entry) async {
    try {
      final Directory dir = await _dir();
      // The OS can trim the app cache, and Settings -> Clear cache deletes the
      // whole temporary directory, while the process keeps running. Recreate
      // the folder so a stale handle never turns a successful metadata fetch
      // into a `PathNotFoundException`.
      await dir.create(recursive: true);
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
    } on Object {
      // The cache is best-effort. Live metadata must still reach the UI even
      // when the cache directory disappears or becomes unwritable.
    }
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
      if (_clock().difference(stat.modified) > maxAge) {
        await file.delete().catchError((Object _) => file);
        continue;
      }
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
  Future<void> write(String key, CacheEntry entry) async =>
      entries[key] = entry;

  @override
  Future<void> clear() async => entries.clear();

  @override
  Future<int> sizeBytes() async => entries.length * 1024;
}
