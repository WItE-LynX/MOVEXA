import 'package:flutter/material.dart';

/// The four content types shipped in v1.
///
/// Songs and Visuals were removed by D-TOK-31 and must not appear in the
/// section switcher, search, My List, downloads or settings.
enum ContentType { anime, movieTv, manga, novel }

extension ContentTypeInfo on ContentType {
  String get label {
    switch (this) {
      case ContentType.anime:
        return 'Anime';
      case ContentType.movieTv:
        return 'Movies & Series';
      case ContentType.manga:
        return 'Manga';
      case ContentType.novel:
        return 'Novels';
    }
  }

  /// Compact label for chips and tabs.
  String get shortLabel {
    switch (this) {
      case ContentType.anime:
        return 'Anime';
      case ContentType.movieTv:
        return 'Movies';
      case ContentType.manga:
        return 'Manga';
      case ContentType.novel:
        return 'Novels';
    }
  }

  String get continueLabel =>
      isReading ? 'Continue Reading' : 'Continue Watching';

  bool get isReading => this == ContentType.manga || this == ContentType.novel;

  String get actionLabel => isReading ? 'Read' : 'Play';

  String get unitLabel => isReading ? 'Chapter' : 'Episode';

  String get unitPlural => isReading ? 'Chapters' : 'Episodes';

  IconData get icon {
    switch (this) {
      case ContentType.anime:
        return Icons.animation_rounded;
      case ContentType.movieTv:
        return Icons.movie_outlined;
      case ContentType.manga:
        return Icons.menu_book_outlined;
      case ContentType.novel:
        return Icons.auto_stories_outlined;
    }
  }

  static ContentType fromStorage(String? value) {
    return ContentType.values.firstWhere(
      (ContentType type) => type.name == value,
      orElse: () => ContentType.movieTv,
    );
  }
}
