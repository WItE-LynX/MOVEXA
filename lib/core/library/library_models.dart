import '../content/content_type.dart';

/// Local library status labels. The spec keeps the wording open (Q-13); these
/// are the Phase 2 labels and are stored by enum name so a future rename does
/// not lose data.
enum LibraryStatus {
  watching('Watching'),
  planned('Plan to watch'),
  completed('Completed'),
  onHold('On hold'),
  dropped('Dropped');

  const LibraryStatus(this.label);

  final String label;

  static LibraryStatus? fromStorage(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final LibraryStatus status in LibraryStatus.values) {
      if (status.name == value) return status;
    }
    return null;
  }

  static LibraryStatus? fromLabel(String? label) {
    if (label == null) return null;
    for (final LibraryStatus status in LibraryStatus.values) {
      if (status.label == label) return status;
    }
    return null;
  }
}

class LibraryEntry {
  const LibraryEntry({
    required this.titleId,
    required this.contentType,
    required this.status,
    required this.addedAt,
  });

  final String titleId;
  final ContentType contentType;
  final LibraryStatus status;
  final DateTime addedAt;

  LibraryEntry copyWith({LibraryStatus? status}) {
    return LibraryEntry(
      titleId: titleId,
      contentType: contentType,
      status: status ?? this.status,
      addedAt: addedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'titleId': titleId,
        'contentType': contentType.name,
        'status': status.name,
        'addedAt': addedAt.toIso8601String(),
      };

  static LibraryEntry? fromJson(Map<String, Object?> json) {
    final Object? id = json['titleId'];
    final Object? type = json['contentType'];
    final LibraryStatus? status =
        LibraryStatus.fromStorage(json['status'] as String?);
    if (id is! String || type is! String || status == null) return null;
    final ContentType contentType = ContentType.values.firstWhere(
      (ContentType value) => value.name == type,
      orElse: () => ContentType.movieTv,
    );
    return LibraryEntry(
      titleId: id,
      contentType: contentType,
      status: status,
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class HistoryEntry {
  const HistoryEntry({
    required this.titleId,
    required this.contentType,
    required this.unit,
    required this.progress,
    required this.viewedAt,
  });

  final String titleId;
  final ContentType contentType;
  final String unit;
  final double progress;
  final DateTime viewedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'titleId': titleId,
        'contentType': contentType.name,
        'unit': unit,
        'progress': progress,
        'viewedAt': viewedAt.toIso8601String(),
      };

  static HistoryEntry? fromJson(Map<String, Object?> json) {
    final Object? id = json['titleId'];
    final Object? type = json['contentType'];
    final Object? unit = json['unit'];
    if (id is! String || type is! String || unit is! String) return null;
    final ContentType contentType = ContentType.values.firstWhere(
      (ContentType value) => value.name == type,
      orElse: () => ContentType.movieTv,
    );
    return HistoryEntry(
      titleId: id,
      contentType: contentType,
      unit: unit,
      progress: (json['progress'] as num? ?? 0).toDouble().clamp(0, 1),
      viewedAt: DateTime.tryParse(json['viewedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class DeletedLibraryEntry {
  const DeletedLibraryEntry({
    required this.entry,
    required this.deletedAt,
  });

  final LibraryEntry entry;
  final DateTime deletedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'entry': entry.toJson(),
        'deletedAt': deletedAt.toIso8601String(),
      };

  static DeletedLibraryEntry? fromJson(Map<String, Object?> json) {
    final Object? rawEntry = json['entry'];
    if (rawEntry is! Map) return null;
    final LibraryEntry? entry = LibraryEntry.fromJson(
      rawEntry.map<String, Object?>(
        (Object? key, Object? value) => MapEntry<String, Object?>('$key', value),
      ),
    );
    if (entry == null) return null;
    return DeletedLibraryEntry(
      entry: entry,
      deletedAt: DateTime.tryParse(json['deletedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
