import 'package:flutter/material.dart';

import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// One configurable Home rail.
///
/// The id is stable across releases because it is persisted in
/// `home_rows_prefs.<type>.order`. Titles, subtitles and icons are presentation
/// only. Every rail is filled from the local mock catalogue; no rail performs a
/// network request.
class RailDefinition {
  const RailDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

/// CR-29: exactly nine content rails per type.
///
/// Continue Watching/Reading and Streaming services are fixed Home blocks and
/// are deliberately not in this list. The names are the task's recommended set;
/// every one is short enough to read at a glance.
const Map<ContentType, List<RailDefinition>> _catalogue =
    <ContentType, List<RailDefinition>>{
  ContentType.movieTv: <RailDefinition>[
    RailDefinition(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What is popular today',
      icon: Icons.trending_up_rounded,
    ),
    RailDefinition(
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh in the local catalogue',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'popular',
      title: 'Popular This Week',
      subtitle: 'Weekly favourites',
      icon: Icons.local_fire_department_outlined,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated titles',
      icon: Icons.star_outline_rounded,
    ),
    RailDefinition(
      id: 'coming',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
    ),
    RailDefinition(
      id: 'topMovies',
      title: 'Top Movies',
      subtitle: 'Feature-length picks',
      icon: Icons.movie_outlined,
    ),
    RailDefinition(
      id: 'topSeries',
      title: 'Top Series',
      subtitle: 'Shows worth following',
      icon: Icons.live_tv_outlined,
    ),
    RailDefinition(
      id: 'action',
      title: 'Action & Adventure',
      subtitle: 'Chases, quests and heists',
      icon: Icons.bolt_outlined,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
    ),
  ],
  ContentType.anime: <RailDefinition>[
    RailDefinition(
      id: 'airing',
      title: 'Airing Now',
      subtitle: 'Currently broadcasting',
      icon: Icons.podcasts_rounded,
    ),
    RailDefinition(
      id: 'newEpisodes',
      title: 'New Episodes',
      subtitle: 'Latest local episode drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What is popular today',
      icon: Icons.trending_up_rounded,
    ),
    RailDefinition(
      id: 'seasonal',
      title: 'Popular This Season',
      subtitle: 'Current season favourites',
      icon: Icons.calendar_month_outlined,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated anime',
      icon: Icons.star_outline_rounded,
    ),
    RailDefinition(
      id: 'nextSeason',
      title: 'Coming Next Season',
      subtitle: 'Announced for the next slate',
      icon: Icons.event_outlined,
    ),
    RailDefinition(
      id: 'allTime',
      title: 'All-Time Favourites',
      subtitle: 'The local hall of fame',
      icon: Icons.workspace_premium_outlined,
    ),
    RailDefinition(
      id: 'animeMovies',
      title: 'Anime Movies',
      subtitle: 'Feature-length picks',
      icon: Icons.movie_outlined,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
    ),
  ],
  ContentType.manga: <RailDefinition>[
    RailDefinition(
      id: 'latestChapters',
      title: 'Latest Chapters',
      subtitle: 'Newest local chapter drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What readers open today',
      icon: Icons.trending_up_rounded,
    ),
    RailDefinition(
      id: 'popular',
      title: 'Popular This Week',
      subtitle: 'Weekly reader favourites',
      icon: Icons.local_fire_department_outlined,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated manga',
      icon: Icons.star_outline_rounded,
    ),
    RailDefinition(
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh volumes and one-shots',
      icon: Icons.menu_book_outlined,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed Series',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
    ),
    RailDefinition(
      id: 'coming',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
    ),
    RailDefinition(
      id: 'action',
      title: 'Action & Adventure',
      subtitle: 'Chases, quests and heists',
      icon: Icons.bolt_outlined,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
    ),
  ],
  ContentType.novel: <RailDefinition>[
    RailDefinition(
      id: 'latestChapters',
      title: 'Latest Chapters',
      subtitle: 'Newest local chapter drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What readers open today',
      icon: Icons.trending_up_rounded,
    ),
    RailDefinition(
      id: 'popular',
      title: 'Popular This Week',
      subtitle: 'Weekly reader favourites',
      icon: Icons.local_fire_department_outlined,
    ),
    RailDefinition(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated novels',
      icon: Icons.star_outline_rounded,
    ),
    RailDefinition(
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh in the local catalogue',
      icon: Icons.auto_stories_outlined,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed Novels',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
    ),
    RailDefinition(
      id: 'coming',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
    ),
    RailDefinition(
      id: 'fantasy',
      title: 'Fantasy Picks',
      subtitle: 'Magic, maps and other worlds',
      icon: Icons.auto_awesome_outlined,
    ),
    RailDefinition(
      id: 'recommended',
      title: 'Recommended For You',
      subtitle: 'Picked from your local taste',
      icon: Icons.auto_awesome_outlined,
    ),
  ],
};

List<RailDefinition> homeRailsFor(ContentType type) =>
    _catalogue[type] ?? const <RailDefinition>[];

List<String> defaultRailIdsFor(ContentType type) =>
    homeRailsFor(type).map((RailDefinition rail) => rail.id).toList(
          growable: false,
        );

RailDefinition? railById(ContentType type, String id) {
  for (final RailDefinition rail in homeRailsFor(type)) {
    if (rail.id == id) return rail;
  }
  return null;
}

/// CR-40: one segment chip under a content rail.
///
/// The chips are presentation labels with real catalogue predicates. Mix is
/// always first and never filters. A rail can expose only the segments that
/// actually have titles in that rail (for example Top Movies has no Series
/// segment), so no chip ever opens an empty row.
class RailSegment {
  const RailSegment({
    required this.id,
    required this.label,
    this.kinds = const <String>{},
    this.formats = const <String>{},
  });

  final String id;
  final String label;
  final Set<String> kinds;
  final Set<String> formats;

  bool get isMix => id == 'mix';

  bool matches(MediaTitle title) {
    if (isMix) return true;
    if (kinds.isNotEmpty && !kinds.contains(title.kind)) return false;
    if (formats.isNotEmpty && !formats.contains(title.format)) return false;
    return kinds.isNotEmpty || formats.isNotEmpty;
  }
}

const List<RailSegment> _movieSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
  RailSegment(id: 'series', label: 'Series', formats: <String>{'Series'}),
];
const List<RailSegment> _animeSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'series', label: 'Series', formats: <String>{'TV'}),
  RailSegment(id: 'movies', label: 'Movies', formats: <String>{'Movie'}),
];
const List<RailSegment> _mangaSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(id: 'manga', label: 'Manga', kinds: <String>{'Manga'}),
  RailSegment(id: 'manhwa', label: 'Manhwa', kinds: <String>{'Manhwa'}),
  RailSegment(id: 'manhua', label: 'Manhua', kinds: <String>{'Manhua'}),
];
const List<RailSegment> _novelSegments = <RailSegment>[
  RailSegment(id: 'mix', label: 'Mix'),
  RailSegment(
    id: 'light-novels',
    label: 'Light novels',
    kinds: <String>{'Light novel'},
  ),
  RailSegment(
    id: 'web-novels',
    label: 'Web novels',
    kinds: <String>{'Web novel', 'Chinese web novel'},
  ),
];

List<RailSegment> railSegmentsFor(ContentType type) {
  switch (type) {
    case ContentType.movieTv:
      return _movieSegments;
    case ContentType.anime:
      return _animeSegments;
    case ContentType.manga:
      return _mangaSegments;
    case ContentType.novel:
      return _novelSegments;
  }
}

RailSegment railSegmentById(ContentType type, String id) {
  final List<RailSegment> segments = railSegmentsFor(type);
  for (final RailSegment segment in segments) {
    if (segment.id == id) return segment;
  }
  return segments.first;
}

/// CR-40 session memory, deliberately not persisted. Each rail keeps its own
/// chip while the process is alive; a fresh start returns to Mix.
class RailFilterStore {
  RailFilterStore._();

  static final Map<String, String> _selected = <String, String>{};

  /// Home listens to this so a chip changed on a See All page is reflected
  /// when the user returns, without rebuilding on every unrelated frame.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static String segmentIdFor(ContentType type, String railId) {
    return _selected['${type.name}:$railId'] ?? 'mix';
  }

  static RailSegment segmentFor(ContentType type, String railId) {
    return railSegmentById(type, segmentIdFor(type, railId));
  }

  static void select(ContentType type, String railId, String segmentId) {
    final String key = '${type.name}:$railId';
    if (_selected[key] == segmentId) return;
    _selected[key] = segmentId;
    revision.value++;
  }

  static void reset() {
    _selected.clear();
    revision.value++;
  }
}
