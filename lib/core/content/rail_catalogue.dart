import 'package:flutter/material.dart';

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
