import '../content/content_type.dart';

/// Local library status labels. The spec keeps the wording open (Q-13); these
/// are the Phase 2 labels and are stored by enum name so a future rename does
/// not lose data.
///
/// CR-09 shows four status chips (Watching, Plan to watch, Completed, Dropped).
/// `onHold` is kept as a legacy default list so schema-1 data and the seeded
/// demo entry are never lost; it appears in the save sheet but has no chip.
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

/// A user-created list that belongs to exactly one content type.
///
/// The same name in another type is a different list with a different id, so a
/// membership can never leak across type tabs.
class CustomList {
  const CustomList({
    required this.id,
    required this.name,
    required this.contentType,
    required this.createdAt,
  });

  final String id;
  final String name;
  final ContentType contentType;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'contentType': contentType.name,
        'createdAt': createdAt.toIso8601String(),
      };

  static CustomList? fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? type = json['contentType'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    if (type is! String) return null;
    final ContentType contentType = ContentType.values.firstWhere(
      (ContentType value) => value.name == type,
      orElse: () => ContentType.movieTv,
    );
    return CustomList(
      id: id,
      name: name,
      contentType: contentType,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// A saved title with schema-2 memberships.
///
/// Schema 1 stored one `status`. The primary `status` field is still written
/// for readers that only understand schema 1, while `extraStatuses` and
/// `customListIds` carry the full multi-select state. A title may live only in
/// a custom list, so `status` is nullable.
class LibraryEntry {
  const LibraryEntry({
    required this.titleId,
    required this.contentType,
    required this.status,
    required this.addedAt,
    this.extraStatuses = const <LibraryStatus>[],
    this.customListIds = const <String>{},
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? addedAt;

  final String titleId;
  final ContentType contentType;

  /// The first checked default list, or null when the title is only in a
  /// custom list.
  final LibraryStatus? status;

  final List<LibraryStatus> extraStatuses;
  final Set<String> customListIds;
  final DateTime addedAt;
  final DateTime updatedAt;

  /// Every default-list membership, sorted by enum order and without repeats.
  List<LibraryStatus> get statuses {
    final List<LibraryStatus> all = <LibraryStatus>[
      if (status != null) status!,
      ...extraStatuses,
    ];
    return all.toSet().toList()
      ..sort((LibraryStatus a, LibraryStatus b) => a.index - b.index);
  }

  bool hasStatus(LibraryStatus value) => statuses.contains(value);

  bool get hasDefaultList => statuses.isNotEmpty;

  bool get hasAnyMembership =>
      statuses.isNotEmpty || customListIds.isNotEmpty;

  LibraryEntry copyWith({
    LibraryStatus? status,
    bool clearStatus = false,
    List<LibraryStatus>? extraStatuses,
    Set<String>? customListIds,
    DateTime? updatedAt,
  }) {
    return LibraryEntry(
      titleId: titleId,
      contentType: contentType,
      status: clearStatus ? null : (status ?? this.status),
      addedAt: addedAt,
      extraStatuses: extraStatuses ?? this.extraStatuses,
      customListIds: customListIds ?? this.customListIds,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() {
    final List<LibraryStatus> all = statuses;
    return <String, Object?>{
      'titleId': titleId,
      'contentType': contentType.name,
      'status': all.isEmpty ? null : all.first.name,
      'statuses': <String>[for (final LibraryStatus value in all) value.name],
      'customLists': customListIds.toList()..sort(),
      'addedAt': addedAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static LibraryEntry? fromJson(Map<String, Object?> json) {
    final Object? id = json['titleId'];
    final Object? type = json['contentType'];
    if (id is! String || type is! String) return null;
    final ContentType contentType = ContentType.values.firstWhere(
      (ContentType value) => value.name == type,
      orElse: () => ContentType.movieTv,
    );

    final Set<LibraryStatus> statuses = <LibraryStatus>{};
    final Object? rawStatuses = json['statuses'];
    if (rawStatuses is List) {
      for (final Object? value in rawStatuses) {
        final LibraryStatus? status = LibraryStatus.fromStorage('$value');
        if (status != null) statuses.add(status);
      }
    }
    final LibraryStatus? primary =
        LibraryStatus.fromStorage(json['status'] as String?);
    if (primary != null) statuses.add(primary);
    final Object? rawExtra = json['extraStatuses'];
    if (rawExtra is List) {
      for (final Object? value in rawExtra) {
        final LibraryStatus? status = LibraryStatus.fromStorage('$value');
        if (status != null) statuses.add(status);
      }
    }
    final List<LibraryStatus> sorted = statuses.toList()
      ..sort((LibraryStatus a, LibraryStatus b) => a.index - b.index);

    final Set<String> customIds = <String>{};
    final Object? rawCustom = json['customLists'];
    if (rawCustom is List) {
      for (final Object? value in rawCustom) {
        if (value is String && value.isNotEmpty) customIds.add(value);
      }
    }

    if (sorted.isEmpty && customIds.isEmpty) return null;

    final DateTime addedAt =
        DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now();
    final DateTime updatedAt =
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? addedAt;

    return LibraryEntry(
      titleId: id,
      contentType: contentType,
      status: sorted.isEmpty ? null : sorted.first,
      addedAt: addedAt,
      extraStatuses: sorted.length <= 1
          ? const <LibraryStatus>[]
          : sorted.sublist(1),
      customListIds: customIds,
      updatedAt: updatedAt,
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
