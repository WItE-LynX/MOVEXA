enum ContentMode { anime, movieTv, manga, novel }

extension ContentModeInfo on ContentMode {
  String get label {
    switch (this) {
      case ContentMode.anime:
        return 'Anime';
      case ContentMode.movieTv:
        return 'Movies & Series';
      case ContentMode.manga:
        return 'Manga';
      case ContentMode.novel:
        return 'Novel';
    }
  }

  String get continueLabel {
    switch (this) {
      case ContentMode.anime:
      case ContentMode.movieTv:
        return 'Continue Watching';
      case ContentMode.manga:
      case ContentMode.novel:
        return 'Continue Reading';
    }
  }
}

class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.title,
    required this.tagline,
    required this.synopsis,
    required this.type,
    required this.year,
    required this.rating,
    required this.genres,
    required this.artIndex,
    this.episodes = 12,
    this.status = 'Ongoing',
    this.audio = 'Japanese',
    this.subtitles = 'English',
    this.source = 'Built-in demo source',
    this.artAsset,
    this.logoAsset,
  });

  final String id;
  final String title;
  final String tagline;
  final String synopsis;
  final String type;
  final int year;
  final double rating;
  final List<String> genres;
  final int artIndex;
  final int episodes;
  final String status;
  final String audio;
  final String subtitles;
  final String source;

  /// Optional local artwork. Drop a poster into `assets/art/` and set this
  /// field; the token gradient remains the fallback when the asset is absent.
  final String? artAsset;

  /// Optional local title logo for the hero. Text is used when this is null.
  final String? logoAsset;

  String get ratingLabel => rating.toStringAsFixed(1);
  String get episodeLabel => episodes == 1 ? 'Film' : '$episodes episodes';
}

class HomeRowItem {
  const HomeRowItem(this.title, {this.progress});

  final MediaTitle title;
  final double? progress;
}

class HomeRow {
  const HomeRow({
    required this.id,
    required this.title,
    required this.items,
  });

  final String id;
  final String title;
  final List<HomeRowItem> items;
}

class HomeFeed {
  const HomeFeed({
    required this.mode,
    required this.heroes,
    required this.rows,
    this.watchList = const <HomeRowItem>[],
  });

  final ContentMode mode;
  final List<MediaTitle> heroes;
  final List<HomeRow> rows;

  /// Fixed Home Watch List. It is not part of the configurable row list.
  final List<HomeRowItem> watchList;

  bool get isEmpty => heroes.isEmpty && rows.isEmpty;
}
