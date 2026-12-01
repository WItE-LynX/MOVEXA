import '../content/content_type.dart';

/// CR-28 local playback/reading position.
///
/// One entry exists per profile and title. The profile id is stored now even
/// though v1 has one local profile, so a later multi-profile flow can keep
/// separate Continue rows without a schema migration.
class ProgressEntry {
  const ProgressEntry({
    required this.profileId,
    required this.titleId,
    required this.contentType,
    required this.unit,
    required this.percent,
    required this.updatedAt,
    this.positionSeconds = 0,
    this.chapter,
    this.page,
  });

  static const double continueMin = 0.05;
  static const double continueMax = 0.95;

  final String profileId;
  final String titleId;
  final ContentType contentType;

  /// Human label such as `Episode 2` or `Chapter 4 · page 7`.
  final String unit;

  /// 0..1 position. Values outside [continueMin, continueMax] stay in storage
  /// (so a finished title can be restarted) but are not shown in Continue.
  final double percent;

  final DateTime updatedAt;
  final int positionSeconds;
  final int? chapter;
  final int? page;

  bool get inContinueRange =>
      percent >= continueMin && percent <= continueMax;

  bool get finished => percent > continueMax;

  ProgressEntry copyWith({
    String? unit,
    double? percent,
    DateTime? updatedAt,
    int? positionSeconds,
    int? chapter,
    int? page,
  }) {
    return ProgressEntry(
      profileId: profileId,
      titleId: titleId,
      contentType: contentType,
      unit: unit ?? this.unit,
      percent: percent ?? this.percent,
      updatedAt: updatedAt ?? this.updatedAt,
      positionSeconds: positionSeconds ?? this.positionSeconds,
      chapter: chapter ?? this.chapter,
      page: page ?? this.page,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'profileId': profileId,
        'titleId': titleId,
        'contentType': contentType.name,
        'unit': unit,
        'percent': percent,
        'updatedAt': updatedAt.toIso8601String(),
        'positionSeconds': positionSeconds,
        'chapter': chapter,
        'page': page,
      };

  static ProgressEntry? fromJson(Map<String, Object?> json) {
    final Object? profile = json['profileId'];
    final Object? id = json['titleId'];
    final Object? type = json['contentType'];
    if (id is! String || type is! String) return null;
    final ContentType contentType = ContentType.values.firstWhere(
      (ContentType value) => value.name == type,
      orElse: () => ContentType.movieTv,
    );
    return ProgressEntry(
      profileId: profile is String && profile.isNotEmpty ? profile : 'local',
      titleId: id,
      contentType: contentType,
      unit: json['unit'] as String? ?? '',
      percent: (json['percent'] as num? ?? 0).toDouble().clamp(0, 1),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      positionSeconds: (json['positionSeconds'] as num? ?? 0).toInt(),
      chapter: (json['chapter'] as num?)?.toInt(),
      page: (json['page'] as num?)?.toInt(),
    );
  }
}
