import '../metadata/data/anilist_models.dart';
import '../sources/extension_host.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_season.dart';

export '../sources/source_season.dart' show seasonNumberFromTitles;

/// AniList models every season as its own media entry ("Mob Psycho 100 III")
/// while providers often pack several seasons into one entry ("Mob Psycho 100
/// [Hindi] S1-S3"). The detail page therefore has to recover the season number
/// of the page it is showing before it can ask a provider for episode 1 of the
/// right season.
///
/// [seasonNumberFromTitles] lives in `source_season.dart` because matching
/// needs the same parser; this file adds the AniList relation fallback and the
/// provider-pack selection.

/// Season number of one AniList entry inside its franchise.
///
/// The title marker wins; when the title has none, a marked prequel or sequel
/// relation supplies the offset. Returns null for a title with no season
/// evidence, which tells playback to keep the provider list untouched.
int? anilistSeasonNumber({
  required AniListTitleNames title,
  List<AniListRelation> relations = const <AniListRelation>[],
}) {
  final int? explicit = seasonNumberFromTitles(<String?>[
    title.english,
    title.romaji,
    title.native,
    title.full,
  ]);
  if (explicit != null && explicit > 0) return explicit;
  int? best;
  for (final AniListRelation relation in relations) {
    final int? marker = seasonNumberFromTitles(<String?>[
      relation.media.title.english,
      relation.media.title.romaji,
      relation.media.title.native,
      relation.media.title.full,
    ]);
    final int? candidate = switch (relation.relationType) {
      // A prequel is the previous season. A missing marker still means at
      // least season 1, so the current entry is season 2 or later.
      'PREQUEL' => (marker == null || marker < 1 ? 1 : marker) + 1,
      // A sequel is the next season.
      'SEQUEL' when marker != null && marker > 1 => marker - 1,
      _ => null,
    };
    if (candidate == null) continue;
    if (best == null ||
        (relation.relationType == 'PREQUEL' && candidate > best) ||
        (relation.relationType == 'SEQUEL' && candidate < best)) {
      best = candidate;
    }
  }
  return best;
}

/// Direct AniList relations that are another season of the same franchise:
/// series sequels and prequels of the same media type. Movies, OVAs, specials
/// and other formats are left out so the pill row lists season names only.
List<AniListMedia> franchiseSeasonNeighbours(
  AniListMedia current,
  List<AniListRelation> relations,
) {
  final List<AniListMedia> result = <AniListMedia>[];
  final Set<int> seen = <int>{current.id};
  for (final AniListRelation relation in relations) {
    if (relation.relationType != 'SEQUEL' &&
        relation.relationType != 'PREQUEL') {
      continue;
    }
    final AniListMedia media = relation.media;
    if (media.id == 0 || !seen.add(media.id)) continue;
    if (!_isFranchiseSeasonMedia(current, media)) continue;
    result.add(media);
  }
  result.sort(_compareFranchiseMedia);
  return result;
}

bool _isFranchiseSeasonMedia(AniListMedia current, AniListMedia candidate) {
  if (candidate.isAdult) return false;
  if (current.type != null &&
      candidate.type != null &&
      current.type != candidate.type) {
    return false;
  }
  final String? format = candidate.format;
  if (format == null) return true;
  if (current.type == 'ANIME') {
    return format == 'TV' || format == 'TV_SHORT' || format == 'ONA';
  }
  return format == 'MANGA' || format == 'NOVEL';
}

int _compareFranchiseMedia(AniListMedia a, AniListMedia b) {
  final int? ay = a.startDate?.year ?? a.seasonYear;
  final int? by = b.startDate?.year ?? b.seasonYear;
  if (ay != by) {
    if (ay == null) return 1;
    if (by == null) return -1;
    return ay.compareTo(by);
  }
  return a.id.compareTo(b.id);
}

/// Chronological season pills for [current]: the current title plus every
/// series prequel/sequel reachable through [relations] and through the
/// relations already loaded for related entries in [known]. [known] maps a
/// related AniList id to the relations its own detail bundle returned, which
/// lets Naruto list Shippuden and, through it, Boruto.
List<AniListMedia> franchiseSeasonChain({
  required AniListMedia current,
  required List<AniListRelation> relations,
  Map<int, List<AniListRelation>> known = const <int, List<AniListRelation>>{},
}) {
  final Map<int, AniListMedia> entries = <int, AniListMedia>{
    current.id: current,
  };
  final List<int> queue = <int>[current.id];
  final Set<int> expanded = <int>{};
  while (queue.isNotEmpty) {
    final int id = queue.removeAt(0);
    if (!expanded.add(id)) continue;
    final AniListMedia media = entries[id]!;
    final List<AniListRelation> edges = id == current.id
        ? relations
        : (known[id] ?? const <AniListRelation>[]);
    if (edges.isEmpty) continue;
    for (final AniListMedia next in franchiseSeasonNeighbours(media, edges)) {
      if (entries.containsKey(next.id)) continue;
      entries[next.id] = next;
      if (known.containsKey(next.id)) queue.add(next.id);
    }
  }
  return entries.values.toList()..sort(_compareFranchiseMedia);
}

/// Provider episodes that belong to [season].
///
/// * A season-tagged pack returns just that season. An empty list means the
///   pack tags seasons but does not carry this one, so playback must fail
///   loudly instead of silently opening season 1 episode 1.
/// * An untagged pack whose title advertises a multi-season range ("S1-S3")
///   is split into runs of episode numbers that restart at 1.
/// * Anything else returns null: the caller keeps the full provider list and
///   the old episode-number matching.
List<ExtensionEpisode>? seasonEpisodes(ExtensionMedia media, int? season) {
  if (season == null) return null;
  // Some providers tag every regular episode with its season. Others (notably
  // MovieBox) leave regular episodes season-less and tag only specials with
  // Season 0, so a positive tag is what marks a genuinely season-tagged pack.
  final bool tagsRegularSeasons = media.episodes.any(
    (ExtensionEpisode episode) => (episode.season ?? 0) > 0,
  );
  if (tagsRegularSeasons) {
    final List<ExtensionEpisode> tagged = media.episodes
        .where((ExtensionEpisode episode) => episode.season == season)
        .toList(growable: false);
    if (tagged.isNotEmpty) return tagged;
    return const <ExtensionEpisode>[];
  }
  final List<ExtensionEpisode> regular = media.episodes
      .where((ExtensionEpisode episode) => episode.season == null)
      .toList(growable: false);
  final List<ExtensionEpisode> source =
      regular.isEmpty ? media.episodes : regular;
  if (sourceResultSeasonRange(media.name) == null) return null;
  final List<List<ExtensionEpisode>> runs = <List<ExtensionEpisode>>[];
  int? previous;
  for (final ExtensionEpisode episode in source) {
    final int? number = episode.episode;
    if (number == null) return null;
    // Numbers restarting at 1 (or going backwards) begin the next season.
    if (previous == null || number <= previous) {
      runs.add(<ExtensionEpisode>[]);
    }
    runs.last.add(episode);
    previous = number;
  }
  if (season < 1 || season > runs.length) return const <ExtensionEpisode>[];
  return runs[season - 1];
}
