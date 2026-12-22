import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import 'companion_import.dart';
import 'companion_models.dart';

/// Owns imported companions stored under
/// `<app-support>/companions/imported/<id>/`.
///
/// Built-in companions stay in [kCompanions]; this catalogue only tracks
/// user-imported packs and notifies listeners after an import, replacement or
/// reload.
class CompanionCatalogue extends ChangeNotifier {
  CompanionCatalogue._();

  static final CompanionCatalogue instance = CompanionCatalogue._();

  Directory? _rootOverride;
  Directory? _defaultRoot;
  List<CompanionSeed> _imported = const <CompanionSeed>[];
  bool _loaded = false;
  int _revision = 0;

  /// Imported companions sorted by package order, name and id.
  List<CompanionSeed> get imported => _imported;

  bool get isLoaded => _loaded;

  int get revision => _revision;

  Future<Directory> _rootDirectory() async {
    final Directory? override = _rootOverride;
    if (override != null) return override;
    final Directory? cached = _defaultRoot;
    if (cached != null) return cached;
    final Directory support = await getApplicationSupportDirectory();
    final Directory root = Directory(
      '${support.path}${Platform.pathSeparator}companions'
      '${Platform.pathSeparator}imported',
    );
    _defaultRoot = root;
    return root;
  }

  /// Loads every valid imported companion from app-private storage.
  ///
  /// [root] is a test hook; production calls this with no argument.
  Future<void> initialize({Directory? root}) async {
    if (root != null) {
      _rootOverride = root;
      _defaultRoot = null;
    }
    final Directory directory = await _rootDirectory();
    _loadFrom(directory);
  }

  void _loadFrom(Directory root) {
    final List<CompanionSeed> seeds = <CompanionSeed>[];
    if (root.existsSync()) {
      for (final FileSystemEntity entity in root.listSync(followLinks: false)) {
        if (entity is! Directory) continue;
        final String name = _baseName(entity.path);
        if (name.isEmpty || name.startsWith('.')) continue;
        final CompanionSeed? seed = readStoredCompanion(entity, name);
        if (seed != null) seeds.add(seed);
      }
    }
    seeds.sort(_compareSeeds);
    _imported = List<CompanionSeed>.unmodifiable(seeds);
    _loaded = true;
    _revision++;
    notifyListeners();
  }

  /// Validates [bytes] as a companion ZIP and writes it atomically to
  /// `<root>/<id>/`. Re-importing the same id replaces the stored companion.
  Future<CompanionSeed> importZip(Uint8List bytes) async =>
      _storePackage(parseCompanionZip(bytes));

  /// Validates loose companion files (JSON manifest and/or PNG frames picked
  /// without a ZIP) and stores them like [importZip].
  Future<CompanionSeed> importFiles(
    Map<String, Uint8List> files, {
    String? fallbackName,
  }) async =>
      _storePackage(
        parseCompanionFiles(files, fallbackName: fallbackName),
      );

  /// Deletes one imported companion and its stored frames. Returns false when
  /// no imported companion with [id] exists.
  Future<bool> remove(String id) async {
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$').hasMatch(id)) return false;
    final bool known = _imported.any((CompanionSeed seed) => seed.id == id);
    final Directory root;
    try {
      root = await _rootDirectory();
    } catch (_) {
      throw const CompanionImportException(
        'Could not access companion storage on this device.',
      );
    }
    final Directory target =
        Directory('${root.path}${Platform.pathSeparator}$id');
    bool deleted = false;
    if (target.existsSync()) {
      try {
        target.deleteSync(recursive: true);
        deleted = true;
      } catch (error) {
        throw CompanionImportException('Could not delete companion: $error');
      }
    }
    if (!known && !deleted) return false;
    _imported = List<CompanionSeed>.unmodifiable(
      _imported.where((CompanionSeed seed) => seed.id != id),
    );
    _revision++;
    _evictCompanionImages();
    notifyListeners();
    return true;
  }

  Future<CompanionSeed> _storePackage(CompanionPackage package) async {
    final Directory root;
    try {
      root = await _rootDirectory();
    } catch (_) {
      throw const CompanionImportException(
        'Could not access companion storage on this device.',
      );
    }
    final String id = package.metadata.id;
    final String separator = Platform.pathSeparator;
    final Directory target = Directory('${root.path}$separator$id');
    final String stamp = DateTime.now().microsecondsSinceEpoch.toString();
    final Directory temp =
        Directory('${root.path}$separator.import_${id}_$stamp');
    final Directory backup =
        Directory('${root.path}$separator.backup_${id}_$stamp');
    bool movedOld = false;

    try {
      root.createSync(recursive: true);
      final Directory frames = Directory('${temp.path}${separator}frames');
      frames.createSync(recursive: true);
      File('${temp.path}$separator$id.json').writeAsBytesSync(
        package.jsonBytes,
        flush: true,
      );
      for (final MapEntry<int, Uint8List> frame in package.frames.entries) {
        File(
          '${frames.path}$separator${companionFrameFileName(frame.key)}',
        ).writeAsBytesSync(frame.value, flush: true);
      }
      if (target.existsSync()) {
        target.renameSync(backup.path);
        movedOld = true;
      }
      temp.renameSync(target.path);
      if (backup.existsSync()) {
        try {
          backup.deleteSync(recursive: true);
        } catch (_) {
          // A leftover backup is hidden and skipped on reload.
        }
      }
    } catch (error) {
      try {
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      } catch (_) {
        // Best-effort cleanup of the staging folder.
      }
      if (movedOld && !target.existsSync() && backup.existsSync()) {
        try {
          backup.renameSync(target.path);
        } catch (_) {
          // Keep the original validation error below.
        }
      }
      if (error is CompanionImportException) rethrow;
      throw CompanionImportException('Could not save companion: $error');
    }

    final CompanionSeed seed = package.toSeed(
      importedDirectory: target.path,
    );
    // Re-importing or replacing a pack reuses the same frame paths, so decoded
    // previews of the previous import would otherwise stay in the image cache.
    _evictCompanionImages();
    _upsert(seed);
    return seed;
  }

  /// Drops decoded companion art so replaced or deleted packs never keep
  /// showing stale frames. Importing and deleting are rare, so clearing the
  /// shared cache is cheap and covers every preview size.
  void _evictCompanionImages() {
    try {
      final ImageCache cache = PaintingBinding.instance.imageCache;
      cache.clear();
      cache.clearLiveImages();
    } catch (_) {
      // No Flutter binding (pure Dart tests): nothing has been cached.
    }
  }

  void _upsert(CompanionSeed seed) {
    final List<CompanionSeed> next = <CompanionSeed>[
      for (final CompanionSeed existing in _imported)
        if (existing.id != seed.id) existing,
      seed,
    ]..sort(_compareSeeds);
    _imported = List<CompanionSeed>.unmodifiable(next);
    _loaded = true;
    _revision++;
    notifyListeners();
  }

  /// Test hook: forget the current root and imported list.
  @visibleForTesting
  void resetForTesting() {
    _rootOverride = null;
    _defaultRoot = null;
    _imported = const <CompanionSeed>[];
    _loaded = false;
    _revision++;
    notifyListeners();
  }
}

int _compareSeeds(CompanionSeed a, CompanionSeed b) {
  final int order = a.order.compareTo(b.order);
  if (order != 0) return order;
  final int name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (name != 0) return name;
  return a.id.compareTo(b.id);
}

String _baseName(String path) {
  final int slash = path.lastIndexOf(RegExp(r'[\\/]'));
  return slash < 0 ? path : path.substring(slash + 1);
}
