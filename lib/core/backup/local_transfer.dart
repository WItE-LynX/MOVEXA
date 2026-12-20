import 'dart:convert';

import '../content/content_type.dart';
import '../library/library_models.dart';

/// Highest backup envelope schema this build understands. Bump it in one
/// place when the envelope gains fields; old envelopes stay readable.
const int kLocalTransferSchema = 2;

/// A parsed local backup/export envelope.
///
/// Only the library-facing payload is exposed. Theme and preference blocks are
/// deliberately ignored by S84 import so a library transfer never changes the
/// device appearance or app settings.
class LocalEnvelope {
  const LocalEnvelope({
    required this.schema,
    required this.createdAt,
    required this.library,
    required this.customLists,
    required this.history,
  });

  final int schema;
  final DateTime? createdAt;
  final List<LibraryEntry> library;
  final List<CustomList> customLists;
  final List<HistoryEntry> history;

  bool get isEmpty => library.isEmpty && customLists.isEmpty && history.isEmpty;
}

class LocalEnvelopeResult {
  const LocalEnvelopeResult._({this.envelope, this.error});

  const LocalEnvelopeResult.valid(LocalEnvelope envelope)
      : this._(envelope: envelope);

  const LocalEnvelopeResult.invalid(String message) : this._(error: message);

  final LocalEnvelope? envelope;
  final String? error;

  bool get isValid => envelope != null;
}

/// Preview of merging an envelope into the current local library.
///
/// The merge rules are intentionally non-destructive by default:
/// * new titles and lists are added;
/// * existing titles are kept unless the caller opts into replacement;
/// * history rows keep the newest timestamp per title.
class LocalTransferPreview {
  const LocalTransferPreview({
    required this.valid,
    this.error,
    this.schema = 0,
    this.createdAt,
    this.libraryCount = 0,
    this.listCount = 0,
    this.historyCount = 0,
    this.newTitles = 0,
    this.existingTitles = 0,
    this.conflictingTitles = 0,
    this.localOnlyTitles = 0,
    this.newLists = 0,
    this.newHistory = 0,
  });

  const LocalTransferPreview.invalid(String message)
      : this(valid: false, error: message);

  final bool valid;
  final String? error;
  final int schema;
  final DateTime? createdAt;
  final int libraryCount;
  final int listCount;
  final int historyCount;
  final int newTitles;
  final int existingTitles;
  final int conflictingTitles;
  final int localOnlyTitles;
  final int newLists;
  final int newHistory;

  bool get isEmpty => libraryCount == 0 && listCount == 0 && historyCount == 0;
}

/// Parses and validates a MOVEXA JSON envelope without touching local state.
LocalEnvelopeResult parseLocalEnvelope(String raw) {
  final String source = raw.trim();
  if (source.isEmpty) {
    return const LocalEnvelopeResult.invalid(
      'Paste a MOVEXA export to preview it.',
    );
  }
  try {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map) {
      return const LocalEnvelopeResult.invalid(
        'This text is not a MOVEXA export.',
      );
    }
    final Map<String, Object?> json = decoded.map<String, Object?>(
      (Object? key, Object? value) => MapEntry<String, Object?>('$key', value),
    );
    final Object? app = json['app'];
    if (app != null && app != 'MOVEXA') {
      return const LocalEnvelopeResult.invalid(
        'This file does not belong to MOVEXA.',
      );
    }
    final Object? rawSchema = json['schema'];
    if (rawSchema is! num || rawSchema.toInt() < 1) {
      return const LocalEnvelopeResult.invalid(
        'The export schema is missing or invalid.',
      );
    }
    final int schema = rawSchema.toInt();
    if (schema > kLocalTransferSchema) {
      return const LocalEnvelopeResult.invalid(
        'This export was created by a newer MOVEXA build.',
      );
    }

    final List<CustomList> customLists = <CustomList>[];
    final Object? rawCustomLists = json['customLists'];
    if (rawCustomLists is List) {
      for (final Object? value in rawCustomLists) {
        if (value is! Map) continue;
        final CustomList? list = CustomList.fromJson(
          value.map<String, Object?>(
            (Object? key, Object? item) =>
                MapEntry<String, Object?>('$key', item),
          ),
        );
        if (list != null) customLists.add(list);
      }
    }
    final Map<String, ContentType> listTypes = <String, ContentType>{
      for (final CustomList list in customLists) list.id: list.contentType,
    };

    final Map<String, LibraryEntry> library = <String, LibraryEntry>{};
    final Object? rawLibrary = json['library'];
    if (rawLibrary is List) {
      for (final Object? value in rawLibrary) {
        if (value is! Map) continue;
        final LibraryEntry? parsed = LibraryEntry.fromJson(
          value.map<String, Object?>(
            (Object? key, Object? item) =>
                MapEntry<String, Object?>('$key', item),
          ),
        );
        if (parsed == null) continue;
        final Set<String> valid = parsed.customListIds
            .where((String id) => listTypes[id] == parsed.contentType)
            .toSet();
        final LibraryEntry entry = valid.length == parsed.customListIds.length
            ? parsed
            : parsed.copyWith(customListIds: valid);
        if (!entry.hasAnyMembership) continue;
        library[entry.titleId] = entry;
      }
    }

    final List<HistoryEntry> history = <HistoryEntry>[];
    final Object? rawHistory = json['history'];
    if (rawHistory is List) {
      for (final Object? value in rawHistory) {
        if (value is! Map) continue;
        final HistoryEntry? entry = HistoryEntry.fromJson(
          value.map<String, Object?>(
            (Object? key, Object? item) =>
                MapEntry<String, Object?>('$key', item),
          ),
        );
        if (entry != null) history.add(entry);
      }
    }

    return LocalEnvelopeResult.valid(
      LocalEnvelope(
        schema: schema,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
        library: library.values.toList(growable: false),
        customLists: customLists,
        history: history,
      ),
    );
  } catch (_) {
    return const LocalEnvelopeResult.invalid(
      'The text is not valid JSON. Paste the complete export file.',
    );
  }
}
