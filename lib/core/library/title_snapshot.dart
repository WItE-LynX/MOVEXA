import '../content/content_type.dart';

/// A saved snapshot of a provider/source-backed title.
///
/// [title] is the serialized `MediaTitle` map. The core layer stores the map
/// without importing the feature model so My List, History and Continue
/// watching can resolve saved titles without seeding any demo catalogue.
class TitleSnapshot {
  const TitleSnapshot({
    required this.id,
    required this.contentType,
    required this.title,
  });

  final String id;
  final ContentType contentType;
  final Map<String, Object?> title;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'contentType': contentType.name,
        'title': title,
      };

  static TitleSnapshot? fromJson(Map<String, Object?> json) {
    final Object? rawId = json['id'];
    final Object? rawType = json['contentType'];
    final Object? rawTitle = json['title'];
    if (rawId is! String || rawId.isEmpty || rawType is! String) return null;
    if (rawTitle is! Map) return null;
    final ContentType? contentType = _contentType(rawType);
    if (contentType == null) return null;
    return TitleSnapshot(
      id: rawId,
      contentType: contentType,
      title: rawTitle.map<String, Object?>(
        (Object? key, Object? value) => MapEntry<String, Object?>('$key', value),
      ),
    );
  }

  static ContentType? _contentType(String name) {
    for (final ContentType value in ContentType.values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
