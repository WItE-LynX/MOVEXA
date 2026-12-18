import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// One subtitle file kept in app storage after an OpenSubtitles download.
class StoredSubtitle {
  const StoredSubtitle({
    required this.id,
    required this.contentKey,
    required this.label,
    required this.language,
    required this.fileName,
    required this.savedAt,
    this.dedupeKey = '',
    this.source = '',
  });

  final String id;
  final String contentKey;
  final String label;
  final String language;
  final String fileName;
  final DateTime savedAt;

  /// Stable origin key (provider URL or OpenSubtitles file id). Saving the
  /// same origin again for the same content returns the existing entry
  /// instead of piling up duplicates.
  final String dedupeKey;

  /// `provider` or `opensubtitles`; drives the section label in the sheet.
  final String source;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'contentKey': contentKey,
        'label': label,
        'language': language,
        'fileName': fileName,
        'savedAt': savedAt.toIso8601String(),
        'dedupeKey': dedupeKey,
        'source': source,
      };

  static StoredSubtitle? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? id = raw['id'];
    final Object? contentKey = raw['contentKey'];
    final Object? fileName = raw['fileName'];
    if (id is! String || contentKey is! String || fileName is! String) {
      return null;
    }
    return StoredSubtitle(
      id: id,
      contentKey: contentKey,
      label: raw['label'] is String ? raw['label']! as String : 'Subtitle',
      language: raw['language'] is String ? raw['language']! as String : '',
      fileName: fileName,
      savedAt: DateTime.tryParse(
            raw['savedAt'] is String ? raw['savedAt']! as String : '',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      dedupeKey:
          raw['dedupeKey'] is String ? raw['dedupeKey']! as String : '',
      source: raw['source'] is String ? raw['source']! as String : '',
    );
  }
}

/// Keeps subtitles downloaded from OpenSubtitles on the device.
///
/// Files live under `<app documents>/subtitles/` and are indexed by the
/// content key (title + episode) so reopening the same episode lists them
/// again. Everything is best-effort: a storage failure never blocks playback.
class DownloadedSubtitleStore {
  DownloadedSubtitleStore({
    Future<Directory> Function()? directoryFactory,
  }) : _directoryFactory = directoryFactory ?? _defaultDirectory;

  static const int _maxEntries = 300;

  final Future<Directory> Function() _directoryFactory;

  static Future<Directory> _defaultDirectory() async {
    final Directory root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}${Platform.pathSeparator}subtitles');
  }

  Future<List<StoredSubtitle>> list(String contentKey) async {
    try {
      final List<StoredSubtitle> all = await _readIndex();
      final List<StoredSubtitle> matching = all
          .where((StoredSubtitle entry) => entry.contentKey == contentKey)
          .toList()
        ..sort((StoredSubtitle a, StoredSubtitle b) =>
            b.savedAt.compareTo(a.savedAt));
      return matching;
    } catch (_) {
      return const <StoredSubtitle>[];
    }
  }

  Future<StoredSubtitle?> save({
    required String contentKey,
    required String label,
    required String text,
    String language = '',
    String dedupeKey = '',
    String source = '',
  }) async {
    try {
      final List<StoredSubtitle> all = await _readIndex();
      if (dedupeKey.trim().isNotEmpty) {
        for (final StoredSubtitle existing in all) {
          if (existing.contentKey == contentKey &&
              existing.dedupeKey == dedupeKey.trim()) {
            return existing;
          }
        }
      }
      final Directory directory = await _directoryFactory();
      await directory.create(recursive: true);
      final String id = '${DateTime.now().microsecondsSinceEpoch}'
          '-${text.length}';
      final String fileName = '$id.srt';
      final File file = File(
        '${directory.path}${Platform.pathSeparator}$fileName',
      );
      await file.writeAsString(text, flush: true);
      final StoredSubtitle entry = StoredSubtitle(
        id: id,
        contentKey: contentKey,
        label: label.trim().isEmpty ? 'OpenSubtitles' : label.trim(),
        language: language.trim(),
        fileName: fileName,
        savedAt: DateTime.now(),
        dedupeKey: dedupeKey.trim(),
        source: source.trim(),
      );
      all.insert(0, entry);
      await _writeIndex(all);
      await _trim(directory, all);
      return entry;
    } catch (_) {
      return null;
    }
  }

  Future<String?> read(StoredSubtitle subtitle) async {
    try {
      final Directory directory = await _directoryFactory();
      final File file = File(
        '${directory.path}${Platform.pathSeparator}${subtitle.fileName}',
      );
      if (!await file.exists()) return null;
      return file.readAsString();
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(StoredSubtitle subtitle) async {
    try {
      final Directory directory = await _directoryFactory();
      final File file = File(
        '${directory.path}${Platform.pathSeparator}${subtitle.fileName}',
      );
      if (await file.exists()) await file.delete();
      final List<StoredSubtitle> all = await _readIndex();
      all.removeWhere((StoredSubtitle entry) => entry.id == subtitle.id);
      await _writeIndex(all);
    } catch (_) {
      // A missing file or a locked index is harmless.
    }
  }

  Future<List<StoredSubtitle>> _readIndex() async {
    final Directory directory = await _directoryFactory();
    final File index = File(
      '${directory.path}${Platform.pathSeparator}index.json',
    );
    if (!await index.exists()) return <StoredSubtitle>[];
    final String raw = await index.readAsString();
    if (raw.trim().isEmpty) return <StoredSubtitle>[];
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List) return <StoredSubtitle>[];
    return <StoredSubtitle>[
      for (final Object? item in decoded)
        if (StoredSubtitle.fromJson(item) case final StoredSubtitle entry)
          entry,
    ];
  }

  Future<void> _writeIndex(List<StoredSubtitle> entries) async {
    final Directory directory = await _directoryFactory();
    await directory.create(recursive: true);
    final File index = File(
      '${directory.path}${Platform.pathSeparator}index.json',
    );
    final List<StoredSubtitle> bounded = entries.length > _maxEntries
        ? entries.sublist(0, _maxEntries)
        : entries;
    await index.writeAsString(
      jsonEncode(
        <Object?>[for (final StoredSubtitle entry in bounded) entry.toJson()],
      ),
      flush: true,
    );
  }

  Future<void> _trim(
    Directory directory,
    List<StoredSubtitle> entries,
  ) async {
    if (entries.length <= _maxEntries) return;
    for (final StoredSubtitle stale in entries.sublist(_maxEntries)) {
      final File file = File(
        '${directory.path}${Platform.pathSeparator}${stale.fileName}',
      );
      if (await file.exists()) await file.delete();
    }
  }
}
