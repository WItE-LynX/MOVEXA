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

/// The Phase 4 rail catalogue: thirteen rails per content type.
///
/// CR-04 asks for at least twelve. The first five Movies & Series ids match the
/// Phase 3 order so existing `home_rows_prefs.order` values migrate without
/// losing the user's arrangement.
const Map<ContentType, List<RailDefinition>> _catalogue =
    <ContentType, List<RailDefinition>>{
  ContentType.movieTv: <RailDefinition>[
    RailDefinition(
      id: 'continue',
      title: 'Continue Watching',
      subtitle: 'Resume films and series',
      icon: Icons.play_circle_outline_rounded,
    ),
    RailDefinition(
      id: 'recent',
      title: 'Recently Added',
      subtitle: 'New films and seasons',
      icon: Icons.new_releases_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What is popular today',
      icon: Icons.trending_up_rounded,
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
      id: 'newReleases',
      title: 'New Releases',
      subtitle: 'Fresh in the local catalogue',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'because',
      title: 'Because You Watched',
      subtitle: 'Picked from your local history',
      icon: Icons.history_rounded,
    ),
    RailDefinition(
      id: 'acclaimed',
      title: 'Critically Acclaimed',
      subtitle: 'Festival and review favourites',
      icon: Icons.workspace_premium_outlined,
    ),
    RailDefinition(
      id: 'action',
      title: 'Action & Adventure',
      subtitle: 'Chases, quests and heists',
      icon: Icons.bolt_outlined,
    ),
    RailDefinition(
      id: 'scifi',
      title: 'Sci-Fi & Fantasy',
      subtitle: 'Other worlds and futures',
      icon: Icons.auto_awesome_outlined,
    ),
    RailDefinition(
      id: 'gems',
      title: 'Hidden Gems',
      subtitle: 'Quiet titles worth finding',
      icon: Icons.diamond_outlined,
    ),
    RailDefinition(
      id: 'rewatch',
      title: 'Watch It Again',
      subtitle: 'Return to a favourite',
      icon: Icons.replay_rounded,
    ),
    RailDefinition(
      id: 'coming',
      title: 'Coming Soon',
      subtitle: 'Announced for this catalogue',
      icon: Icons.event_outlined,
    ),
  ],
  ContentType.anime: <RailDefinition>[
    RailDefinition(
      id: 'continue',
      title: 'Continue Watching',
      subtitle: 'Resume anime episodes',
      icon: Icons.play_circle_outline_rounded,
    ),
    RailDefinition(
      id: 'newEpisodes',
      title: 'New Episodes',
      subtitle: 'Latest simulcast drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Anime',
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
      id: 'simulcast',
      title: 'Simulcasts',
      subtitle: 'Same-day local episodes',
      icon: Icons.schedule_outlined,
    ),
    RailDefinition(
      id: 'dubbed',
      title: 'Dubs & Subs',
      subtitle: 'Audio and subtitle choices',
      icon: Icons.translate_rounded,
    ),
    RailDefinition(
      id: 'studio',
      title: 'Studio Spotlight',
      subtitle: 'A local studio collection',
      icon: Icons.camera_outlined,
    ),
    RailDefinition(
      id: 'isekai',
      title: 'Isekai & Fantasy',
      subtitle: 'Other worlds and magic',
      icon: Icons.auto_awesome_outlined,
    ),
    RailDefinition(
      id: 'slice',
      title: 'Slice of Life',
      subtitle: 'Quiet, character-led stories',
      icon: Icons.local_cafe_outlined,
    ),
    RailDefinition(
      id: 'animeMovies',
      title: 'Anime Movies',
      subtitle: 'Feature-length picks',
      icon: Icons.movie_outlined,
    ),
    RailDefinition(
      id: 'classics',
      title: 'Classic Series',
      subtitle: 'Older catalogue highlights',
      icon: Icons.history_rounded,
    ),
    RailDefinition(
      id: 'shorts',
      title: 'Short Episodes',
      subtitle: 'Bite-sized runs',
      icon: Icons.timelapse_rounded,
    ),
  ],
  ContentType.manga: <RailDefinition>[
    RailDefinition(
      id: 'continue',
      title: 'Continue Reading',
      subtitle: 'Resume manga chapters',
      icon: Icons.play_circle_outline_rounded,
    ),
    RailDefinition(
      id: 'newChapters',
      title: 'New Chapters',
      subtitle: 'Latest local chapter drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Manga',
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
      id: 'shonen',
      title: 'Weekly Shonen',
      subtitle: 'Action-led serials',
      icon: Icons.sports_martial_arts_outlined,
    ),
    RailDefinition(
      id: 'shojo',
      title: 'Shojo & Josei',
      subtitle: 'Romance and character drama',
      icon: Icons.favorite_border_rounded,
    ),
    RailDefinition(
      id: 'seinen',
      title: 'Seinen',
      subtitle: 'Mature, slower-burn stories',
      icon: Icons.nightlight_outlined,
    ),
    RailDefinition(
      id: 'oneShots',
      title: 'One-Shots',
      subtitle: 'Complete in one sitting',
      icon: Icons.auto_stories_outlined,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed Series',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
    ),
    RailDefinition(
      id: 'digital',
      title: 'Digital First',
      subtitle: 'Local digital-first picks',
      icon: Icons.tablet_android_outlined,
    ),
    RailDefinition(
      id: 'staffPicks',
      title: 'Staff Picks',
      subtitle: 'Curated by the local editors',
      icon: Icons.workspace_premium_outlined,
    ),
  ],
  ContentType.novel: <RailDefinition>[
    RailDefinition(
      id: 'continue',
      title: 'Continue Reading',
      subtitle: 'Resume novel chapters',
      icon: Icons.play_circle_outline_rounded,
    ),
    RailDefinition(
      id: 'newChapters',
      title: 'New Chapters',
      subtitle: 'Latest local chapter drops',
      icon: Icons.fiber_new_outlined,
    ),
    RailDefinition(
      id: 'trending',
      title: 'Trending Novels',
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
      id: 'fantasy',
      title: 'Fantasy',
      subtitle: 'Magic, maps and other worlds',
      icon: Icons.auto_awesome_outlined,
    ),
    RailDefinition(
      id: 'romance',
      title: 'Romance',
      subtitle: 'Slow burns and second chances',
      icon: Icons.favorite_border_rounded,
    ),
    RailDefinition(
      id: 'mystery',
      title: 'Mystery & Thriller',
      subtitle: 'Clues, twists and tension',
      icon: Icons.search_rounded,
    ),
    RailDefinition(
      id: 'scifi',
      title: 'Sci-Fi',
      subtitle: 'Futures, signals and machines',
      icon: Icons.rocket_launch_outlined,
    ),
    RailDefinition(
      id: 'shortReads',
      title: 'Short Reads',
      subtitle: 'Finish in an evening',
      icon: Icons.timelapse_rounded,
    ),
    RailDefinition(
      id: 'completed',
      title: 'Completed',
      subtitle: 'Read from start to finish',
      icon: Icons.done_all_rounded,
    ),
    RailDefinition(
      id: 'award',
      title: 'Award Winners',
      subtitle: 'Local prize-list picks',
      icon: Icons.workspace_premium_outlined,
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
